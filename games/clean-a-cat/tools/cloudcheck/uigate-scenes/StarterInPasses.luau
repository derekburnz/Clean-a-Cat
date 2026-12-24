--!nocheck
-- StarterInPasses (issue 4138, switch starterInPasses): the Shop's Passes tab with the Starter Pack's card in the top
-- row beside Every Pass, and alone in that row when there is no Every Pass card, in the Cat Cafe look and the plain
-- tabs.
local h = ...

local SAVING = { price = 399, each = 945, save = "Save 546 (58%)", owned = false }
local PACK = { price = 99, name = "Spa Starter Pack" }

local function scene(name: string, look: boolean, card)
	return {
		name,
		function()
			h.storeTabsState(false)
			h.flag("shopLook", look)
			h.flag("featuredBuys", true)
			h.flag("allPasses", true)
			h.flag("passGrid", true)
			h.flag("shopTrim", true)
			h.flag("starterInPasses", true)
			h.UI.setStore({}, PACK, true, 299, 25, card)
			h.UI.open("Shop")
			h.UI.showShopTab("Passes")
		end,
	}
end

return {
	scenes = {
		scene("StarterInPassesLook", true, SAVING),
		scene("StarterInPassesLookAlone", true, nil),
		scene("StarterInPassesPlain", false, SAVING),
	},
}
