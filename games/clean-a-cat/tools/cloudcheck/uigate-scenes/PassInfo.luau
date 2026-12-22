--!nocheck
-- PassInfo (issue 3388, switch passInfo): the Shop's "i" on packs and Every Pass, and the richer info card with a row
-- of pictures of what you get. Scenes: the Packs tab (every pack card has its "i"), a looks pack's card, an accessory
-- pack's card (three pieces), Every Pass's card, and a pass's card (Golden Sponge).
local h = ...

local shown = false

local function packs()
	shown = true
	h.storeTabsState(false)
	h.flag("shopLook", true)
	h.flag("shopRevamp", true)
	h.flag("shopInfo", true)
	h.flag("passInfo", true)
	h.flag("looksPacks", true)
	h.flag("accessoryPacks", true)
	h.flag("petAccessories", true)
	h.UI.setStore({}, nil, true, 299, 25, nil, {
		{ key = "StylishPack", price = 199, owned = false },
		{ key = "RoyalPack", price = 199, owned = false },
		{ key = "AdventurePack", price = 199, owned = false },
		{ key = "DreamyPack", price = 199, owned = false },
	})
	h.UI.open("Shop")
	h.UI.showShopTab("Packs")
end

local function every()
	shown = true
	h.storeTabsState(false)
	h.flag("shopLook", true)
	h.flag("shopRevamp", true)
	h.flag("shopInfo", true)
	h.flag("passInfo", true)
	h.flag("allPasses", true)
	h.UI.setStore(
		{},
		nil,
		true,
		299,
		25,
		{ price = 399, each = 945, save = "Save 546 (58%)", owned = false }
	)
	h.UI.open("Shop")
	h.UI.showShopTab("Passes")
end

return {
	scenes = {
		{
			"PassInfoPacksTab",
			function()
				packs()
			end,
		},
		{
			"PassInfoStylish",
			function()
				packs()
				h.UI.showShopInfo("StylishPack")
			end,
		},
		{
			"PassInfoDreamy",
			function()
				packs()
				h.UI.showShopInfo("DreamyPack")
			end,
		},
		{
			"PassInfoEveryPass",
			function()
				every()
				h.UI.showShopInfo("AllPasses")
			end,
		},
		{
			"PassInfoSponge",
			function()
				every()
				h.UI.showShopInfo("GoldenSponge")
			end,
		},
	},
	close = function()
		if shown then
			shown = false
			h.UI.showShopInfo("")
			h.flag("passInfo", false)
			h.flag("allPasses", false)
			h.storeTabsState(false)
		end
	end,
}
