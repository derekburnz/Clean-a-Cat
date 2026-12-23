--!strict
-- ShopMotion: the Shop's gentle movement (switch shopLook, issue 2335; Derek 2026-12-08: "use some movement in the
-- store sections to help show and sell stuff well"; monetization deep dive pick 5: "movement shows the item, it does
-- not hurry anyone"). Each helper starts one looping tween on the thing it is given and nothing else; the tween is
-- cancelled with the thing when the Shop redraws. All of it does nothing with Reduce Motion (Comfort) or on low graphics, and
-- nothing here changes layout: rotation and UIScale only, plus one shine that sweeps a card's own gradient.
--
--   ShopMotion.on()            whether motion runs now
--   ShopMotion.sway(icon)      a picture rocks slowly a few degrees each way
--   ShopMotion.breathe(holder) a frame (the big card's price button holder) grows and shrinks a little, slowly
--   ShopMotion.pulse(tag)      a tag grows and shrinks a little, a beat quicker
--   ShopMotion.shine(card, base, light)  one soft light band crosses the card every few seconds (the card's
--                              background turns white and a UIGradient draws `base` with the moving `light` band)
--   ShopMotion.nudge(face)     a tab's face grows three times and settles (the Codes tab after the stand opens the Shop)
local TweenService = game:GetService("TweenService")

local Comfort = require(script.Parent:WaitForChild("Comfort"))

local ShopMotion = {}

local SWAY_DEGREES = 4
local SWAY_SECONDS = 2.4
local BREATHE_SCALE = 1.05
local BREATHE_SECONDS = 1.3
local PULSE_SCALE = 1.08
local PULSE_SECONDS = 0.9
local SHINE_SECONDS = 1.1
local SHINE_EVERY = 3.5 -- seconds between shines
local NUDGE_SCALE = 1.18
local NUDGE_SECONDS = 0.35
local LOW_QUALITY = 3 -- Roblox graphics levels 1 to 3 count as low (0 is Automatic)

local function qualityLevel(): number
	local ok, value = pcall(function()
		return (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value
	end)
	return if ok and type(value) == "number" then value else 0
end

function ShopMotion.on(): boolean
	if Comfort.reducedMotion() then
		return false
	end
	local level = qualityLevel()
	return level == 0 or level > LOW_QUALITY
end

local function loop(target: Instance, seconds: number, goal: { [string]: any }, delay: number?)
	local info = TweenInfo.new(
		seconds,
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut,
		-1,
		delay == nil,
		delay or 0
	)
	local tween = TweenService:Create(target, info, goal)
	-- (issue 4031) A tween that repeats for ever never ends by itself: each Shop redraw left its tweens behind on the
	-- destroyed pictures (6 to 15 a visit). It is cancelled when its target goes.
	target.Destroying:Connect(function()
		tween:Cancel()
	end)
	tween:Play()
end

local function scaleOn(object: GuiObject): UIScale
	local found = object:FindFirstChild("ShopMotionScale")
	if found and found:IsA("UIScale") then
		return found :: UIScale
	end
	local scale = Instance.new("UIScale")
	scale.Name = "ShopMotionScale"
	scale.Parent = object
	return scale
end

function ShopMotion.sway(icon: GuiObject)
	if not ShopMotion.on() then
		return
	end
	icon.Rotation = -SWAY_DEGREES
	loop(icon, SWAY_SECONDS, { Rotation = SWAY_DEGREES })
end

function ShopMotion.breathe(holder: GuiObject)
	if not ShopMotion.on() then
		return
	end
	loop(scaleOn(holder), BREATHE_SECONDS, { Scale = BREATHE_SCALE })
end

function ShopMotion.pulse(tag: GuiObject)
	if not ShopMotion.on() then
		return
	end
	loop(scaleOn(tag), PULSE_SECONDS, { Scale = PULSE_SCALE })
end

function ShopMotion.shine(card: GuiObject, base: Color3, light: Color3)
	if not ShopMotion.on() then
		return
	end
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Shine"
	gradient.Rotation = 20
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, base),
		ColorSequenceKeypoint.new(0.42, base),
		ColorSequenceKeypoint.new(0.5, light),
		ColorSequenceKeypoint.new(0.58, base),
		ColorSequenceKeypoint.new(1, base),
	})
	gradient.Offset = Vector2.new(-1, 0)
	gradient.Parent = card
	loop(gradient, SHINE_SECONDS, { Offset = Vector2.new(1, 0) }, SHINE_EVERY)
end

function ShopMotion.nudge(face: GuiObject)
	if not ShopMotion.on() then
		return
	end
	local info = TweenInfo.new(
		NUDGE_SECONDS,
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut,
		2, -- three grows and settles (each repeat is one more there and back)
		true
	)
	TweenService:Create(scaleOn(face), info, { Scale = NUDGE_SCALE }):Play()
end

return ShopMotion
