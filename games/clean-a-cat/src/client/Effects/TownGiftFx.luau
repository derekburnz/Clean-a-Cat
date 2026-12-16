--!strict
-- TownGiftFx: the Christmas town gifts' motion and sparkle on this client (switch townGifts; issues 2560, 2562).
--   * Each gift box turns slowly and bobs a little, a soft pink glow under it, and a red ! marker floats over it,
--     bouncing and pulsing so it reads from across the town. TownGiftController says when the ! shows
--     (TownGiftRules.markerShown: outside the own spa, or in sight).
--   * A pickup bursts where the gift stood: a white and pink sparkle burst, a ring that spreads over the ground and a
--     quick light, then the roll pop-up (UI/TownGiftRoll) takes over.
--   * (softMarks, issue 3301; Derek 2026-12-16: "less big and aggressive ... a nice bonus not something needed to
--     go to") the ! is about half the size, rose red, sits lower, sways slowly with no bounce or pulse and is seen
--     from less far (TownGiftFx.markLook).
-- Reduced Motion: the box and ! hold still and the burst is smaller with no ring. Client only and cosmetic: nothing
-- here collides, catches a ray or is touched; the server's gift stays where it is, only this client sees it turn.
--
--   TownGiftFx.attach(model)   starts the motion and marker on one gift (once; it stops when the model goes)
--   TownGiftFx.setMarker(model, shown, soft)
--   TownGiftFx.markLook(soft) -> MarkLook   pure: the !'s size, height, motion and reach
--   TownGiftFx.burst(at)       the pickup burst at the gift's ground spot
--   TownGiftFx.bob(t, still) -> number    pure: studs over the rest at t seconds
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))

local TownGiftFx = {}

TownGiftFx.TURN = 0.6 -- radians a second
TownGiftFx.BOB = 0.25 -- studs
TownGiftFx.PERIOD = 1.6 -- seconds a bob takes
TownGiftFx.MARK_HEIGHT = 5.2 -- studs over the gift's ground spot
TownGiftFx.MARK_BOUNCE = 0.5 -- studs
TownGiftFx.MARK_SIZE = 3 -- studs: the ! disc's side, so it grows nearer like a world piece
TownGiftFx.MARK_MIN_PX = 34 -- px: never smaller than this far away
export type MarkLook = {
	studs: number,
	minPx: number,
	height: number,
	bounce: number, -- studs
	period: number, -- seconds a bounce (plain) or a full sway (soft) takes
	pulse: number, -- share of the disc's size it breathes by
	distance: number,
	rim: number,
	soft: boolean,
}
local PLAIN_LOOK: MarkLook = table.freeze({
	studs = TownGiftFx.MARK_SIZE,
	minPx = TownGiftFx.MARK_MIN_PX,
	height = TownGiftFx.MARK_HEIGHT,
	bounce = TownGiftFx.MARK_BOUNCE,
	period = 0.7,
	pulse = 0.06,
	distance = 400,
	rim = 3,
	soft = false,
})
local SOFT_LOOK: MarkLook = table.freeze({
	studs = 1.5,
	minPx = 16,
	height = 4.2,
	bounce = 0.15,
	period = 3,
	pulse = 0,
	distance = 150,
	rim = 2,
	soft = true,
})

function TownGiftFx.markLook(soft: boolean): MarkLook
	return if soft then SOFT_LOOK else PLAIN_LOOK
end

local RED = Color3.fromHex("F23D4F")
local SOFT_RED = Color3.fromHex("F27D86")
local SOFT_RED_DARK = Color3.fromHex("C9505C")
local RED_DARK = Color3.fromHex("9E1C2B")
local PINK = Color3.fromHex("FF8FB8")
local WHITE = Color3.new(1, 1, 1)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

function TownGiftFx.bob(t: number, still: boolean): number
	if still then
		return 0
	end
	return TownGiftFx.BOB * (0.5 - 0.5 * math.cos(t * math.pi * 2 / TownGiftFx.PERIOD))
