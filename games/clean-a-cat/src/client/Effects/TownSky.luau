--!strict
-- TownSky: the night sky and falling snow of the town circle (issue 2174, Derek 2026-12-08: "custom sky with snow
-- falling that you can see only when outside"). Behind the switch townSky (off by default, with townRing). Client only
-- and cosmetic, this player's own, like every Effect.
--
--   night    while the player stands outside every spa plot, Sky switches to its night look (Sky.NIGHT: deep blue and
--            purple, stars, a moon); stepping into any spa puts the normal light back (the day look while skyDraft is
--            on, else the world's own). Only while the ring is placed (townRing), since the street has no town circle.
--   snow     a camera-following emitter of soft flakes, on only while the player is outside; none inside, and none
--            at all with Reduced Motion. While the Winter Bells snow (WinterFx) already runs, this one stands down.
--
-- Outside means outside every plot's box grown by TownMapRules.HOME_MARGIN: the same box test the Home button uses.
--
-- Phone budget: one ParticleEmitter at SNOW_RATE a second (8 low tier, 14 high, half with less sparkle, none with
-- Reduced Motion), the position test at 2 Hz on at most six cached boxes measured again every BOX_SECONDS, the
-- emitter's part moved at 10 Hz. Everything is put back when the switch goes off.
--
--   TownSky.snowRate(tier, less, still) -> number         pure: flakes a second
--   TownSky.insideBox(offset, size, margin) -> boolean    pure: the point is in the grown box
--   TownSky.outside(point, boxes, margin) -> boolean      the point is outside every box
--   TownSky.start(isOn)                                   binds once; isOn() reads townSky
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TownSky = {}

TownSky.FLAG = "townSky"
TownSky.SNOW_NAME = "CleanACat_TownSnow"
TownSky.SNOW_RATE = table.freeze({ low = 8, high = 14 }) :: { [string]: number }
TownSky.SNOW_AREA = 80 -- studs across, centred on the camera
TownSky.SNOW_HEIGHT = 26 -- studs over the camera
TownSky.CHECK_SECONDS = 0.5 -- how often the player's place is read
TownSky.BOX_SECONDS = 10 -- the plots' boxes are measured again this often (builds grow them)
TownSky.STEP = 1 / 10
local SNOW = Color3.fromRGB(246, 249, 255)

function TownSky.snowRate(tier: string, less: boolean, still: boolean): number
	if still then
		return 0
	end
	local rate = TownSky.SNOW_RATE[tier] or TownSky.SNOW_RATE.low
	return if less then rate / 2 else rate
end

export type Box = { frame: CFrame, size: Vector3 }

-- Whether a point `offset` from a box's middle (in the box's own axes) is within the box of `size` grown by `margin`
-- on each side. Height is not counted.
function TownSky.insideBox(offset: Vector3, size: Vector3, margin: number): boolean
	return math.abs(offset.X) <= size.X / 2 + margin and math.abs(offset.Z) <= size.Z / 2 + margin
end

-- Whether `point` (world) is outside every box.
function TownSky.outside(point: Vector3, boxes: { Box }, margin: number): boolean
	for _, box in boxes do
		if TownSky.insideBox(box.frame:PointToObjectSpace(point), box.size, margin) then
			return false
		end
	end
	return true
end

local bound = false

function TownSky.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	local player = Players.LocalPlayer
	if player == nil then
		return
	end
	local shared = ReplicatedStorage:WaitForChild("Shared")
	local LiveFlags = require(shared:WaitForChild("LiveFlags")) :: any
	local SpaLayout = require(shared:WaitForChild("SpaLayout")) :: any
	local TownMapRules = require(shared:WaitForChild("TownMapRules")) :: any
	local Effects = require(script.Parent) :: any
	local Sky = require(script.Parent:WaitForChild("Sky")) :: any
	local WinterFx = require(script.Parent:WaitForChild("WinterFx")) :: any

	local boxes: { Box } = {}
	local measuredAt = -math.huge
	local snowPart: BasePart? = nil
	local snowEmitter: ParticleEmitter? = nil
	local night = false

	local function measure()
		local now = os.clock()
		if now - measuredAt < TownSky.BOX_SECONDS then
			return
		end
		measuredAt = now
		table.clear(boxes)
		for slot = 1, SpaLayout.PLOT_COUNT do
			local plot = SpaLayout.plotModel(slot)
			if plot then
				local frame, size = plot:GetBoundingBox()
				table.insert(boxes, { frame = frame, size = size })
			end
		end
	end

	local function makeSnow(): (BasePart, ParticleEmitter)
		local part = Instance.new("Part")
		part.Name = TownSky.SNOW_NAME
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(TownSky.SNOW_AREA, 1, TownSky.SNOW_AREA)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Flakes"
		emitter.Texture = "" -- Roblox's soft dot
		emitter.Color = ColorSequence.new(SNOW)
		emitter.LightEmission = 0.35
		emitter.LightInfluence = 0.3
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 0.14),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.1, 0.1),
			NumberSequenceKeypoint.new(0.85, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Lifetime = NumberRange.new(7, 10)
		emitter.Speed = NumberRange.new(2.5, 4)
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.SpreadAngle = Vector2.new(12, 12)
		emitter.Acceleration = Vector3.new(0.5, 0, 0.25)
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
			then TownSky.snowRate(Effects.tier(), Effects.lessSparkle(), Effects.reducedMotion())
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

	local function outsideNow(): boolean
		if not (SpaLayout.ring() :: boolean) then
			return false
		end
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root == nil or not root:IsA("BasePart") then
			return night -- no body for a moment (respawn): keep what shows
		end
		measure()
		if #boxes == 0 then
			return false
		end
		return TownSky.outside((root :: BasePart).Position, boxes, TownMapRules.HOME_MARGIN)
	end

	local function refresh()
		local want = isOn() and outsideNow()
		if want ~= night then
			night = want
			Sky.setNight(want)
		end
		local winter = WinterFx.running(
			LiveFlags.isOn(WinterFx.FLAG),
			Workspace:GetAttribute(WinterFx.EVENT_ATTRIBUTE),
			Workspace:GetAttribute(WinterFx.TOWN_ATTRIBUTE)
		)
		setSnow(night and not winter)
	end

	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownSky.FLAG)
		:Connect(refresh)

	local sinceCheck = 0
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		sinceCheck += dt
		if sinceCheck >= TownSky.CHECK_SECONDS then
			sinceCheck = 0
			refresh()
		end
		local part = snowPart
		if part == nil then
			return
		end
		acc += dt
		if acc < TownSky.STEP then
			return
		end
		acc = 0
		local cam = Workspace.CurrentCamera
		if cam then
			part.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, TownSky.SNOW_HEIGHT, 0))
		end
	end)
	refresh()
end

return TownSky
