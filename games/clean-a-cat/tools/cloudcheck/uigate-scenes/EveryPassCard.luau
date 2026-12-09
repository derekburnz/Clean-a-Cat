--!nocheck
-- EveryPassCard (issue 2475, switch allPasses): the Every Pass card in the Shop, its Save line and the struck one by
-- one total on its button, in the Cat Cafe look and the plain tabs, on Featured (after the pack) and Passes, not owned
-- and owned ("Yours").
local h = ...

local SAVING = { price = 599, each = 945, save = "Save 346 (36%)", owned = false }
local OWNED = { price = 599, owned = true }

local function store(pack: boolean, look: boolean, card)
	h.storeTabsState(pack)
	h.flag("shopLook", look)
	h.flag("featuredBuys", true)
	h.flag("allPasses", true)
	h.UI.setStore(
		{},
		if pack then { price = 199, name = "Spa Starter Pack" } else nil,
		true,
		299,
		25,
		card
	)
end

return {
	scenes = {
		{
			"EveryPassLook",
			function()
				store(true, true, SAVING)
				h.UI.open("Shop")
			end,
		},
		{
			"EveryPassLookNoPack",
			function()
				store(false, true, SAVING)
				h.UI.open("Shop")
			end,
		},
		{
			"EveryPassLookPasses",
			function()
				store(false, true, SAVING)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
			end,
		},
		{
			"EveryPassPlain",
			function()
				store(true, false, SAVING)
				h.UI.open("Shop")
			end,
		},
		{
			"EveryPassPlainPasses",
			function()
				store(false, false, SAVING)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
			end,
		},
		{
			"EveryPassOwnedPasses",
			function()
				store(false, true, OWNED)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
			end,
		},
	},
	close = function()
		h.flag("shopLook", false)
		h.flag("featuredBuys", false)
		h.flag("allPasses", false)
	end,
}
