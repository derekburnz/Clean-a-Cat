--!strict
-- Motion: how a window arrives and how a button answers a press. A trial (#183) behind the live switch springUi,
-- off by default: while it is off nothing moves, exactly as before. While it is on:
--
--   Motion.popIn(window)   the window grows from 85% to full size on a quick spring with no overshoot (settled in about 0.19 s)
--   Motion.press(button, look?)   the button squashes to 92% while held and springs back on release. With `look`, asked
--                          at each press, the piece it returns squashes in the button's place, so the button's own tap
--                          area keeps its size under the finger (issue 5031)
--
-- Springs come from spr (shared/Vendor/spr.luau, MIT), required only when the switch is on. They animate a UIScale
-- child, so layout and the UI gate's sizes are untouched. Reduced Motion (GuiService.ReducedMotionEnabled) skips
-- all of it. If the owner keeps the trial, the house numbers go into the animation-vfx skill; if he drops it, this
-- file, the switch and the vendored spr are removed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Motion = {}

local FLAG = "springUi"
-- Issue 809 (Design-Agent, 2026-11-26): the open settles in under 0.2 s with a plain ease out and no overshoot (bounce
-- is kept for reward moments only); close stays instant. Damping 1 is a critically damped spring, which never
-- overshoots; it settles to 2% in about 5.8 / (2 pi * frequency) seconds: 5.8 / 31.4 is about 0.19 s.
local POP_FROM = 0.85
local POP_DAMPING, POP_FREQUENCY = 1, 5
local PRESS_SCALE = 0.92
local PRESS_DAMPING, PRESS_FREQUENCY = 0.5, 6
local RELEASE_DAMPING, RELEASE_FREQUENCY = 0.45, 5

type Spr = {
	target: (Instance, number, number, { [string]: any }) -> (),
	stop: (Instance, string?) -> (),
}

local sprModule: Spr? = nil
local function springs(): Spr
	local loaded = sprModule
	if loaded == nil then
		loaded = require(Shared:WaitForChild("Vendor"):WaitForChild("spr")) :: any
		sprModule = loaded
	end
	return loaded :: Spr
end

local function active(): boolean
	return LiveFlags.isOn(FLAG) and not Comfort.reducedMotion()
end

local function existingScale(gui: GuiObject): UIScale?
	local found = gui:FindFirstChild("MotionScale")
	if found ~= nil and found:IsA("UIScale") then
		return found :: UIScale
	end
	return nil
end

local function scaleOf(gui: GuiObject): UIScale
	local existing = existingScale(gui)
	if existing ~= nil then
		return existing
	end
	local scale = Instance.new("UIScale")
	scale.Name = "MotionScale"
	scale.Parent = gui
	return scale
end

function Motion.popIn(gui: GuiObject)
	if not active() then
		local existing = existingScale(gui)
		if existing ~= nil then
			existing.Scale = 1
		end
		return
	end
	local scale = scaleOf(gui)
	local spr = springs()
	spr.stop(scale)
	scale.Scale = POP_FROM
	spr.target(scale, POP_DAMPING, POP_FREQUENCY, { Scale = 1 })
end

-- (tabFade, issue 3322) A window opened by a tab tap does not pop in: its group's window was already on the screen, so
-- it shows at full size at once (a pop still running on it, from an open a moment ago, stops there).
function Motion.still(gui: GuiObject)
	local existing = existingScale(gui)
	if existing == nil then
		return
	end
	if sprModule ~= nil then
		springs().stop(existing)
	end
	existing.Scale = 1
end

-- (tabFade, issue 3322; Derek 2026-12-16: "make the pets / looks menu transition better as well as other menus that
-- switch between tabs") The body of a window opened by a tab tap fades in under its band, which stays as it was:
-- two covers in the card's own colour over the body (a square one under the band, a round cornered one at the
-- bottom, as the card's corners are round), clear in FADE_SECONDS, then gone. None with Reduced Motion. The tab row,
-- the X and the card's outline are never covered.
local FADE_SECONDS = 0.16
local FADE_NAME = "TabFade"
local CARD_CORNER = 26 -- design px, the card's corner (UI/Window)

-- The two covers in the card's own colour over its body, any older ones gone.
local function makeCovers(card: GuiObject, band: GuiObject): { Frame }
	for _, child in card:GetChildren() do
		if child.Name == FADE_NAME then
			child:Destroy()
		end
	end
	local top = band.Size.Y.Offset
	local colour = if card:IsA("Frame")
		then (card :: Frame).BackgroundColor3
		else Color3.new(1, 1, 1)
	local square = Instance.new("Frame")
	square.Name = FADE_NAME
	square.BorderSizePixel = 0
	square.BackgroundColor3 = colour
	square.BackgroundTransparency = 0
	square.Position = UDim2.fromOffset(0, top)
	square.Size = UDim2.new(1, 0, 1, -top - CARD_CORNER)
	square.ZIndex = 2 -- over the card's stack, under its X (3)
	local round = square:Clone() :: Frame
	round.AnchorPoint = Vector2.new(0, 1)
	round.Position = UDim2.fromScale(0, 1)
	round.Size = UDim2.new(1, 0, 0, 2 * CARD_CORNER)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, CARD_CORNER)
	corner.Parent = round
	square.Parent = card
	round.Parent = card
	return { square, round }
end

-- Clears the covers in FADE_SECONDS (at once with `now`), then they are gone.
local function clearCovers(covers: { Frame }, now: boolean)
	local info = TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, cover in covers do
		if now or cover.Parent == nil then
			cover:Destroy()
		else
			local tween = TweenService:Create(cover, info, { BackgroundTransparency = 1 })
			tween.Completed:Connect(function()
				cover:Destroy()
			end)
			tween:Play()
		end
	end
end

function Motion.fadeBody(card: GuiObject, band: GuiObject)
	if Comfort.reducedMotion() then
		for _, child in card:GetChildren() do
			if child.Name == FADE_NAME then
				child:Destroy()
			end
		end
		return
	end
	clearCovers(makeCovers(card, band), false)
end

-- (shelfReady, issue 3584) The same covers held over the body until the returned function is called, then cleared as
-- fadeBody clears them (at once with Reduced Motion): a window whose pictures are still coming down shows its band and
-- X at once and its body only when it is whole, never its pictures popping in one by one.
function Motion.coverBody(card: GuiObject, band: GuiObject): () -> ()
	local covers = makeCovers(card, band)
	local done = false
	return function()
		if done then
			return
		end
		done = true
		clearCovers(covers, Comfort.reducedMotion())
	end
end

local PRESS_INPUTS = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}

local function isPress(input: InputObject): boolean
	return PRESS_INPUTS[input.UserInputType] == true or input.KeyCode == Enum.KeyCode.ButtonA
end

function Motion.press(button: GuiButton, look: (() -> GuiObject)?)
	local pressed: GuiObject = button
	button.InputBegan:Connect(function(input: InputObject)
		if isPress(input) and active() then
			pressed = if look then look() else button
			springs().target(
				scaleOf(pressed),
				PRESS_DAMPING,
				PRESS_FREQUENCY,
				{ Scale = PRESS_SCALE }
			)
		end
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if not isPress(input) then
			return
		end
		local existing = existingScale(pressed)
		if existing ~= nil and sprModule ~= nil then
			springs().target(existing, RELEASE_DAMPING, RELEASE_FREQUENCY, { Scale = 1 })
		end
	end)
end

return Motion
