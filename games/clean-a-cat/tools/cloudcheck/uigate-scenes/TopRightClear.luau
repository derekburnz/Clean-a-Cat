--!nocheck
-- TopRightClear (issue 2533, switches topRightClear, windowCentre and tapOutClose): Derek on dev, 2026-12-09, at
-- 1920 x 1080: the Quests, Daily and gear icons in the top bar row sat on the coin pill's top edge, the "+10%" friend
-- chip floated loose beside it, and the Quests window sat low. Here the coin pill is under the row, the chip is
-- tucked under the pill's left end, Quests sits in the middle of the room under the top bar, and the goal card has no
-- day dots (noDayDots).
local h = ...

local function top()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"inviteChip",
			"friendBonus",
			"windowFit",
			"coinBand",
			"topRightClear",
			"windowCentre",
			"tapOutClose",
			"questTracker",
			"guideQuest",
			"guideGo",
			"goalPics",
			"checkinCard",
			"gettingStarted",
			"noDayDots",
			"goalCardPanel",
		}
	do
		h.flag(name, true)
	end
	h.UI.setCoins(3783)
	h.UI.setInvite(true)
	-- (noDayDots) the Getting Started card with no day dots under it
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
end

return {
	scenes = {
		{
			"TopRightClear",
			function()
				top()
			end,
		},
		{
			"TopRightClearQuests",
			function()
				top()
				h.flag("quests", true)
				h.UI.open("Quests")
			end,
		},
	},
	close = function()
		for _, name in
			{ "topRightClear", "windowCentre", "tapOutClose", "noDayDots", "goalCardPanel" }
		do
			h.flag(name, false)
		end
		h.UI.setInvite(false)
		h.UI.setGuide(nil)
	end,
}
