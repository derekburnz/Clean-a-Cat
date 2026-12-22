--!strict
-- SmallFit: what the five windows of the switch smallFit (issue 3888) share on a small phone. The numbers are in
-- shared/SmallFitRules.
--
-- Kit.minText's floor is in screen px where no TextScaled is set: a UIScale does not scale a UITextSizeConstraint, so
-- on a phone (scale 0.75) Studio draws such words at 19 px, not 14, and a name's second line has no room in its box.
-- Words sized here keep the size they are given.
--
--   SmallFit.on()                                  the switch
--   SmallFit.short()                               the switch, on a phone held sideways
--   SmallFit.keep(label, size)                     draws `label` at `size` design px, whatever its floor says
--   SmallFit.grow()                                how much larger the player's text size draws words
--   SmallFit.name(label, text, most, room, high)   a name of one or more words, whole, inside room x high
--   SmallFit.closeRoom()                           design px such a card's first row ends short, for the X in its corner
--   SmallFit.cardRoom()                            design px a card may be tall on a very short phone, else nil
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SmallFitRules = require(Shared:WaitForChild("SmallFitRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local SmallFit = {}

local LEAST_REAL = 9 -- screen px: no words smaller than this
local LEAST_NAME = 13 -- design px

function SmallFit.on(): boolean
	return LiveFlags.isOn(SmallFitRules.FLAG)
end

function SmallFit.short(): boolean
	local _, short = Kit.screenScale()
	return short and SmallFit.on()
end

function SmallFit.measure(text: string, size: number): number
	return TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X
end

function SmallFit.keep(label: TextLabel, size: number)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		(limit :: UITextSizeConstraint).MinTextSize = LEAST_REAL
	end
	label.TextSize = size
end

-- How much larger the player's Roblox text size draws words (1 to 1.5).
function SmallFit.grow(): number
	local ok, setting = pcall(function()
		return GuiService.PreferredTextSize
	end)
	return if ok and typeof(setting) == "EnumItem" then Comfort.textScaleOf(setting.Name) else 1
end

function SmallFit.name(label: TextLabel, text: string, most: number, room: number, high: number)
	-- the player's Roblox text size draws the words larger than they are measured: their box is that much smaller
	local grow = SmallFit.grow()
	SmallFit.keep(
		label,
		SmallFitRules.wordSize(
			text,
			most,
			math.ceil(LEAST_NAME / grow),
			room / grow,
			high / grow,
			SmallFit.measure
		)
	)
	label.TextWrapped = true
	label.Text = text
end

function SmallFit.cardRoom(): number?
	local scale, _, tiny = Kit.screenScale()
	local camera = Workspace.CurrentCamera
	if not tiny or camera == nil or not SmallFit.on() then
		return nil
	end
	return SmallFitRules.room(camera.ViewportSize.Y, GuiService:GetGuiInset().Y, scale)
end

function SmallFit.closeRoom(): number
	return if SmallFit.cardRoom() then SmallFitRules.CLOSE_ROOM else 0
end

return table.freeze(SmallFit)
