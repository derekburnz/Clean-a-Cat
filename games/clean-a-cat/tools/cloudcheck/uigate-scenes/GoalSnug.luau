--!nocheck
-- GoalSnug (issue 4004, switch goalSnug): the Next goal card sat about 50 px left of the coin pill on Derek's PC with
-- goalEdge on. Its holder grew by AutomaticSize around a tap button sized by Scale of that holder; Roblox feeds such a
-- child back into the box, the shim does not (check `autoscale`), so scene GoalEdge passed. `stretch` widens the
-- holder by what Derek's picture shows, only while it is built that way. The "on" scenes fail when the card then
-- leaves the pill's edge, or when the tap button is not exactly over the card, also after the goal's words change the
-- card's height. The "off" scene draws the card as Derek saw it.
local h = ...

local STRETCH = 40 -- design px the holder was wider than the card in Derek's picture

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function find(name, parentName)
	for _, o in gui():GetDescendants() do
		if o.Name == name and o:IsA("GuiObject") and o.Parent.Name == parentName then
			return o
		end
	end
	error(`goalSnug: no {name} in {parentName}`)
end

local function rimOf(frame)
	local rim = frame:FindFirstChildOfClass("UIStroke")
	if not rim or not rim.Enabled then
		return 0
	end
	local scale = 1
	local up = frame
	while up and up:IsA("GuiObject") do
		local s = up:FindFirstChildOfClass("UIScale")
		if s then
			scale *= s.Scale
		end
		up = up.Parent
	end
	return rim.Thickness * scale
end

local function goal(text)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	local at = math.min(14, #GuideRules.PATH)
	local line = table.clone(GuideViewRules.line(GuideRules.PATH_BASE + at, 0, false, nil))
	line.text = text or line.text
	h.UI.setGuide(line)
	h.UIShim.advance(0.1)
end

local function stretch()
	local holder = find("Card", "QuestTracker").Parent
	local tap = find("StartedTap", "QuestTracker")
	if holder.AutomaticSize ~= Enum.AutomaticSize.None and tap.Visible and tap.Size.X.Scale > 0 then
		holder.Size = UDim2.fromOffset(find("Card", "QuestTracker").Size.X.Offset + STRETCH, 0)
	end
end

-- where the coins end: the pill's rim, or with coinsBare (issue 4756) the outline of the number
local function coinsRight(coins)
	local last = if rimOf(coins) > 0 then coins else coins:FindFirstChild("Amount")
	return last.AbsolutePosition.X + last.AbsoluteSize.X + rimOf(last)
end

local function show(on)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"hudTidy",
			"goalCardPanel",
			"questTracker",
			"guideQuest",
			"guideGo",
			"goSmall",
			"goalPics",
			"gettingStarted",
			"goalTapAll",
			"hudDeclutter",
			"noDayDots",
			"goalPath",
			"goalCardFill",
			"goalTouch",
			"goalEdge",
		}
	do
		h.flag(name, true)
	end
	h.flag("goalSnug", on)
	h.hud(true)
	h.UI.setCoins(13633)
	goal()
	stretch()
end

local function check(when)
	local coins, card = find("Coins", "Root"), find("Card", "QuestTracker")
	local tap = find("StartedTap", "QuestTracker")
	if not coins.Visible or not card.Parent.Visible then
		error(`goalSnug: no coin pill or no goal card ({when})`)
	end
	local pillRight = coinsRight(coins)
	local cardRight = card.AbsolutePosition.X + card.AbsoluteSize.X + rimOf(card)
	if math.abs(pillRight - cardRight) > 2 then
		error(
			string.format(
				"goalSnug: the goal card ends at x %.1f, the coin pill at x %.1f (%s)",
				cardRight,
				pillRight,
				when
			)
		)
	end
	local off = tap.AbsolutePosition - card.AbsolutePosition
	local more = tap.AbsoluteSize - card.AbsoluteSize
	if math.max(math.abs(off.X), math.abs(off.Y), math.abs(more.X), math.abs(more.Y)) > 2 then
		error(
			string.format(
				"goalSnug: the tap is %.1f, %.1f off the card and %.1f x %.1f bigger (%s)",
				off.X,
				off.Y,
				more.X,
				more.Y,
				when
			)
		)
	end
end

return {
	scenes = {
		{
			"GoalSnugOff",
			function()
				show(false)
			end,
		},
		{
			"GoalSnug",
			function()
				show(true)
				check("first goal")
				goal("Upgrade the Brush and then wash a very muddy cat")
				stretch()
				check("a goal of two lines")
				goal()
				stretch()
				check("back to one line")
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
