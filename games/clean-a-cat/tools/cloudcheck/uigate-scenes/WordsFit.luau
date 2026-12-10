--!nocheck
-- WordsFit (issue 2736): the windows whose words were cut on phones. SuppliesWideOdds: the Catnip Bubble Bomb's
-- chances at a high tier, three shares of four figures ("55.6%", "28.9%", "15.5%") with the shop's Buy: the chances
-- keep clear of the price (beside it when they fit, else on a line of their own).
local h = ...

return {
	scenes = {
		{
			"SuppliesWideOdds",
			function()
				h.flag("spaSupplies", true)
				h.flag("supplyRow", true)
				h.flag("supplyShop", true)
				h.UI.setSupplies(
					{ BubbleShampoo = 0, SpeedySoap = 0, SilkRibbon = 0, CatnipBomb = 0 },
					nil,
					{
						{ rarity = "Rare", percent = 55.6 },
						{ rarity = "Epic", percent = 28.9 },
						{ rarity = "Legendary", percent = 15.5 },
					},
					65000
				)
				h.UI.open("Supplies")
			end,
		},
	},
}
