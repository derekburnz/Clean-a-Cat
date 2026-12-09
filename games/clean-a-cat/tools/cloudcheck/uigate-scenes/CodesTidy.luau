--!nocheck
-- CodesTidy (issue 2569, switch codesTidy): the Shop's Codes tab drawn tidy, with no code used yet, with several
-- used, after a wrong code, and in the old tab look (shopLook off).
local h = ...

local USED = {
	{ code = "LAUNCH", icon = "Coins" },
	{ code = "CRATES", icon = "Crate" },
	{ code = "BUBBLES", icon = "SupplySoap" },
	{ code = "CATMAS", icon = "Gift" },
	{ code = "SPARKLE", icon = "Sparkle" },
}

local function tidy(look: boolean)
	h.storeTabsState(false)
	h.flag("codes", true)
	h.flag("shopLook", look)
	h.flag("codesTidy", true)
end

return {
	scenes = {
		{
			"CodesTidyEmpty",
			function()
				tidy(true)
				h.UI.setCodes(nil, nil, {})
				h.UI.open("Shop")
				h.UI.showShopTab("Codes")
			end,
		},
		{
			"CodesTidyUsed",
			function()
				tidy(true)
				h.UI.open("Shop")
				h.UI.showShopTab("Codes")
				h.UI.setCodes(true, "Coins", USED)
			end,
		},
		{
			"CodesTidyWrong",
			function()
				tidy(true)
				h.UI.open("Shop")
				h.UI.showShopTab("Codes")
				h.UI.setCodes(false, nil, { USED[1], USED[2] })
			end,
		},
		{
			"CodesTidyOldTabs",
			function()
				tidy(false)
				h.UI.open("Shop")
				h.UI.showShopTab("Codes")
				h.UI.setCodes(nil, nil, USED)
			end,
		},
	},
}
