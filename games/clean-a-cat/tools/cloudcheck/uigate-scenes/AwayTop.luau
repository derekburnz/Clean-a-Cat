--!nocheck
-- AwayTop (issue 3490, switch awayTop; Derek 2026-12-17: "don't put it on top of the money just put it top middle of
-- screen when rejoining"): the join's "+N while away" pill, with the helpers' picture and a long number, at the top
-- middle over the busiest HUD (every button, the Winter Bells event, the goal card, a friend in the server). The chip
-- by the coin pill shows the friends as usual. A second scene has the tutorial's tip line up: the pill sits under it.
local h = ...

local function busy()
	h.allButtons(true)
	for _, name in
		{ "awayCoins", "helperAway", "christmasEvent", "hudDeclutter", "awayLineClear", "awayTop" }
	do
		h.flag(name, true)
	end
	workspace:SetAttribute("ChristmasOn", true)
	h.UI.setFriends(2)
	h.flag("guideQuest", true)
	h.flag("goalCardPanel", true)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setAwayLine("+999,999 while away", nil, true)
end

return {
	scenes = {
		{
			"AwayTop",
			function()
				busy()
			end,
		},
		{
			"AwayTopUnderTip",
			function()
				busy()
				h.UI.setTip({ step = 2, total = 5, say = "Pick up a dirty cat" })
			end,
		},
	},
	close = function()
		h.UI.setTip(nil)
		h.UI.setAwayLine(nil)
		workspace:SetAttribute("ChristmasOn", nil)
	end,
}
