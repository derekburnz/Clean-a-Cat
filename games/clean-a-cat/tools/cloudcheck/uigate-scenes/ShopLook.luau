--!nocheck
-- ShopLook (issues 2335 and 2314, switches shopLook, codesWalkUp and shopOnly): the Shop the Catch a Cat Cafe way, every
-- tab on the left with no scrolling, on each tab; the Shop as the Codes stand opens it (Featured, the Codes tab
-- glowing); and Supplies as a tab of Build once the Shop is paid items only.
local h = ...

-- the store as storeTabsState sets it, the Codes tab on, the CatPass priced, with the Cat Cafe look
local function look(pack: boolean)
	h.storeTabsState(pack)
	h.flag("codes", true)
	h.flag("shopLook", true)
	local CrateViewRules = h.UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
	local crates = CrateViewRules.shopRows("normal", true, function(key: string): unknown
		return if key == "CrateOne" then 49 else 199
	end)
	h.UI.setStore(
		crates,
		if pack then { price = 199, name = "Spa Starter Pack" } else nil,
		true,
		299
	)
end

return {
	scenes = {
		{
			"ShopLookFeatured",
			function()
				look(true)
				h.UI.open("Shop")
			end,
		},
		{
			"ShopLookFeaturedNoPack",
			function()
				look(false)
				h.UI.open("Shop")
			end,
		},
		{
			"ShopLookPasses",
			function()
				look(false)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
			end,
		},
		{
			"ShopLookCrates",
			function()
				look(false)
				h.UI.open("Shop")
				h.UI.showShopTab("Crates")
			end,
		},
		{
			"ShopLookCodes",
			function()
				look(false)
				h.UI.setCodes(true, "Coins", {
					{ code = "LAUNCH", icon = "Coins" },
					{ code = "CRATES", icon = "Crate" },
				})
				h.UI.open("Shop")
				h.UI.showShopTab("Codes")
			end,
		},
		-- (codesWalkUp) as the Codes stand opens it: Featured, the Codes tab glowing
		{
			"ShopLookFromStand",
			function()
				look(true)
				h.flag("codesWalkUp", true)
				h.UI.open("Shop")
				h.UI.nudgeShopTab("Codes")
			end,
		},
		-- (shopOnly, issue 2314) Supplies as a tab of Build, not of the Shop
		{
			"ShopOnlySuppliesInBuild",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("shopOnly", true)
				h.UI.open("Supplies")
			end,
		},
	},
	close = function()
		h.flag("shopLook", false)
		h.flag("codesWalkUp", false)
		h.flag("shopOnly", false)
	end,
}
