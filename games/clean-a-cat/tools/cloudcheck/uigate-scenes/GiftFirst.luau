--!nocheck
-- GiftFirst (giftFirst, issue 3312): the (%) odds list on a first gift's pop-up: "First gift: a crate or better"
-- over the crates and pets with the chances that gift was rolled with.
local h = ...

return {
	scenes = {
		{
			"TownGiftOddsFirst",
			function()
				h.flag("christmasEvent", true)
				h.flag("townGifts", true)
				h.flag("pets", true)
				h.flag("giftFirst", true)
				local TownGiftRules = h.UIShim.require("ReplicatedStorage.Shared.TownGiftRules")
				local TownGiftRoll =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
				TownGiftRoll.pose(TownGiftRules.byId("crate"), 11, "odds", true)
			end,
		},
	},
	close = function()
		local TownGiftRoll =
			h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
		TownGiftRoll.clear()
	end,
}
