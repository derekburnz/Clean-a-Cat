--!nocheck
-- TopRightClear (issue 2533, switches topRightClear, windowCentre and tapOutClose): Derek on dev, 2026-12-09, at
-- 1920 x 1080: the Quests, Daily and gear icons in the top bar row sat on the coin pill's top edge, the "+10%" friend
-- chip floated loose beside it, and the Quests window sat low. Here the coin pill is under the row, the chip is
-- tucked under the pill's left end, and Quests sits in the middle of the room under the top bar.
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
		}
	do
		h.flag(name, true)
	end
	h.UI.setCoins(3783)
	h.UI.setInvite(true)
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
		h.UI.setInvite(false)
	end,
}
