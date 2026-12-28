--!nocheck
-- StarterBuyNow (issue 4139, switch starterBuyNow): the Shop's Starter Pack card with its "i" (the price buys, the
-- "i" opens the pack's window), on Featured's big card with its items (starterHero) and without, and on the Passes
-- tab's top row (starterInPasses).
local h = ...

local SAVING = { price = 399, each = 945, save = "Save 546 (58%)", owned = false }
local PACK = { price = 99, name = "Spa Starter Pack" }

local function look(hero: boolean)
	h.storeTabsState(true)
	h.flag("shopLook", true)
	h.flag("featuredBuys", true)
	h.flag("allPasses", true)
	h.flag("passGrid", true)
	h.flag("shopTrim", true)
	h.flag("starterHero", hero)
	h.flag("starterPet", true)
	h.flag("starterBuilder", true)
	h.flag("starterTriple", true)
	h.flag("starterInPasses", true)
	h.flag("starterBuyNow", true)
	local rs = game:GetService("ReplicatedStorage")
	rs:SetAttribute("PassPrice_SecondPetSlot", 99)
	rs:SetAttribute("PassPrice_SecondBuilder", 99)
	rs:SetAttribute("PassPrice_Lou", 99) -- (builderGone) in its place
	rs:SetAttribute("PassPrice_TripleCoins", 20)
	h.UI.setStore({}, PACK, true, 299, 25, SAVING)
end

return {
	scenes = {
		{
			"StarterBuyNowFeatured",
			function()
				look(true)
				h.UI.open("Shop")
			end,
		},
		{
			"StarterBuyNowFeaturedPlainCard",
			function()
				look(false)
				h.UI.open("Shop")
			end,
		},
		{
			"StarterBuyNowPasses",
			function()
				look(true)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
			end,
		},
	},
	-- the made-up pass prices go back, so later scenes draw the Shop as before (switches go back by themselves)
	close = function()
		local rs = game:GetService("ReplicatedStorage")
		rs:SetAttribute("PassPrice_SecondPetSlot", nil)
		rs:SetAttribute("PassPrice_SecondBuilder", nil)
		rs:SetAttribute("PassPrice_Lou", nil) -- (builderGone) in its place
		rs:SetAttribute("PassPrice_TripleCoins", nil)
	end,
}
