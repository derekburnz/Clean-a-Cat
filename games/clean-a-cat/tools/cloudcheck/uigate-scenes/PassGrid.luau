--!nocheck
-- PassGrid (issue 3387, switch passGrid): the Shop's Passes tab in even full rows, Every Pass across the top, with
-- the Every Pass not owned and owned, in the Cat Cafe look and the plain tabs.
local h = ...

local SAVING = { price = 399, each = 945, save = "Save 546 (58%)", owned = false }
local OWNED = { price = 399, owned = true }

local function store(look: boolean, card)
	h.storeTabsState(false)
	h.flag("shopLook", look)
	h.flag("featuredBuys", true)
	h.flag("allPasses", true)
	h.flag("passGrid", true)
	h.UI.setStore({}, nil, true, 299, 25, card)
end

local function scene(name: string, look: boolean, card)
	return {
		name,
		function()
			store(look, card)
			h.UI.open("Shop")
			h.UI.showShopTab("Passes")
		end,
	}
end

return {
	scenes = {
		scene("PassGridLook", true, SAVING),
		scene("PassGridLookOwned", true, OWNED),
		scene("PassGridPlain", false, SAVING),
		scene("PassGridPlainOwned", false, OWNED),
	},
	close = function()
		h.flag("shopLook", false)
		h.flag("featuredBuys", false)
		h.flag("allPasses", false)
		h.flag("passGrid", false)
	end,
}
