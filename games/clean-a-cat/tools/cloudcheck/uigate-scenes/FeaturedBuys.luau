--!nocheck
-- FeaturedBuys (issue 2473, switch featuredBuys): the Shop's Featured tab with only the passes players buy (pack, coin
-- step, Second Builder, Extra Worker; no CatPass or Thank You card) in the Cat Cafe look and the plain tabs, and the
-- Thank You card at the end of the Passes tab.
local h = ...

local function store(pack: boolean, look: boolean)
	h.storeTabsState(pack)
	h.flag("shopLook", look)
	h.flag("thankYouItem", true)
	h.flag("featuredBuys", true)
	h.UI.setStore(
		{},
		if pack then { price = 199, name = "Spa Starter Pack" } else nil,
		true,
		299,
		25
	)
end

return {
	scenes = {
		{
			"FeaturedBuysLook",
			function()
				store(true, true)
				h.UI.open("Shop")
			end,
		},
		{
			"FeaturedBuysLookNoPack",
			function()
				store(false, true)
				h.UI.open("Shop")
			end,
		},
		{
			"FeaturedBuysPlain",
			function()
				store(true, false)
				h.UI.open("Shop")
			end,
		},
		{
			"FeaturedBuysLookPasses",
			function()
				store(false, true)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
			end,
		},
	},
	close = function()
		h.flag("shopLook", false)
		h.flag("thankYouItem", false)
		h.flag("featuredBuys", false)
	end,
}
