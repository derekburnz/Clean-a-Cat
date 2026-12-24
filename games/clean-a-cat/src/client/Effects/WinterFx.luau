--!strict
-- WinterFx: the town feels like winter while the Winter Bells event runs (issue 2053, spec
-- docs/design/clean-a-cat/features/christmas-bells.md, Design-Agent). Behind the switch winterFx, off by default, and
-- only while the server says the event runs (the Workspace attribute ChristmasOn, set by Gameplay's event code when
-- christmasEvent is on and the server clock is inside the dates). Client only and cosmetic.
--
--   snow     soft flakes drift down round the camera. Model-Agent's snow covers on the ground and roofs stay as they
--            are; Reduced Motion stops only the falling flakes. Less sparkle: half the flakes
--   twinkle  each light bulb (a BasePart with the attribute Twinkle = true, or any BasePart in a Model that has it)
--            brightens and dims slowly, each out of step with its neighbours. Reduced Motion: the lights hold steady
--   bells    the local player's Bells attribute rising gives a small gold and red sparkle burst over their head and
--            the collar jingle, at most once each BURST_GAP seconds, so a run of washes does not ring every time
--   jingle   Jingle, the event pet (CleanACat_Pet_Jingle), rings its bell as it trots: the collar jingle, pitched up,
--            every RING_STUDS travelled, and its part named Bell swings. Only within RING_NEAR of the camera
--   sway     a part or Model with the attribute Swing = true (the Event Booth's big bell) sways gently side to side
--            about its hanging point: an Attachment named Bell inside it, else the top of its box. Reduced Motion: still
--
-- Phone budget: one ParticleEmitter (the snow) at SNOW_RATE, the twinkle at 10 Hz on at most MAX_LIGHTS bulbs within
-- NEAR of the camera, at most MAX_SWINGS swaying pieces at 10 Hz, one small burst per BURST_GAP. Everything is put back when the switch or the event goes off.
--
--   WinterFx.running(flagOn, attribute) -> boolean            pure: the effects show
--   WinterFx.snowRate(tier, less, still) -> number            pure: flakes a second
--   WinterFx.twinkleAt(t, seed) -> number                     pure: a bulb's added transparency at `t` (0 = full bright)
--   WinterFx.gained(old, new) -> boolean                      pure: the bell count went up
--   WinterFx.burstReady(lastAt, now) -> boolean               pure: the bell burst may play again
--   WinterFx.ringDue(travelled, lastAt, now) -> boolean       pure: Jingle's bell rings now
--   WinterFx.swingBell(pet, bell, rest, turn, wait)           swings Jingle's bell about `rest`, its place on the pet
--   WinterFx.swayAt(t, seed) -> number                        pure: a swaying piece's tilt in radians at `t`
--   WinterFx.start(isOn)                                      binds once; isOn() reads winterFx
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local WinterFx = {}

WinterFx.FLAG = "winterFx"
WinterFx.EVENT_ATTRIBUTE = "ChristmasOn" -- on Workspace: true while the event runs
WinterFx.TOWN_ATTRIBUTE = "TownWinterOn" -- on Workspace: true while the winter town stands
WinterFx.BELLS_ATTRIBUTE = "Bells" -- on the Player: the bell count
WinterFx.TWINKLE_ATTRIBUTE = "Twinkle" -- on a bulb part, or a Model holding bulbs
WinterFx.PET_NAME = "CleanACat_Pet_Jingle"
WinterFx.PET_FOLDER = "CleanACat_Pets"
WinterFx.SNOW_NAME = "CleanACat_Snowfall"
WinterFx.SNOW_RATE = table.freeze({ low = 8, high = 16 }) :: { [string]: number }
WinterFx.SNOW_AREA = 90 -- studs across, centred on the camera
WinterFx.SNOW_HEIGHT = 28 -- studs over the camera
WinterFx.TWINKLE_SECONDS = 3.2 -- one slow bright-dim-bright
WinterFx.TWINKLE_DEPTH = 0.45 -- the most a bulb fades
WinterFx.MAX_LIGHTS = 200
WinterFx.NEAR = 120
WinterFx.STEP = 1 / 10
WinterFx.BURST_GAP = 5
WinterFx.RING_STUDS = 3.5
WinterFx.RING_GAP = 0.45
WinterFx.RING_NEAR = 40
WinterFx.BELL_SWING = table.freeze({ 18, -14, 8, 0 }) :: { number } -- degrees, ending at rest
WinterFx.BELL_STEP = 0.05 -- seconds between them
WinterFx.SWING_ATTRIBUTE = "Swing" -- on a part or Model that sways
WinterFx.HANG_NAME = "Bell" -- the Attachment it hangs from
WinterFx.SWAY_DEGREES = 6
WinterFx.SWAY_SECONDS = 2.6
WinterFx.MAX_SWINGS = 20
local GOLD = Color3.fromRGB(255, 208, 80)
local RED = Color3.fromRGB(230, 70, 70)
local SNOW = Color3.fromRGB(250, 252, 255)

-- attribute is ChristmasOn; town is the Workspace's TownWinterOn (the winter town, issue 2331). Either one is enough.
function WinterFx.running(flagOn: boolean, attribute: unknown, town: unknown?): boolean
	return flagOn and (attribute == true or town == true)
end

function WinterFx.snowRate(tier: string, less: boolean, still: boolean): number
	if still then
		return 0
	end
	local rate = WinterFx.SNOW_RATE[tier] or WinterFx.SNOW_RATE.low
	return if less then rate / 2 else rate
end

function WinterFx.twinkleAt(t: number, seed: number): number
	local wave = 0.5 + 0.5 * math.sin(2 * math.pi * (t / WinterFx.TWINKLE_SECONDS + seed))
	return WinterFx.TWINKLE_DEPTH * wave
end

function WinterFx.gained(old: unknown, new: unknown): boolean
	return type(old) == "number" and type(new) == "number" and new > old
end

function WinterFx.burstReady(lastAt: number, now: number): boolean
	return now - lastAt >= WinterFx.BURST_GAP
end

function WinterFx.swayAt(t: number, seed: number): number
	return math.rad(WinterFx.SWAY_DEGREES)
		* math.sin(2 * math.pi * (t / WinterFx.SWAY_SECONDS + seed))
end

-- Swings Jingle's bell side to side and ends with it at `rest`, its place on the pet. Each write starts from where the
-- pet is now: he walks on during the swing, and a place in the world left the bell floating behind him (issue 4305).
-- `turn` makes the tilt in degrees and `wait` waits the seconds, both handed in so a test can walk the pet meanwhile.
function WinterFx.swingBell(
	pet: Model,
	bell: BasePart,
	rest: CFrame,
	turn: (number) -> CFrame,
	wait: (number) -> any
)
	for _, angle in WinterFx.BELL_SWING do
		if bell.Parent == nil then
			return
		end
		bell.CFrame = pet:GetPivot() * rest * turn(angle)
		wait(WinterFx.BELL_STEP)
	end
end

function WinterFx.ringDue(travelled: number, lastAt: number, now: number): boolean
	return travelled >= WinterFx.RING_STUDS and now - lastAt >= WinterFx.RING_GAP
end

local bound = false

function WinterFx.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	local player = Players.LocalPlayer
	if player == nil then
		return
	end
	local Effects = require(script.Parent) :: any
	local Audio = require(script.Parent.Parent:WaitForChild("Audio")) :: any
	local LiveFlags =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any

	local function active(): boolean
		return WinterFx.running(
			isOn(),
			Workspace:GetAttribute(WinterFx.EVENT_ATTRIBUTE),
			Workspace:GetAttribute(WinterFx.TOWN_ATTRIBUTE)
		)
	end

	-- snow -------------------------------------------------------------------------------------------------------
	local snowPart: BasePart? = nil
	local snowEmitter: ParticleEmitter? = nil

	local function makeSnow(): (BasePart, ParticleEmitter)
		local part = Instance.new("Part")
		part.Name = WinterFx.SNOW_NAME
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(WinterFx.SNOW_AREA, 1, WinterFx.SNOW_AREA)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Flakes"
		emitter.Texture = "" -- Roblox's soft dot
		emitter.Color = ColorSequence.new(SNOW)
		emitter.LightEmission = 0.2
		emitter.LightInfluence = 0.6
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.18),
			NumberSequenceKeypoint.new(1, 0.12),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.1, 0.15),
			NumberSequenceKeypoint.new(0.85, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Lifetime = NumberRange.new(7, 10)
		emitter.Speed = NumberRange.new(2.5, 4)
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.SpreadAngle = Vector2.new(12, 12)
		emitter.Acceleration = Vector3.new(0.4, 0, 0.2) -- a light drift
		emitter.RotSpeed = NumberRange.new(-30, 30)
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		emitter.Rate = 0
		emitter.Parent = part
		part.Parent = Workspace
		return part, emitter
	end

	local function setSnow(on: boolean)
		local rate = if on
			then WinterFx.snowRate(Effects.tier(), Effects.lessSparkle(), Effects.reducedMotion())
			else 0
		if rate <= 0 then
			if snowPart then
				(snowPart :: BasePart):Destroy()
				snowPart, snowEmitter = nil, nil
			end
			return
		end
		if snowPart == nil then
			snowPart, snowEmitter = makeSnow()
		end
		(snowEmitter :: ParticleEmitter).Rate = rate
	end

	-- twinkle ----------------------------------------------------------------------------------------------------
	type Bulb = { part: BasePart, rest: number, seed: number }
	local bulbs: { [BasePart]: Bulb } = {}
	local count = 0

	local function isBulb(part: BasePart): boolean
		if part:GetAttribute(WinterFx.TWINKLE_ATTRIBUTE) == true then
			return true
		end
		local model = part:FindFirstAncestorWhichIsA("Model")
		while model do
			if model:GetAttribute(WinterFx.TWINKLE_ATTRIBUTE) == true then
				return true
			end
			model = model:FindFirstAncestorWhichIsA("Model")
		end
		return false
	end

	local function addBulb(d: Instance)
		if count >= WinterFx.MAX_LIGHTS or not d:IsA("BasePart") then
			return
		end
		local part = d :: BasePart
		if bulbs[part] or not isBulb(part) then
			return
		end
		count += 1
		bulbs[part] = { part = part, rest = part.Transparency, seed = math.random() }
	end

	local function restoreBulbs()
		for part, bulb in bulbs do
			if part.Parent then
				part.Transparency = bulb.rest
			end
		end
		table.clear(bulbs)
		count = 0
	end

	local function scanBulbs()
		for _, d in Workspace:GetDescendants() do
			addBulb(d)
		end
	end

	-- sway -------------------------------------------------------------------------------------------------------
	type Swing = { piece: PVInstance, rest: CFrame, hinge: Vector3, seed: number }
	local swings: { [Instance]: Swing } = {}
	local swingCount = 0

	local function restOf(piece: PVInstance): CFrame
		return piece:GetPivot()
	end

	local function hingeOf(piece: Instance): Vector3?
		for _, d in piece:GetDescendants() do
			if d.Name == WinterFx.HANG_NAME and d:IsA("Attachment") then
				return (d :: Attachment).WorldPosition
			end
		end
		if piece:IsA("Model") then
			local box, size = (piece :: Model):GetBoundingBox()
			return box.Position + Vector3.new(0, size.Y / 2, 0)
		elseif piece:IsA("BasePart") then
			local part = piece :: BasePart
			return part.Position + Vector3.new(0, part.Size.Y / 2, 0)
		end
		return nil
	end

	local function addSwing(d: Instance)
		if
			swingCount >= WinterFx.MAX_SWINGS
			or swings[d]
			or d:GetAttribute(WinterFx.SWING_ATTRIBUTE) ~= true
		then
			return
		end
		if not (d:IsA("Model") or d:IsA("BasePart")) then
			return
		end
		local hinge = hingeOf(d)
		if hinge == nil then
			return
		end
		local piece = d :: PVInstance
		swingCount += 1
		swings[d] = { piece = piece, rest = restOf(piece), hinge = hinge, seed = math.random() }
	end

	local function restoreSwings()
		for d, swing in swings do
			if d.Parent then
				swing.piece:PivotTo(swing.rest)
			end
		end
		table.clear(swings)
		swingCount = 0
	end

	-- bells ------------------------------------------------------------------------------------------------------
	local lastBurst = -math.huge
	local lastBells: unknown = player:GetAttribute(WinterFx.BELLS_ATTRIBUTE)
	player:GetAttributeChangedSignal(WinterFx.BELLS_ATTRIBUTE):Connect(function()
		local now = player:GetAttribute(WinterFx.BELLS_ATTRIBUTE)
		local rose = WinterFx.gained(lastBells, now)
		lastBells = now
		if not rose or not active() or not WinterFx.burstReady(lastBurst, os.clock()) then
			return
		end
		local character = player.Character
		local head = if character then character:FindFirstChild("Head") else nil
		if head == nil or not head:IsA("BasePart") then
			return
		end
		lastBurst = os.clock()
		local over = (head :: BasePart).Position + Vector3.new(0, 2.2, 0)
		Effects.burst("revealSparkle", over, GOLD)
		if not Effects.reducedMotion() then
			Effects.burst("revealSparkle", over + Vector3.new(0.6, 0.3, 0), RED)
			Effects.burst("revealSparkle", over + Vector3.new(-0.6, 0.3, 0), GOLD)
		end
		pcall(function()
			Audio.play("collarJingle")
		end)
	end)

	-- Jingle's bell ----------------------------------------------------------------------------------------------
	type Walker = { last: Vector3, travelled: number, rangAt: number }
	local walkers: { [Model]: Walker } = setmetatable({}, { __mode = "k" }) :: any

	-- each bell's place on its own pet, measured before its first swing
	local rests: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any

	local function swing(model: Model)
		local bell = model:FindFirstChild("Bell", true)
		if bell == nil or not bell:IsA("BasePart") or Effects.reducedMotion() then
			return
		end
		local part = bell :: BasePart
		local rest = rests[part] or model:GetPivot():ToObjectSpace(part.CFrame)
		rests[part] = rest
		task.spawn(WinterFx.swingBell, model, part, rest, function(degrees: number): CFrame
			return CFrame.Angles(0, 0, math.rad(degrees))
		end, task.wait)
	end

	local function stepPets(camera: Vector3)
		local folder = Workspace:FindFirstChild(WinterFx.PET_FOLDER)
		if folder == nil then
			return
		end
		local now = os.clock()
		for _, model in folder:GetChildren() do
			if model.Name ~= WinterFx.PET_NAME or not model:IsA("Model") then
				continue
			end
			local pet = model :: Model
			local at = pet:GetPivot().Position
			local walker = walkers[pet]
			if walker == nil then
				walkers[pet] = { last = at, travelled = 0, rangAt = -math.huge }
				continue
			end
			local moved = (at - walker.last).Magnitude
			walker.last = at
			if moved > WinterFx.RING_STUDS * 4 then
				walker.travelled = 0 -- a jump to a new place is not a step
				continue
			end
			walker.travelled += moved
			if
				(at - camera).Magnitude <= WinterFx.RING_NEAR
				and WinterFx.ringDue(walker.travelled, walker.rangAt, now)
			then
				walker.travelled = 0
				walker.rangAt = now
				swing(pet)
				pcall(function()
					Audio.play("collarJingle", { pitch = 1.25 })
				end)
			end
		end
	end

	-- the loop ---------------------------------------------------------------------------------------------------
	local wasOn = false
	local acc = 0
	local function refresh()
		local on = active()
		if on == wasOn then
			setSnow(on) -- Reduced Motion or less sparkle may have changed
			return
		end
		wasOn = on
		setSnow(on)
		if on then
			scanBulbs()
			for _, d in Workspace:GetDescendants() do
				addSwing(d)
			end
		else
			restoreBulbs()
			restoreSwings()
		end
	end

	Workspace.DescendantAdded:Connect(function(d: Instance)
		if wasOn then
			task.defer(addBulb, d)
			task.defer(addSwing, d)
		end
	end)
	Workspace:GetAttributeChangedSignal(WinterFx.EVENT_ATTRIBUTE):Connect(refresh)
	Workspace:GetAttributeChangedSignal(WinterFx.TOWN_ATTRIBUTE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WinterFx.FLAG)
		:Connect(refresh)

	local sinceCheck = 0
	RunService.Heartbeat:Connect(function(dt: number)
		sinceCheck += dt
		if sinceCheck >= 2 then
			sinceCheck = 0
			refresh() -- settings like Reduced Motion change without a signal here
		end
		if not wasOn then
			return
		end
		acc += dt
		if acc < WinterFx.STEP then
			return
		end
		acc = 0
		local cam = Workspace.CurrentCamera
		if cam == nil then
			return
		end
		local camera = cam.CFrame.Position
		if snowPart then
			(snowPart :: BasePart).CFrame =
				CFrame.new(camera + Vector3.new(0, WinterFx.SNOW_HEIGHT, 0))
		end
		local still = Effects.reducedMotion()
		local t = os.clock()
		for part, bulb in bulbs do
			if part.Parent == nil then
				bulbs[part] = nil
				count -= 1
			elseif still or (part.Position - camera).Magnitude > WinterFx.NEAR then
				part.Transparency = bulb.rest
			else
				part.Transparency = math.min(1, bulb.rest + WinterFx.twinkleAt(t, bulb.seed))
			end
		end
		for d, swing in swings do
			if d.Parent == nil then
				swings[d] = nil
				swingCount -= 1
				continue
			end
			local tilt = if still or (swing.hinge - camera).Magnitude > WinterFx.NEAR
				then 0
				else WinterFx.swayAt(t, swing.seed)
			-- about the hinge, tipping side to side round the piece's own front-to-back axis
			local axis = swing.rest.LookVector
			local turn = CFrame.new(swing.hinge)
				* CFrame.fromAxisAngle(axis, tilt)
				* CFrame.new(-swing.hinge)
			swing.piece:PivotTo(turn * swing.rest)
		end
		stepPets(camera)
	end)
	refresh()
end

return WinterFx
