--!nocheck
-- LooksAccessories (issue 3045, deep QA of PRs 3011 to 3043): the screens those PRs added with no scene of their own.
--   * The Looks window with its third tab, Accessories (switch petAccessories, issue 2995): face and back pieces, one
--     worn, one owned, the rest locked with where they come from.
--   * The Looks window's Spa decor tab with the pattern looks (switch patternLooks, issue 2997): one worn, one owned
--     and two locked ones showing the coin and their coin price.
--   * The Shop's Packs tab with all four packs (switches looksPacks and accessoryPacks): two for sale, one owned.
local h = ...

local function looks(kind)
	h.hud(true)
	h.flag("cosmeticsMenu", true)
	h.flag("passWear", true)
	h.flag("collectionBonus", true)
	h.flag("looksClear", true)
	h.flag("windowFit", true)
	h.flag("petAccessories", true)
	h.flag("patternLooks", true)
	h.UI.setCoins(4987)
	local CosmeticsViewRules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = {
		owned = {
			outfit = { "BowTie", "SantaHat", "Bandana" },
			theme = { "Mint", "SnowyRoof", "CandyStripes", "PawPrints" },
			face = { "SnowGoggles", "RoundSpecs" },
			back = { "CozyCape" },
		},
		wear = { outfit = "SantaHat", theme = "PawPrints", face = "RoundSpecs", back = "CozyCape" },
	}
	local tiles = {}
	for _, tab in CosmeticsViewRules.tabsNow(true) do
		tiles[tab.kind] = CosmeticsViewRules.tabTiles(tab, wear, true, nil, true)
	end
	h.UI.setCosmetics({ top = CosmeticsViewRules.top(true, 7, wear), tiles = tiles })
	h.UI.open("Cosmetics")
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow").showTab(kind)
end

local packsShown = false

local function packs(look: boolean)
	packsShown = true
	h.storeTabsState(false)
	h.flag("shopLook", look)
	h.flag("looksPacks", true)
	h.flag("accessoryPacks", true)
	h.flag("petAccessories", true)
	h.UI.setStore({}, nil, true, 299, 25, nil, {
		{ key = "StylishPack", price = 199, owned = true },
		{ key = "RoyalPack", price = 199, owned = false },
		{ key = "AdventurePack", price = 199, owned = false },
		{ key = "DreamyPack", price = 199, owned = false },
	})
	h.UI.open("Shop")
	h.UI.showShopTab("Packs")
end

return {
	scenes = {
		{
			"LooksAccessoriesTab",
			function()
				looks("accessory")
			end,
		},
		{
			"LooksAccessoriesOutfits",
			function()
				looks("outfit")
			end,
		},
		{
			"LooksPatternSpa",
			function()
				looks("theme")
			end,
		},
		{
			"ShopPacksFour",
			function()
				packs(true)
			end,
		},
		{
			"ShopPacksFourPlain",
			function()
				packs(false)
			end,
		},
	},
	-- the packs go again, so no later Shop scene shows a Packs tab it did not ask for (the store as
	-- h.storeTabsState(false) leaves it)
	close = function()
		if packsShown then
			packsShown = false
			h.storeTabsState(false)
		end
	end,
}
