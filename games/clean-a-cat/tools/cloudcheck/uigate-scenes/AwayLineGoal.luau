--!nocheck
-- AwayLineGoal (issue 3071, switch awayLineClear): on join the "+N while away" line under the coin pill and the goal
-- card at once, over the busiest HUD (every button, the Winter Bells event, two builds on the track). Before the
-- switch the card covered most of the line on a phone (smallphonedev); with it the card starts under the line. Look
-- at the pictures: the whole line shows above the card.
local h = ...

local function joined()
	h.allButtons(true)
	for _, name in { "awayCoins", "christmasEvent", "hudDeclutter", "buildTrack" } do
		h.flag(name, true)
	end
	workspace:SetAttribute("ChristmasOn", true)
	h.flag("awayLineClear", true)
	h.UI.setFriends(2)
	h.UI.setAwayLine("+999,999 while away")
	h.UI.setBuildTrack({
		station = { item = "ThirdTub", endsAt = os.time() + 130 },
		room = { item = "VipRoom", endsAt = os.time() + 5400 },
	}, 0)
	h.flag("guideQuest", true)
	h.flag("goalCardPanel", true)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
end

return {
	scenes = {
		{
			"AwayLineGoal",
			function()
				joined()
			end,
		},
	},
}
