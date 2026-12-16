--!nocheck
-- GiftReveal (giftReveal, issue 3303): the town gift pop-up's new ending held still: the prize part way up out of the
-- strip, the settled reveal of a Common, a Rare and the Legendary pet (one, three and five stars), and the (%) odds
-- list still opening over it. close takes it away and turns the switches off.
local h = ...

local function pose(id, left, moment)
	h.flag("christmasEvent", true)
	h.flag("townGifts", true)
	h.flag("giftReveal", true)
	local TownGiftRules = h.UIShim.require("ReplicatedStorage.Shared.TownGiftRules")
	local TownGiftRoll =
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
	TownGiftRoll.pose(TownGiftRules.byId(id), left, moment)
end

return {
	scenes = {
		{
			"GiftRevealLift",
			function()
				pose("royalCrate", 9, "lift")
			end,
		},
		{
			"GiftRevealCommon",
			function()
				pose("coinsSmall", 11, "reveal")
			end,
		},
		{
			"GiftRevealRare",
			function()
				pose("crate", 6, "reveal")
			end,
		},
		{
			"GiftRevealLegendary",
			function()
				pose("blaze", 0, "reveal")
			end,
		},
		{
			"GiftRevealOdds",
			function()
				pose("shampoo", 4, "odds")
			end,
		},
	},
	close = function()
		local TownGiftRoll =
			h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
		TownGiftRoll.clear()
		h.flag("giftReveal", false)
		h.flag("townGifts", false)
		h.flag("christmasEvent", false)
	end,
}
