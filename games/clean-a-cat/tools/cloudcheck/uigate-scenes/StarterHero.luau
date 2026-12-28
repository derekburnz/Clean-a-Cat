--!nocheck
-- StarterHero (issue 3803, switch starterHero): the Shop's Featured big card for the Starter Pack with its items as
-- pictures and the "Save N Robux" chip, in the pack's live form (Second Builder, 3x Coins, Midas) at 99 Robux, and
-- with a part's price still unknown (tiles only, no chip).
local h = ...

local function look(priced: boolean)
	h.storeTabsState(true)
	h.flag("shopLook", true)
	h.flag("starterHero", true)
	h.flag("starterPet", true)
	h.flag("starterBuilder", true)
	h.flag("starterTriple", true)
	local rs = game:GetService("ReplicatedStorage")
	rs:SetAttribute("PassPrice_SecondPetSlot", 99)
	rs:SetAttribute("PassPrice_SecondBuilder", 99)
	rs:SetAttribute("PassPrice_Lou", 99) -- (builderGone) in its place
	rs:SetAttribute("PassPrice_TripleCoins", if priced then 20 else nil)
	local CrateViewRules = h.UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
	local crates = CrateViewRules.shopRows("normal", true, function(key: string): unknown
		return if key == "CrateOne" then 49 else 199
	end)
	h.UI.setStore(crates, { price = 99, name = "Spa Starter Pack" }, true, 299)
end

return {
	scenes = {
		{
			"StarterHeroFeatured",
			function()
				look(true)
				h.UI.open("Shop")
			end,
		},
		{
			"StarterHeroNoPrice",
			function()
				look(false)
				h.UI.open("Shop")
			end,
		},
	},
	-- runs after every gate scene (Scenes.add chains each file's close): the switch and the made-up pass prices go
	-- back, so later scenes draw the Shop as before
	close = function()
		h.flag("starterHero", false)
		local rs = game:GetService("ReplicatedStorage")
		rs:SetAttribute("PassPrice_SecondPetSlot", nil)
		rs:SetAttribute("PassPrice_SecondBuilder", nil)
		rs:SetAttribute("PassPrice_Lou", nil) -- (builderGone) in its place
		rs:SetAttribute("PassPrice_TripleCoins", nil)
	end,
}
