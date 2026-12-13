--!nocheck
-- SaleEnds (issue 3062, switch saleEnds): the launch sale's plain end date in the Cat Cafe look Shop, the "Ends Jan 4"
-- chip on the Featured big card's picture and the "Sale ends Jan 4" line over the Passes tab. The date shows only
-- before 2027-01-04 00:00 UTC; after it these scenes draw the Shop with no struck prices.
local h = ...

-- every pass at its sale price (SaleRules), Lou owned, no Starter Pack, so a pass on the sale is the big card
local function look()
	h.storeTabsState(false)
	h.flag("codes", true)
	h.flag("shopLook", true)
	h.flag("saleEnds", true)
	local SaleRules = h.UIShim.require("ReplicatedStorage.Shared.SaleRules")
	local ShopViewRules = h.UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
	local CrateViewRules = h.UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
	h.UI.setShop(ShopViewRules.cards(function(key: string): unknown
		local regular = SaleRules.REGULAR_PASSES[key]
		return if regular then SaleRules.salePriceOf(key, regular) else nil
	end, function(key: string): boolean
		return key == "Lou"
	end, function(name: string): boolean
		return name == "passes" or name == "launchSale" or name == "saleEnds"
	end))
	local crates = CrateViewRules.shopRows("normal", true, function(key: string): unknown
		return if key == "CrateOne" then 49 else 199
	end)
	h.UI.setStore(crates, nil, true, 299)
end

return {
	scenes = {
		{
			"SaleEndsFeatured",
			function()
				look()
				h.UI.open("Shop")
			end,
		},
		{
			"SaleEndsPasses",
			function()
				look()
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
			end,
		},
	},
}