end

type Entry = {
	model: Model,
	base: CFrame,
	marker: BillboardGui,
	mark: Frame,
	born: number,
	shown: boolean,
	soft: boolean,
}

-- Dresses a gift's ! in the plain or the soft look.
local function dress(gui: BillboardGui, disc: Frame, look: MarkLook)
	gui.Size = UDim2.new(look.studs, look.minPx, look.studs, look.minPx)
	gui.StudsOffsetWorldSpace = Vector3.new(0, look.height, 0)
	gui.MaxDistance = look.distance
	disc.Size = UDim2.fromScale(0.72, 0.72)
	disc.BackgroundColor3 = if look.soft then SOFT_RED else RED
	local rim = disc:FindFirstChild("Rim")
	if rim and rim:IsA("UIStroke") then
		(rim :: UIStroke).Thickness = look.rim
	end
	local glow = disc:FindFirstChildOfClass("UIGradient") :: UIGradient?
	if glow then
		glow.Color = if look.soft
			then ColorSequence.new(SOFT_RED, SOFT_RED_DARK)
			else ColorSequence.new(RED, RED_DARK)
	end
	local bang = disc:FindFirstChild("Bang")
	local ink = if bang then bang:FindFirstChildOfClass("UIStroke") :: UIStroke? else nil
	if ink then
		ink.Color = if look.soft then SOFT_RED_DARK else RED_DARK
		ink.Thickness = if look.soft then 1 else 2
	end
end
local entries: { [Model]: Entry } = {}
local stepping: RBXScriptConnection? = nil

