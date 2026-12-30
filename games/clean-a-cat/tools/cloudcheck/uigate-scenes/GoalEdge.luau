--!nocheck
-- GoalEdge (issue 3531, switch goalEdge): the Next goal card under the coins, with its right edge lined up with the
-- coin pill's. Derek saw the card pulled in from the right on a big screen: the pill sits a fixed number of real px
-- from the edge while the card's gap grew with the screen scale (and shrank on a phone). The "on" scene fails when
-- the card's outer ink rim ends more than 2 px from the pill's at this size; the "off" scene draws the old place.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function find(name, parentName)
	for _, o in gui():GetDescendants() do
		if
			o.Name == name
			and o:IsA("GuiObject")
			and (parentName == nil or o.Parent.Name == parentName)
		then
			return o
		end
	end
	return nil
end

local function rimOf(frame)
	local rim = frame:FindFirstChildOfClass("UIStroke")
	if not rim or not rim.Enabled then
		return 0
	end
	-- a rim is drawn at its UIScale's size, outside the frame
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
			"guideClaim",
			"goSmall",
			"goalPics",
			"gettingStarted",
			"goalTapAll",
			"hudDeclutter",
			"noDayDots",
			"goalPath",
			"goalCardFill",
		}
	do
		h.flag(name, true)
	end
	h.flag("goalEdge", on)
	h.hud(true)
	h.UI.setCoins(20066)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	local at = math.min(29, #GuideRules.PATH)
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + at, 0, false, nil))
	h.UIShim.advance(0.1)
end

return {
	scenes = {
		{
			"GoalEdgeOff",
			function()
				show(false)
			end,
		},
		{
			"GoalEdge",
			function()
				show(true)
				local pin = game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_goalEdge")
				local coins = find("Coins", "Root")
				local card = find("Card", "QuestTracker")
				if not coins or not coins.Visible then
					error("goalEdge: no coin pill")
				end
				if not card or not card.Parent.Visible then
					error("goalEdge: no goal card")
				end
				local pillRight = coinsRight(coins)
				local cardRight = card.AbsolutePosition.X + card.AbsoluteSize.X + rimOf(card)
				if math.abs(pillRight - cardRight) > 2 then
					error(
						string.format(
							"goalEdge: the goal card ends at x %.1f, the coin pill at x %.1f (pin %s)",
							cardRight,
							pillRight,
							tostring(pin)
						)
					)
				end
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
