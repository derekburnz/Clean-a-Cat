--!strict
-- TubLife: the wash tub looks alive (Derek's playtest, 2026-11-26: "make the water actually flowing/bubbles coming off
-- and popping and foam moving or stagnant but less trying to be floating so it looks less like a stale boring dull
-- model"). Behind the switch tubLife, off by default. Client only and cosmetic: it moves the tub's own decoration
-- parts on this device, never the tub, the cat or anything that collides.
--
-- On every CleanACat_Station_Tub in Workspace (the wash tub and the station tubs):
--   foam     each foam blob is settled once onto what is under it (the water or the rim, by a ray against the tub's
--            own parts), sunk a little so it sits instead of hovering, then breathes with a slow small bob
--   bubbles  the clear bubbles no longer hang in the air: each starts on the water, rises a little with a sideways
--            wobble, then pops (a quick swell and fade) and starts again elsewhere on the water, each on its own clock
--   stream   the tap's stream wobbles in width as if running, and a ripple ring spreads where it meets the water
--
-- Phone budget: tubs further than FAR studs from the camera are left still; updates run at STEP (30 a second) with
-- one BulkMoveTo per tub; only a popping bubble changes size. Reduced Motion (Effects.reducedMotion): the foam settles
-- and the bubbles sit on the water, with no movement. The switch off puts every part back as the model had it.
--
--   TubLife.bubble(t, life) -> (rise, wobble, pop)   pure: a bubble's rise (0 to 1), sideways wobble (-1 to 1) and pop
--                                                    (0 none to 1 gone) at t seconds into a life of `life` seconds
--   TubLife.ripple(t) -> (size, seen)                pure: the ripple ring's width share (0 to 1) and how shown (0 to 1)
--   TubLife.sideSpot(x, z, towardCamera) -> boolean  pure: (switch bubbleSides) whether a spot at (x, z), as shares
--                                                    of the water's half size, is out of the cat's way and not in front
--   TubLife.start(isOn)                              binds once; isOn() is read every few frames
--
-- Switch helperTubLife (issue 1932; Derek's evening playtest, 2026-12-06: "the stagnant designs of the helper tubs do
-- not look as good with just stuck foam and no water running"). A hired helper's wash stand (a station with Worker and
-- Hired) is brought to life the same way, and its parts are found by their name's ending (the server renames the
-- stand to the helper's id). A stand has no bubbles or tap of its own, so a few clear bubbles and a running stream from
-- above the rim, on the side away from the helper, are made for it (PH_ parts in CleanACat_Fx_StandLife). They show
-- only while the helper washes (the staff's Washing attribute): the water runs with its ripple, the bubbles rise and
-- pop, and the foam drifts in slow circles and bobs higher; between washes the water and bubbles go and the foam only
-- breathes. Same budget: FAR from the camera nothing moves, one BulkMoveTo per stand.
--   TubLife.drift(now, phase, washing) -> (x, z, bob)  pure: a foam blob's drift and bob in studs at tub scale 1
--
-- Switch bubbleSides (issue 1275; Derek 2026-11-29: "bubbles sometimes pop up infront of cats face which is
-- distracting make it more on the sides"): a new bubble starts in the water's outer ring, where the cat isn't, and
-- never on the side facing the camera.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent)

local TubLife = {}

TubLife.TUB_NAME = "CleanACat_Station_Tub"
TubLife.FAR = 70 -- studs from the camera
TubLife.STEP = 1 / 30
TubLife.LIFE = { 2.2, 3.6 } -- seconds a bubble lives, picked per bubble
TubLife.POP = 0.14 -- seconds of the pop at the end of a life
TubLife.RISE = 1.4 -- studs a bubble rises (at tub scale 1)
TubLife.WOBBLE = 0.18 -- studs sideways
TubLife.POP_SWELL = 0.6 -- a popping bubble grows by this share as it fades
TubLife.FOAM_BOB = 0.05 -- studs
TubLife.FOAM_SINK = 0.3 -- of a foam blob's height sits below the surface it rests on
TubLife.STREAM_WOBBLE = 0.12 -- of the stream's width
TubLife.STREAM_HZ = 7
TubLife.RIPPLE_SECONDS = 0.7
TubLife.RIPPLE_WIDTH = 1.4 -- studs at tub scale 1
TubLife.STAND_FLAG = "helperTubLife"
TubLife.STAND_BUBBLES = 5
TubLife.STAND_DRIFT = 0.1 -- studs: a washing stand's foam drifts in a circle this wide
TubLife.STAND_BOB = 2 -- times the foam's bob while washing
TubLife.STAND_STREAM = 1.5 -- studs the made stream falls to the water
local STAND_FX = "CleanACat_Fx_StandLife"
local STAFF_PREFIX = "CleanACat_NPC_Staff_"

function TubLife.drift(now: number, phase: number, washing: boolean): (number, number, number)
	local bob = TubLife.FOAM_BOB * math.sin(now * 1.3 + phase)
	if not washing then
		return 0, 0, bob
	end
	local a = now * 0.6 + phase
	return TubLife.STAND_DRIFT * math.cos(a),
		TubLife.STAND_DRIFT * math.sin(a),
		bob * TubLife.STAND_BOB
end

function TubLife.bubble(t: number, life: number): (number, number, number)
	local u = math.clamp(t / life, 0, 1)
	local riseShare = math.clamp(t / math.max(life - TubLife.POP, 0.01), 0, 1)
	local rise = 1 - (1 - riseShare) * (1 - riseShare) -- quick off the water, slowing as it climbs
	local wobble = math.sin(u * math.pi * 3)
	local pop = math.clamp((t - (life - TubLife.POP)) / TubLife.POP, 0, 1)
	return rise, wobble, pop
end

function TubLife.ripple(t: number): (number, number)
	local u = (t % TubLife.RIPPLE_SECONDS) / TubLife.RIPPLE_SECONDS
	return 0.25 + 0.75 * u, 1 - u
end

type Bubble = {
	part: BasePart,
	home: CFrame,
	size: Vector3,
	seen: number, -- the model's own transparency
	born: number,
	life: number,
	from: Vector3, -- this life's start on the water
}
type Foam = { part: BasePart, home: CFrame, rest: CFrame, phase: number }
type Tub = {
	model: Model,
	scale: number,
	waterTop: number,
	waterBox: CFrame,
	waterSize: Vector3,
	bubbles: { Bubble },
	foam: { Foam },
	stream: BasePart?,
	streamHome: Vector3?,
	ripple: BasePart?,
	rippleAt: Vector3?,
	stand: boolean, -- (helperTubLife) a helper's wash stand
	fx: Folder?, -- its made bubbles and stream
}

local rng = Random.new()

TubLife.SIDES_FLAG = "bubbleSides"
TubLife.SIDE_INNER = 0.6 -- of the water's half size: closer to the middle is where the cat sits
TubLife.SIDE_FRONT = 0.3 -- a spot whose direction from the middle is this much toward the camera is in front

function TubLife.sideSpot(x: number, z: number, towardCamera: Vector3?): boolean
	local reach = math.sqrt(x * x + z * z)
	if reach < TubLife.SIDE_INNER then
		return false
	end
	if towardCamera == nil or towardCamera.Magnitude < 1e-4 then
		return true
	end
	local flat = Vector3.new(towardCamera.X, 0, towardCamera.Z)
	if flat.Magnitude < 1e-4 then
		return true -- the camera straight above: every side is fine
	end
	return Vector3.new(x, 0, z).Unit:Dot(flat.Unit) <= TubLife.SIDE_FRONT
end

local function flagOn(key: string): boolean
	local ok, on = pcall(function(): boolean
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		local module = shared and shared:FindFirstChild("LiveFlags")
		return module ~= nil and (require(module :: ModuleScript) :: any).isOn(key) == true
	end)
	return ok and on == true
end

-- (helperTubLife) A hired helper's wash stand: a station the server marked with Worker and Hired.
local function isStand(d: Instance): boolean
	return d:IsA("Model")
		and type(d:GetAttribute("Worker")) == "string"
		and d:GetAttribute("Hired") == true
end

local function sidesOn(): boolean
	local ok, on = pcall(function(): boolean
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		local module = shared and shared:FindFirstChild("LiveFlags")
		return module ~= nil
			and (require(module :: ModuleScript) :: any).isOn(TubLife.SIDES_FLAG) == true
	end)
	return ok and on == true
end
local tubs: { [Model]: Tub } = {}

local function partsIn(model: Instance?): { BasePart }
	local out: { BasePart } = {}
	if model == nil then
		return out
	end
	if model:IsA("BasePart") then
		table.insert(out, model :: BasePart)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d :: BasePart)
		end
	end
	return out
end

local function child(model: Model, suffix: string): Instance?
	local exact = model:FindFirstChild(model.Name .. suffix)
	if exact then
		return exact
	end
	-- (helperTubLife) a stand keeps its parts' names when the server renames it to the helper's id
	for _, c in model:GetChildren() do
		if c.Name ~= STAND_FX and string.sub(c.Name, -#suffix) == suffix then
			return c
		end
	end
	return nil
end

-- (helperTubLife) A made part: anchored, never touched or hit.
local function fxPart(
	name: string,
	size: Vector3,
	color: Color3,
	at: CFrame,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.CFrame = at
	part.Parent = parent
	return part
end

-- A spot on the water for a new bubble: anywhere inside the middle of the water's top, in its own frame.
local function waterSpot(tub: Tub, radius: number): Vector3
	local half = tub.waterSize * 0.38
	local local_ = Vector3.new(rng:NextNumber(-half.X, half.X), 0, rng:NextNumber(-half.Z, half.Z))
	if sidesOn() then
		-- (bubbleSides) the outer ring, away from the camera's side; the water's own frame, as shares of half
		local camera = Workspace.CurrentCamera
		local toward = if camera
			then tub.waterBox:VectorToObjectSpace(camera.CFrame.Position - tub.waterBox.Position)
			else nil
		local wide = tub.waterSize * 0.45
		for _ = 1, 12 do
			local angle = rng:NextNumber(0, 2 * math.pi)
			local reach = rng:NextNumber(TubLife.SIDE_INNER, 1)
			local x, z = math.cos(angle) * reach, math.sin(angle) * reach
			if TubLife.sideSpot(x, z, toward) then
				local_ = Vector3.new(x * wide.X, 0, z * wide.Z)
				break
			end
		end
	end
	local p = tub.waterBox:PointToWorldSpace(local_)
	return Vector3.new(p.X, tub.waterTop + radius * 0.6, p.Z)
end

local function newLife(tub: Tub, b: Bubble, now: number)
	b.born = now
	b.life = rng:NextNumber(TubLife.LIFE[1], TubLife.LIFE[2])
	b.from = waterSpot(tub, b.size.Y / 2)
end

local function build(model: Model): Tub?
	local water = partsIn(child(model, "_Water"))
	if #water == 0 then
		return nil
	end
	-- the water's surface: the widest water part's top
	local widest = water[1]
	for _, p in water do
		if p.Size.X * p.Size.Z > widest.Size.X * widest.Size.Z then
			widest = p
		end
	end
	local tub: Tub = {
		model = model,
		scale = model:GetScale(),
		waterTop = widest.Position.Y + widest.Size.Y / 2,
		waterBox = widest.CFrame,
		waterSize = widest.Size,
		bubbles = {},
		foam = {},
		stream = nil,
		streamHome = nil,
		ripple = nil,
		rippleAt = nil,
		stand = isStand(model),
		fx = nil,
	}
	local now = os.clock()
	local madeBubbles: { BasePart } = {}
	if tub.stand then
		local old = model:FindFirstChild(STAND_FX)
		if old then
			old:Destroy()
		end
		local fx = Instance.new("Folder")
		fx.Name = STAND_FX
		fx.Parent = model
		tub.fx = fx
		if child(model, "_Bubbles") == nil then
			for i = 1, TubLife.STAND_BUBBLES do
				local d = (0.16 + 0.03 * (i % 3)) * tub.scale
				local ball = fxPart(
					"PH_StandBubble",
					Vector3.new(d, d, d),
					Color3.fromHex("DDF6FF"),
					widest.CFrame,
					fx
				)
				ball.Shape = Enum.PartType.Ball
				table.insert(madeBubbles, ball)
			end
		end
		if child(model, "_Stream") == nil then
			-- from above the rim on the side away from the helper, down to the water
			local spot = model:FindFirstChild("WorkerSpot", true)
			local away = if spot and spot:IsA("Attachment")
				then widest.Position - (spot :: Attachment).WorldPosition
				else widest.CFrame.LookVector
			local flat = Vector3.new(away.X, 0, away.Z)
			local dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
			local reach = math.min(widest.Size.X, widest.Size.Z) * 0.3
			local fall = TubLife.STAND_STREAM * tub.scale
			local foot = Vector3.new(widest.Position.X, tub.waterTop, widest.Position.Z)
				+ dir * reach
			local stream = fxPart(
				"PH_StandStream",
				Vector3.new(fall, 0.12 * tub.scale, 0.12 * tub.scale),
				Color3.fromHex("9EE3FF"),
				CFrame.new(foot + Vector3.new(0, fall / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				fx
			)
			stream.Shape = Enum.PartType.Cylinder
		end
	end
	local function addBubble(p: BasePart, seen: number)
		local b: Bubble = {
			part = p,
			home = p.CFrame,
			size = p.Size,
			seen = seen,
			born = now,
			life = 1,
			from = p.Position,
		}
		newLife(tub, b, now)
		b.born = now - rng:NextNumber(0, b.life)
		table.insert(tub.bubbles, b)
	end
	for _, p in madeBubbles do
		addBubble(p, 0.35)
	end
	for _, p in partsIn(child(model, "_Bubbles")) do
		local b: Bubble = {
			part = p,
			home = p.CFrame,
			size = p.Size,
			seen = p.Transparency,
			born = now,
			life = 1,
			from = p.Position,
		}
		newLife(tub, b, now)
		b.born = now - rng:NextNumber(0, b.life) -- start each partway through, so they never pop together
		table.insert(tub.bubbles, b)
	end
	-- foam settles onto whatever of the tub is under it (not other foam or the bubbles)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local solid: { Instance } = {}
	for _, p in partsIn(model) do
		local name = (p.Parent :: Instance).Name
		if
			not (
				string.match(name, "_Foam$")
				or string.match(name, "_Bubbles$")
				or string.match(name, "_Stream$")
				or name == STAND_FX
			)
		then
			table.insert(solid, p)
		end
	end
	params.FilterDescendantsInstances = solid
	for _, p in partsIn(child(model, "_Foam")) do
		local rest = p.CFrame
		local hit = Workspace:Raycast(p.Position, Vector3.new(0, -6 * tub.scale, 0), params)
		if hit then
			local bottom = p.Position.Y - p.Size.Y / 2
			local goal = hit.Position.Y - p.Size.Y * TubLife.FOAM_SINK
			if bottom > goal then
				rest = rest - Vector3.new(0, bottom - goal, 0)
			end
		end
		table.insert(
			tub.foam,
			{ part = p, home = p.CFrame, rest = rest, phase = rng:NextNumber(0, math.pi * 2) }
		)
	end
	local stream: BasePart? = partsIn(child(model, "_Stream"))[1]
	local fx = tub.fx
	if stream == nil and fx then
		local made = fx:FindFirstChild("PH_StandStream")
		if made and made:IsA("BasePart") then
			stream = made :: BasePart
		end
	end
	if stream then
		tub.stream = stream
		tub.streamHome = stream.Size
		local ring = Instance.new("Part")
		ring.Name = "CleanACat_Fx_TubRipple"
		ring.Shape = Enum.PartType.Cylinder
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Material = Enum.Material.SmoothPlastic
		ring.Color = Color3.fromHex("E9FBFF")
		ring.Transparency = 1
		ring.Size = Vector3.new(0.05, 0.1, 0.1)
		local rippleAt = Vector3.new(stream.Position.X, tub.waterTop + 0.03, stream.Position.Z)
		tub.rippleAt = rippleAt
		ring.CFrame = CFrame.new(rippleAt) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = tub.fx or model
		tub.ripple = ring
	end
	return tub
end

local function restore(tub: Tub)
	for _, b in tub.bubbles do
		if b.part.Parent then
			b.part.CFrame, b.part.Size, b.part.Transparency = b.home, b.size, b.seen
		end
	end
	for _, f in tub.foam do
		if f.part.Parent then
			f.part.CFrame = f.home
		end
	end
	local stream, home = tub.stream, tub.streamHome
	if stream and home and stream.Parent then
		stream.Size = home
	end
	if tub.ripple then
		tub.ripple:Destroy()
		tub.ripple = nil
	end
	if tub.fx then
		tub.fx:Destroy() -- (helperTubLife) the made bubbles and stream go; a rebuild makes them again
		tub.fx = nil
	end
end

-- (helperTubLife) Whether the stand's helper is washing a cat now.
local function washing(tub: Tub): boolean
	for _, c in tub.model:GetChildren() do
		if string.sub(c.Name, 1, #STAFF_PREFIX) == STAFF_PREFIX then
			return c:GetAttribute("Washing") == true
		end
	end
	return false
end

local function update(tub: Tub, now: number, still: boolean)
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local running = not tub.stand or washing(tub)
	for _, f in tub.foam do
		local x, z, bob = TubLife.drift(now, f.phase, tub.stand and running)
		if still then
			x, z, bob = 0, 0, 0
		end
		table.insert(parts, f.part)
		table.insert(frames, f.rest + Vector3.new(x, bob, z) * tub.scale)
	end
	if tub.stand then
		-- the made water and bubbles show only while the helper washes
		local fx = tub.fx
		if fx then
			for _, d in fx:GetChildren() do
				if d:IsA("BasePart") and d.Name == "PH_StandStream" then
					(d :: BasePart).Transparency = if running then 0.4 else 1
				end
			end
		end
		if not running then
			for _, b in tub.bubbles do
				if b.part.Parent == fx then
					b.part.Transparency = 1
				end
			end
			if tub.ripple then
				(tub.ripple :: BasePart).Transparency = 1
			end
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			return
		end
	end
	for _, b in tub.bubbles do
		local t = now - b.born
		if t >= b.life then
			newLife(tub, b, now)
			t = 0
		end
		local rise, wobble, pop = TubLife.bubble(t, b.life)
		if still then
			rise, wobble, pop = 0, 0, 0
		end
		local side = b.home.RightVector * (TubLife.WOBBLE * tub.scale * wobble)
		table.insert(parts, b.part)
		table.insert(
			frames,
			CFrame.new(b.from + Vector3.new(0, TubLife.RISE * tub.scale * rise, 0) + side)
		)
		if pop > 0 then
			b.part.Size = b.size * (1 + TubLife.POP_SWELL * pop)
			b.part.Transparency = b.seen + (1 - b.seen) * pop
		elseif b.part.Transparency ~= b.seen then
			b.part.Size = b.size
			b.part.Transparency = b.seen
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	local stream, home = tub.stream, tub.streamHome
	if stream and home and not still then
		local k = 1 + TubLife.STREAM_WOBBLE * math.sin(now * math.pi * 2 * TubLife.STREAM_HZ)
		stream.Size = Vector3.new(home.X * k, home.Y, home.Z * k)
	end
	local ring, at = tub.ripple, tub.rippleAt
	if ring and at then
		if still then
			ring.Transparency = 1
		else
			local size, seen = TubLife.ripple(now)
			local w = TubLife.RIPPLE_WIDTH * tub.scale * size
			ring.Size = Vector3.new(0.04, w, w)
			ring.Transparency = 1 - 0.55 * seen
		end
	end
end

local started = false

function TubLife.start(isOn: () -> boolean)
	if started then
		return
	end
	started = true
	local function watch(d: Instance)
		if
			(d.Name ~= TubLife.TUB_NAME and not isStand(d))
			or not d:IsA("Model")
			or tubs[d :: Model]
		then
			return
		end
		local model = d :: Model
		task.defer(function() -- its children arrive with it; wait a frame for the whole model
			if model.Parent == nil or tubs[model] then
				return
			end
			local tub = build(model)
			if tub then
				tubs[model] = tub
				model.Destroying:Once(function()
					tubs[model] = nil
				end)
			end
		end)
	end
	Workspace.DescendantAdded:Connect(watch)
	for _, d in Workspace:GetDescendants() do
		watch(d)
	end

	local was = false
	local clock = 0
	RunService.Heartbeat:Connect(function(dt: number)
		clock += dt
		if clock < TubLife.STEP then
			return
		end
		clock = 0
		local on = isOn()
		if not on then
			if was then
				was = false
				for _, tub in tubs do
					restore(tub)
				end
			end
			return
		end
		was = true
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		local now = os.clock()
		local still = Effects.reducedMotion()
		local standsOn = flagOn(TubLife.STAND_FLAG)
		for model, tub in tubs do
			if model.Parent == nil then
				tubs[model] = nil
			elseif tub.stand and not standsOn then
				if tub.fx or tub.ripple then
					restore(tub) -- (helperTubLife) off: the stand as the model had it
				end
			elseif (model:GetPivot().Position - eye).Magnitude <= TubLife.FAR then
				if (tub.ripple == nil and tub.stream) or (tub.stand and tub.fx == nil) then
					-- the switch went off and on: rebuild the ripple
					local fresh = build(model)
					if fresh then
						tubs[model] = fresh
						tub = fresh
					end
				end
				update(tub, now, still)
			end
		end
	end)
end

return TubLife
