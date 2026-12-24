--!nocheck
-- BoostPrice: issue 4212.
--   BoostPriceTag   (boostPrice) the quick menu with the coin boost button last and its price on a green price tag,
--                   clear of the word beside it at every size; on a phone the tile stands at the right (phoneMenu)
local h = ...

return {
	scenes = {
		{
			"BoostPriceTag",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("hudPolish", true)
				h.flag("coinBoostButton", true)
				h.flag("boostPrice", true)
				h.UI.setCoinBoost({
					key = "DoubleCoins",
					icon = "ShopCoins2x",
					price = 5,
					caption = "5 Robux",
					says = "2x Coins for 5 Robux",
				})
			end,
		},
	},
	close = function()
		h.UI.setCoinBoost(nil)
	end,
}