local function marker(model: Model): (BillboardGui, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Name = "CleanACat_Fx_GiftMark"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.new(
		TownGiftFx.MARK_SIZE,
		TownGiftFx.MARK_MIN_PX,
		TownGiftFx.MARK_SIZE,
		TownGiftFx.MARK_MIN_PX
	)
	gui.StudsOffsetWorldSpace = Vector3.new(0, TownGiftFx.MARK_HEIGHT, 0)
	gui.MaxDistance = 400
	gui.Enabled = false
	local disc = Instance.new("Frame")
	disc.Name = "Disc"
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(0.72, 0.72)
	disc.BackgroundColor3 = RED
	disc.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = disc
	local rim = Instance.new("UIStroke")
	rim.Name = "Rim"
	rim.Color = WHITE
	rim.Thickness = 3
	rim.Parent = disc
	local glow = Instance.new("UIGradient")
	glow.Color = ColorSequence.new(RED, RED_DARK)
	glow.Rotation = 90
	glow.Parent = disc
	local bang = Instance.new("TextLabel")
	bang.Name = "Bang"
	bang.BackgroundTransparency = 1
	bang.Size = UDim2.fromScale(1, 1)
	bang.Font = Enum.Font.FredokaOne
	bang.Text = "!"
	bang.TextColor3 = WHITE
	bang.TextScaled = true
	bang.Parent = disc
	local ink = Instance.new("UIStroke")
	ink.Color = RED_DARK
	ink.Thickness = 2
	ink.Parent = bang
	local part: Instance? = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	local anchor: Instance = part or model
	gui.Adornee = anchor
	gui.Parent = anchor
	return gui, disc
end

local function step()
	local t = os.clock()
	local still = Comfort.reducedMotion()
	for model, entry in entries do
		if model.Parent == nil then
			entries[model] = nil
			continue
		end
		local age = t - entry.born
		if not still then
			local lift = TownGiftFx.bob(age, false)
			model:PivotTo(
				entry.base * CFrame.new(0, lift, 0) * CFrame.Angles(0, age * TownGiftFx.TURN, 0)
			)
		end
		if entry.shown and entry.soft then
			-- (softMarks) a slow sway, no bounce and no pulse
			local look = SOFT_LOOK
			local sway = if still
				then 0
				else look.bounce * (0.5 - 0.5 * math.cos(age * math.pi * 2 / look.period))
			entry.marker.StudsOffsetWorldSpace = Vector3.new(0, look.height + sway, 0)
		elseif entry.shown then
			local bounce = if still
				then 0
				else TownGiftFx.MARK_BOUNCE * math.abs(math.sin(age * math.pi / 0.7))
			entry.marker.StudsOffsetWorldSpace = Vector3.new(0, TownGiftFx.MARK_HEIGHT + bounce, 0)
			local pulse = if still then 0.72 else 0.68 + 0.06 * math.sin(age * 5)
			entry.mark.Size = UDim2.fromScale(pulse, pulse)
		end
	end
	if next(entries) == nil and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end

function TownGiftFx.attach(model: Model)
	if entries[model] then
		return
	end
	local gui, disc = marker(model)
	-- a soft pink glow under the box
	local anchor = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if anchor then
		local light = Instance.new("PointLight")
		light.Name = "CleanACat_Fx_GiftGlow"
		light.Color = PINK
		light.Range = 8
		light.Brightness = 1.2
		light.Shadows = false
		light.Parent = anchor
	end
	entries[model] = {
		model = model,
		base = model:GetPivot(),
		marker = gui,
		mark = disc,
		born = os.clock(),
		shown = false,
		soft = false,
	}
	if stepping == nil then
		stepping = RunService.RenderStepped:Connect(step)
	end
end

function TownGiftFx.setMarker(model: Model, shown: boolean, soft: boolean?)
	local entry = entries[model]
	if entry == nil then
		return
	end
	local wantSoft = soft == true
	if entry.soft ~= wantSoft then
		entry.soft = wantSoft
		dress(entry.marker, entry.mark, TownGiftFx.markLook(wantSoft))
	end
	if entry.shown == shown then
		return
	end
	entry.shown = shown
	entry.marker.Enabled = shown
end

local function emitter(
	parent: Instance,
	colors: { Color3 },
	count: number,
	speed: number,
	size: number
)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = SPARK
	sparks.Color = ColorSequence.new(colors[1], colors[2] or colors[1])
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(0.4, size * 1.1),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Transparency = NumberSequence.new(0, 0.6)
	sparks.Lifetime = NumberRange.new(0.5, 0.9)
	sparks.Speed = NumberRange.new(speed * 0.6, speed)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Acceleration = Vector3.new(0, -14, 0)
	sparks.Drag = 3
	sparks.LightEmission = 0.8
	sparks.Rotation = NumberRange.new(0, 360)
	sparks.RotSpeed = NumberRange.new(-180, 180)
	sparks.Rate = 0
	sparks.Parent = parent
	sparks:Emit(count)
end

function TownGiftFx.burst(at: Vector3)
	local less = Comfort.lessSparkle()
	local holder = Instance.new("Part")
	holder.Name = "CleanACat_Fx_GiftBurst"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(at + Vector3.new(0, 1.5, 0))
	holder.Parent = Workspace
	emitter(holder, { WHITE, PINK }, if less then 12 else 34, 22, 0.9)
	emitter(holder, { PINK, Color3.fromHex("FFD1E3") }, if less then 6 else 18, 14, 0.6)
	local light = Instance.new("PointLight")
	light.Color = PINK
	light.Range = 14
	light.Brightness = if less then 1 else 4
	light.Parent = holder
	TweenService
		:Create(light, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Brightness = 0,
		})
		:Play()
	if not Comfort.reducedMotion() then
		-- a ring that spreads over the ground and fades
		local ring = Instance.new("Part")
		ring.Name = "Ring"
		ring.Shape = Enum.PartType.Cylinder
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Material = Enum.Material.Neon
		ring.Color = PINK
		ring.Transparency = 0.25
		ring.Size = Vector3.new(0.15, 2, 2)
		ring.CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Parent = holder
		TweenService
			:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.15, 16, 16),
				Transparency = 1,
			})
			:Play()
	end
	task.delay(1.5, function()
		holder:Destroy()
	end)
end

return TownGiftFx
