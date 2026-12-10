--!nocheck
-- CodeWhy (issue 2772, switch codeWhy): the tidy Codes tab saying why a code paid nothing (expired, already used),
-- with the My codes heading over the used tiles.
local h = ...

local USED = {
	{ code = "CLEANCAT", icon = "Coins" },
	{ code = "BUBBLES", icon = "Gift" },
}

local function why()
	h.storeTabsState(false)
	h.flag("codes", true)
	h.flag("shopLook", true)
	h.flag("codesTidy", true)
	h.flag("codeWhy", true)
end

return {
	scenes = {
		{
			"CodeWhyExpired",
			function()
				why()
				h.UI.open("Shop")
				h.UI.showShopTab("Codes")
				h.UI.setCodes(false, nil, USED, "ended")
			end,
		},
		{
			"CodeWhyUsed",
			function()
				why()
				h.UI.open("Shop")
				h.UI.showShopTab("Codes")
				h.UI.setCodes(false, nil, USED, "used")
			end,
		},
	},
	close = function()
		h.flag("codeWhy", false)
	end,
}
