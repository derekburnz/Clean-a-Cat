--!nocheck
-- CodeRewards (issue 4617, switch codeRewards): the Codes tab saying exactly what each code gave: the answer line after
-- Redeem and the used tiles, with coins, crates of three kinds, a supply and the longest words there are.
local h = ...

local USED = {
	{ code = "FIRSTCODE", icon = "Coins", amount = "500", name = "Coins" },
	{ code = "SECONDCODE", icon = "CrateBubble", amount = "x3", name = "Bubble Crate" },
	{ code = "THIRDCODE", icon = "CrateRoyal", amount = "x1", name = "Royal Crate" },
	{ code = "FOURTHCODE", icon = "SupplySoap", amount = "x5", name = "Speedy Soap" },
	{ code = "GONECODE", icon = "Gift" }, -- no longer in the list: its code alone
}
local LONG = {
	{
		code = "ABCDEFGHIJKLMNOPQRST",
		icon = "CrateGarden",
		amount = "x10",
		name = "Gold Garden Crate",
	},
	{
		code = "ABCDEFGHIJ1234567890",
		icon = "SupplyBomb",
		amount = "x99",
		name = "Catnip Bubble Bomb",
	},
	{ code = "MANYCOINS", icon = "Coins", amount = "100,000", name = "Coins" },
}

local function scene(name: string, icon: string, used: { any }, got: string)
	return {
		name,
		function()
			h.storeTabsState(false)
			h.flag("codes", true)
			h.flag("shopLook", true)
			h.flag("codesTidy", true)
			h.flag("codeWhy", true)
			h.flag("codeRewards", true)
			h.UI.open("Shop")
			h.UI.showShopTab("Codes")
			h.UI.setCodes(true, icon, used, nil, got)
			local said = false
			for _, label in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
				if label:IsA("TextLabel") and label.Text == `You got {got}!` then
					said = true
				end
			end
			assert(said, "the Codes tab does not say what the code gave")
		end,
	}
end

return {
	scenes = {
		scene("CodeRewardsCrates", "CrateBubble", USED, "3 Bubble Crates"),
		scene("CodeRewardsOne", "Coins", { USED[1] }, "500 coins"),
		scene("CodeRewardsLong", "SupplyBomb", LONG, "98 Catnip Bubble Bomb and 1,200 coins"),
	},
	close = function()
		h.UI.setCodes(nil, nil, {})
	end,
}
