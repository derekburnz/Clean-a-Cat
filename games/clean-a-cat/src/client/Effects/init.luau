--!strict
-- Effects: client-only, cosmetic. One pooled ParticleEmitter per preset, moved to where the effect plays.
-- Effects only listen (see Controllers/EffectsController): they never fire remotes, change gameplay state or
-- move a part the server moves. See the animation-vfx skill and docs/vfx/clean-a-cat/effects-list.md.
--
-- API
--   Effects.start()                                 picks the device tier once
--   Effects.stream(preset, position, dragSpeed)     a steady stream at a point, rate from drag speed
--   Effects.streamFrom(preset, cframe, strength)    a steady stream along cframe's +Y (e.g. a nozzle's Air
--                                                   attachment), rate from strength 0..1
--   Effects.stopStream(preset)
--   Effects.burst(preset, position, color?)         one burst at a point, optionally tinted
--   Effects.burstFrom(preset, cframe)               one burst along cframe's +Y
--   Effects.glow(model, seconds)                    a soft outline glow that fades out, then is destroyed
--   Effects.popIn(model, anchor, seconds)           grows a small client-only model from nothing (Back Out), holding
--                                                   `anchor` (an Attachment in it) still, e.g. a bow on its BowSlot
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Comfort = require(script.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local PresetData = require(script:WaitForChild("Presets"))
local Tier = require(script:WaitForChild("Tier"))

type Emitter = PresetData.Emitter

local FAST_DRAG = 30 -- studs per second, matches Audio's CueRules.FAST_DRAG
local FOAM_MIN = 3 -- particles a second while the sponge moves at all

local Effects = {}

local tier: PresetData.Tier = "high"
local started = false
local pool: { [string]: { attachment: Attachment, emitter: ParticleEmitter } } = {}
local activeHighlights = 0

-- Comfort (UI/Comfort) folds Roblox's Reduced Motion together with the Settings card's Less screen shake and Less
-- sparkle toggles. Motion (the bow pop, the glow fade) follows reducedMotion; particle counts follow lessSparkle.
local function reducedMotion(): boolean
	return Comfort.reducedMotion()
end

local function lessSparkle(): boolean
	return Comfort.lessSparkle()
end

local function qualityLevel(): number
	local ok, value = pcall(function()
		return (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value
	end)
	return if ok and type(value) == "number" then value else 0
end

local function sequenceColor(colors: { Color3 }): ColorSequence
	if #colors >= 2 then
		return ColorSequence.new(colors[1], colors[2])
	end
	return ColorSequence.new(colors[1])
end

-- The stops of a preset's size or transparency, evenly spaced over a particle's life.
local function sequenceNumber(stops: { number }): NumberSequence
	local points: { NumberSequenceKeypoint } = {}
	for index, value in stops do
		table.insert(points, NumberSequenceKeypoint.new((index - 1) / (#stops - 1), value))
	end
	return NumberSequence.new(points)
end

local function newEmitter(name: string, preset: Emitter): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	if preset.texture ~= "" then
		emitter.Texture = preset.texture
	end
	emitter.Color = sequenceColor(preset.color)
	emitter.Size = sequenceNumber(preset.size)
	emitter.Transparency = sequenceNumber(preset.transparency)
	emitter.Lifetime = NumberRange.new(preset.lifetime[1], preset.lifetime[2])
	emitter.Speed = NumberRange.new(preset.speed[1], preset.speed[2])
	emitter.SpreadAngle = Vector2.new(preset.spread, preset.spread)
	emitter.Acceleration = preset.acceleration
	emitter.Drag = preset.drag
	emitter.LightEmission = preset.lightEmission
	emitter.ZOffset = preset.zOffset or 0
	emitter.Brightness = preset.brightness or 1
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = 0
	emitter.Enabled = false
	return emitter
end

local function build(
	name: string,
	preset: Emitter
): { attachment: Attachment, emitter: ParticleEmitter }
	local attachment = Instance.new("Attachment")
	attachment.Name = `CleanACat_Fx_{name}`
	local emitter = newEmitter(name, preset)
	emitter.Parent = attachment
	attachment.Parent = workspace.Terrain
	return { attachment = attachment, emitter = emitter }
end

local function get(name: string): ({ attachment: Attachment, emitter: ParticleEmitter }?, Emitter?)
	local preset = PresetData.emitters[tier][name]
	if preset == nil then
		return nil, nil
	end
	local entry = pool[name]
	if entry == nil or entry.attachment.Parent == nil then
		entry = build(name, preset)
		pool[name] = entry
	end
	return entry, preset
end

function Effects.start()
	if started then
		return
	end
	started = true
	tier =
		Tier.pick(UserInputService.TouchEnabled, UserInputService.KeyboardEnabled, qualityLevel())
end

function Effects.reducedMotion(): boolean
	return reducedMotion()
end

function Effects.lessSparkle(): boolean
	return lessSparkle()
end

function Effects.tier(): PresetData.Tier
	return tier
end

-- Writes Rate and Enabled only when they change: stream and streamFrom run on every pointer move or every frame,
-- and a property write costs even when the value is the same (Gameplay-Engineer's phone-lag check, #182).
-- foamRate already returns whole numbers, so the rate only changes in steps of one particle a second.
local function setRate(emitter: ParticleEmitter, rate: number)
	if emitter.Rate ~= rate then
		emitter.Rate = rate
	end
	local on = rate > 0
	if emitter.Enabled ~= on then
		emitter.Enabled = on
	end
end

function Effects.stream(name: string, position: Vector3, dragSpeed: number)
	if not started then
		return
	end
	local entry, preset = get(name)
	if entry == nil or preset == nil then
		return
	end
	entry.attachment.WorldPosition = position
	-- a slow rub still shows a little foam (Sync's pass on dc51ecb saw none): never under FOAM_MIN while moving
	local rate = Tier.foamRate(preset.maxRate, dragSpeed, FAST_DRAG, lessSparkle())
	if dragSpeed > 0 and preset.maxRate > 0 then
		rate = math.max(rate, math.min(FOAM_MIN, preset.maxRate))
	end
	setRate(entry.emitter, rate)
end

function Effects.streamFrom(name: string, cframe: CFrame, strength: number)
	if not started then
		return
	end
	local entry, preset = get(name)
	if entry == nil or preset == nil then
		return
	end
	-- EmissionDirection is Top from newEmitter, so only the aim and the rate can change here.
	if entry.attachment.WorldCFrame ~= cframe then
		entry.attachment.WorldCFrame = cframe
	end
	setRate(
		entry.emitter,
		Tier.foamRate(preset.maxRate, math.clamp(strength, 0, 1), 1, lessSparkle())
	)
end

function Effects.stopStream(name: string)
	local entry = pool[name]
	if entry then
		-- Rate 0 as well: something that puts Enabled back (WashQuiet did, Sync on a77e3e6) never restarts the stream
		setRate(entry.emitter, 0)
	end
end

function Effects.burst(name: string, position: Vector3, color: Color3?)
	if not started then
		return
	end
	local entry, preset = get(name)
	if entry == nil or preset == nil or preset.burst <= 0 then
		return
	end
	entry.emitter.Color = if color then ColorSequence.new(color) else sequenceColor(preset.color)
	entry.attachment.WorldPosition = position
	entry.emitter:Emit(Tier.burst(preset.burst, lessSparkle()))
end

-- `speed`, studs a second, takes the place of the preset's for this burst: a jet that must reach a place. `slowest` is
-- the slowest puff's share of it: low, and the burst is strung out along its way.
function Effects.burstFrom(name: string, cframe: CFrame, speed: number?, slowest: number?)
	if not started then
		return
	end
	local entry, preset = get(name)
	if entry == nil or preset == nil or preset.burst <= 0 then
		return
	end
	entry.attachment.WorldCFrame = cframe
	if speed then
		entry.emitter.Speed = NumberRange.new(speed * (slowest or 0.85), speed)
	end
	entry.emitter:Emit(Tier.burst(preset.burst, lessSparkle()))
end

-- A Highlight on `model` inside the tier's Highlight budget, or nil when the budget is full (or before start). It
-- frees its place in the budget when destroyed; the caller fades it and destroys it.
function Effects.highlight(model: Model, fill: Color3, outline: Color3): Highlight?
	if not started or not model:IsDescendantOf(workspace) then
		return nil
	end
	if activeHighlights >= PresetData.budgets[tier].maxHighlights then
		return nil
	end
	activeHighlights += 1
	local highlight = Instance.new("Highlight")
	highlight.Name = "CleanACat_Fx_Glow"
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillColor = fill
	highlight.OutlineColor = outline
	highlight.FillTransparency = 1
	highlight.OutlineTransparency = 1
	highlight.Adornee = model
	highlight.Parent = model
	local released = false
	highlight.Destroying:Once(function()
		if not released then
			released = true
			activeHighlights -= 1
		end
	end)
	return highlight
end

function Effects.glow(model: Model, seconds: number)
	local made =
		Effects.highlight(model, Color3.fromRGB(255, 250, 235), Color3.fromRGB(255, 255, 255))
	if made == nil then
		return
	end
	local highlight = made :: Highlight
	highlight.FillTransparency = 0.75
	highlight.OutlineTransparency = 0.3
	if reducedMotion() then
		task.delay(seconds, function()
			highlight:Destroy()
		end)
		return
	end
	local fade = TweenService:Create(
		highlight,
		TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ FillTransparency = 1, OutlineTransparency = 1 }
	)
	fade.Completed:Once(function()
		highlight:Destroy()
	end)
	fade:Play()
end

local POP_START = 0.05 -- ScaleTo needs a scale above zero

function Effects.popIn(model: Model, anchor: Attachment, seconds: number)
	if not started or reducedMotion() or not model:IsDescendantOf(workspace) then
		return
	end
	local final = model:GetScale()
	local function scaleKeepingAnchor(scale: number)
		local before = anchor.WorldPosition
		model:ScaleTo(final * scale)
		model:PivotTo(model:GetPivot() + (before - anchor.WorldPosition))
	end
	scaleKeepingAnchor(POP_START)
	local began = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		if model.Parent == nil or anchor.Parent == nil then
			connection:Disconnect()
			return
		end
		local u = math.clamp((os.clock() - began) / seconds, 0, 1)
		local eased = TweenService:GetValue(u, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		scaleKeepingAnchor(math.max(POP_START, eased))
		if u >= 1 then
			connection:Disconnect()
		end
	end)
end

return Effects
