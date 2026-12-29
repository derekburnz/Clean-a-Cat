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
--   ShopMotion.grow(card, button, rise)  (shopPage, issue 4752) a card grows a little under the mouse or a controller's
--                              selection on its button, and shrinks while pressed; no card moves under a finger's scroll
--   ShopMotion.moved()         (shopScroll, issue 5176) the page the cards stand on has just scrolled
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PreloadRules = require(Shared:WaitForChild("PreloadRules"))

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

local GROW_SECONDS = 0.12
local PRESS_CARD, PRESS_BUTTON = 0.985, 0.95
local PRESSES: { [Enum.UserInputType]: boolean } = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}

-- (switch shopScroll, issue 5176) A card that changes size has every word on it drawn again at each step. While the page
-- scrolls, cards pass under a still mouse one after another, so none changes size until the page has rested; and a
-- finger that starts a scroll on a price button presses the button alone, not its whole card.
local REST = 0.12 -- seconds
local movedAt = -REST
function ShopMotion.moved()
	movedAt = os.clock()
end

-- `card` and `button` stand on their middles (AnchorPoint 0.5) in places of their own size, so growing moves nothing
-- else. A `button` that breathes only makes its card grow. `rise` and `pop` are the card's and the button's scale while
-- picked. With Reduce Motion or on low graphics the sizes change at once.
function ShopMotion.grow(card: GuiObject, button: GuiObject?, rise: number, pop: number)
	local press = if button then button:FindFirstChildWhichIsA("GuiButton", true) else nil
	-- a button that breathes keeps to that: two tweens on one scale stop each other
	local still = button ~= nil and button:FindFirstChild("ShopMotionScale") ~= nil
	local over, overButton, picked, down = false, false, false, false
	local finger, waits = false, false
	local function to(object: GuiObject, scale: number)
		local held = scaleOn(object)
		if ShopMotion.on() then
			local info =
				TweenInfo.new(GROW_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(held, info, { Scale = scale }):Play()
		else
			held.Scale = scale
		end
	end
	local function cardNow()
		if LiveFlags.isOn(PreloadRules.SCROLL_FLAG) then
			if waits then
				return
			elseif os.clock() - movedAt < REST then
				waits = true
				task.delay(REST, function()
					waits = false
					if card.Parent then
						cardNow()
					end
				end)
				return
			end
		end
		to(card, if down and not finger then PRESS_CARD elseif over or picked then rise else 1)
	end
	local function now()
		cardNow()
		if button and not still then
			to(button, if down then PRESS_BUTTON elseif overButton or picked then pop else 1)
		end
	end
	local function mouse(): boolean
		return UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch
	end
	card.MouseEnter:Connect(function()
		over = mouse()
		now()
	end)
	card.MouseLeave:Connect(function()
		over, down = false, false
		now()
	end)
	if press == nil then
		return
	end
	press.MouseEnter:Connect(function()
		overButton = mouse()
		now()
	end)
	press.MouseLeave:Connect(function()
		overButton, down = false, false
		now()
	end)
	press.SelectionGained:Connect(function()
		picked = true
		now()
	end)
	press.SelectionLost:Connect(function()
		picked, down = false, false
		now()
	end)
	local function isPress(input: InputObject): boolean
		return PRESSES[input.UserInputType] == true or input.KeyCode == Enum.KeyCode.ButtonA
	end
	press.InputBegan:Connect(function(input: InputObject)
		if isPress(input) then
			finger = input.UserInputType == Enum.UserInputType.Touch
				and LiveFlags.isOn(PreloadRules.SCROLL_FLAG)
			down = true
			now()
		end
	end)
	press.InputEnded:Connect(function(input: InputObject)
		if isPress(input) then
			down = false
			now()
		end
	end)
end

return ShopMotion
