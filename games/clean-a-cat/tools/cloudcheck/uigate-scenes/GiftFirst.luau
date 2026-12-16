--!nocheck
-- GiftFirst (giftFirst, issue 3312): the town gift's (%) odds list with the row "First gift: a crate or better".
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
				TownGiftRoll.pose(TownGiftRules.byId("crate"), 11, "odds")
			end,
		},
	},
	close = function()
		local TownGiftRoll =
			h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
		TownGiftRoll.clear()
	end,
}
