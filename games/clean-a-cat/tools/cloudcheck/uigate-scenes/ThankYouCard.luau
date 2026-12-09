--!nocheck
-- ThankYouCard (issue 2426, switch thankYouItem): the Thank You card on the Shop's Featured tab, after the CatPass, in
-- the Cat Cafe look (shopLook) on a full Featured (pack, coin step, CatPass, Thank You) and on the plain store tabs.
local h = ...

local function store(pack: boolean, look: boolean)
	h.storeTabsState(pack)
	h.flag("shopLook", look)
	h.flag("thankYouItem", true)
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
			"ThankYouCardLook",
			function()
				store(true, true)
				h.UI.open("Shop")
			end,
		},
		{
			"ThankYouCardLookNoPack",
			function()
				store(false, true)
				h.UI.open("Shop")
			end,
		},
		{
			"ThankYouCardPlain",
			function()
				store(false, false)
				h.UI.open("Shop")
			end,
		},
	},
	close = function()
		h.flag("shopLook", false)
		h.flag("thankYouItem", false)
	end,
}
