--!strict
-- PhoneSteps (switch phoneSteps, issue 2383; Derek's phone test 2026-12-08: "on mobile the circles showing progress
-- of steps change from numbers to circles and are too low same with bar, the actual text inside the bar showing
-- progress feels off and kinda buggy sometimes also like its stuck as a bubble inside the bar"). Client only.
--   the wash's step circles (the pips under "Step 2 of 4 · Brush the fur", the progress on a phone, where the tick
--   list card does not fit) carry their step's number until it is done, then the tick; the number shrinks with the
--   circle, it never goes
--   on a phone held sideways the step line moves up into the middle of Roblox's top bar row, so the circles and the
--   wash bar under it sit about a bar's height higher; it stays where it was when the line would reach Roblox's own
--   buttons on the left or the HUD's pictures on the right
--   the bar's cheer ("Almost!") is white words with an ink outline on the bar itself, sized to the bar and fading as
--   one piece, never a white pill (WashMeter)
--
--   PhoneSteps.isOn()                               the switch
--   PhoneSteps.number(pip, place, done, size)       the circle's number: `place` (1-based) unless `done`
--   PhoneSteps.lift(line, root, scale, short)       the step line's Y offset from the root's top, in real px: in the
--                                                   top bar row with the switch on a short screen when it fits, else
--                                                   nil (keep the usual place)
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local PhoneSteps = {}

PhoneSteps.FLAG = "phoneSteps"
PhoneSteps.NUMBER_SHARE = 0.62 -- the number's size against the circle's
local BAR_MIN = 44 -- real px: a top bar row shorter than this (or none) keeps the line under it
local LEFT_GAP = 8 -- real px clear of Roblox's own buttons at the bar's left
local RIGHT_ROOM = 240 -- design px at the right of the bar row kept for the HUD's pictures (Quests, Daily, gear)
local NUMBER_INK = 2 -- the number's ink outline

function PhoneSteps.isOn(): boolean
	return LiveFlags.isOn(PhoneSteps.FLAG)
end

function PhoneSteps.number(pip: Frame, place: number, done: boolean, size: number)
	local label = pip:FindFirstChild("Num") :: TextLabel?
	if label == nil then
		local made = Instance.new("TextLabel")
		made.Name = "Num"
		made.BackgroundTransparency = 1
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.Position = UDim2.fromScale(0.5, 0.5)
		made.Size = UDim2.fromScale(1, 1)
		made.Font = Kit.FONT
		made.TextColor3 = Kit.INK
		made.Parent = pip
		label = made
	end
	local shown = label :: TextLabel
	local on = PhoneSteps.isOn() and place > 0 and not done
	shown.Visible = on
	if on then
		local text = tostring(place)
		if shown.Text ~= text then
			shown.Text = text
		end
		shown.TextSize = math.max(10, math.floor(size * PhoneSteps.NUMBER_SHARE))
		local ink = shown:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if ink == nil then
			local made = Kit.stroke(shown, NUMBER_INK)
			made.Color = Kit.WHITE
			made.Transparency = 0.2
		end
	end
end

-- The step line's place in the top bar row, or nil to keep it under the row.
function PhoneSteps.lift(line: GuiObject, root: GuiObject, scale: number, short: boolean): number?
	if not (short and PhoneSteps.isOn()) then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	local high = inset.Y
	if high < BAR_MIN then
		return nil
	end
	-- the step words are the line's first child; the circles follow under it. (stepLineRow, issue 3226) They stand
	-- in a row with their picture, "StepRow", which is as wide and tall as the words with their picture.
	local words = (line:FindFirstChild("StepRow") or line:FindFirstChild("Step")) :: GuiObject?
	local wordsW = if words then words.AbsoluteSize.X else line.AbsoluteSize.X
	local wordsH = if words then words.AbsoluteSize.Y else 0
	if wordsW <= 0 then
		return nil
	end
	local middle = root.AbsolutePosition.X + root.AbsoluteSize.X / 2
	local leftmost = GuiService.TopbarInset.Min.X + LEFT_GAP - inset.X
	local rightmost = root.AbsolutePosition.X + root.AbsoluteSize.X - RIGHT_ROOM * scale
	if middle - wordsW / 2 < leftmost or middle + wordsW / 2 > rightmost then
		return nil
	end
	return math.floor(-high + math.max(0, (high - wordsH) / 2) + 0.5)
end

return PhoneSteps
