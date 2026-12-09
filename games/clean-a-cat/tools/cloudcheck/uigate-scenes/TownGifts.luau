--!nocheck
-- TownGifts (townGifts, issues 2562 and 2563): the town gift's roll pop-up held still at each moment: mid roll, the
-- reveal of a Common and of the Legendary pet, and the (%) odds list open over the reveal. close takes it away and
-- turns the switch off.
local h = ...

local function pose(id, left, moment)
	h.flag("christmasEvent", true)
	h.flag("townGifts", true)
	local TownGiftRules = h.UIShim.require("ReplicatedStorage.Shared.TownGiftRules")
	local TownGiftRoll =
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
	TownGiftRoll.pose(TownGiftRules.byId(id), left, moment)
end

return {
	scenes = {
		{
			"TownGiftRolling",
			function()
				pose("royalCrate", 9, "roll")
			end,
		},
		{
			"TownGiftCommon",
			function()
				pose("coinsSmall", 11, "reveal")
			end,
		},
		{
			"TownGiftLegendary",
			function()
				pose("blaze", 0, "reveal")
			end,
		},
		{
			"TownGiftOdds",
			function()
				pose("shampoo", 4, "odds")
			end,
		},
	},
	close = function()
		local TownGiftRoll =
			h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
		TownGiftRoll.clear()
		h.flag("townGifts", false)
		h.flag("christmasEvent", false)
	end,
}
