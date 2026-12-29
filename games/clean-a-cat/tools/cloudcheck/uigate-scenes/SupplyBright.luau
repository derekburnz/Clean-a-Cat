--!nocheck
-- supplyBright (issue 5203; Derek 2026-12-29: "make most of the menus have the proper colring contrast"): the Spa
-- supplies rows in strong colours. Fails when a row has no strong face or a word straight on it is not white with an
-- outline. SupplyBrightOff fails when a kept row does not go back to its white look.
local h = ...

local Supply = h.UIShim.require("ReplicatedStorage.Shared.SupplyRules")

local function open(coins: number)
	h.hud(true)
	for _, key in
		{
			"supplyCountByUse",
			"spaSupplies",
			"supplyRow",
			"supplyShop",
			"supplyUsing",
			"warmTheme",
			"windowFit",
			"hudTidy",
		}
	do
		h.flag(key, true)
	end
	h.UI.setCoins(coins)
	h.UI.setSupplies(
		{ BubbleShampoo = 7, SpeedySoap = 12, SilkRibbon = 0, CatnipBomb = 3 },
		{ "BubbleShampoo" },
		{
			{ rarity = "Rare", percent = 53.8 },
			{ rarity = "Epic", percent = 31 },
			{ rarity = "Legendary", percent = 15.2 },
		},
		coins
	)
	h.UI.closeAll()
	h.UI.open("Supplies")
	h.UIShim.advance(0.8)
end

local function check(bright: boolean)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui.HUD.Root.Supplies
	local seen = 0
	for _, item in Supply.ITEMS do
		local row = layer:FindFirstChild(item, true)
		if row == nil or not row.Visible then
			continue
		end
		seen += 1
		if (row:FindFirstChild("BrightFace") ~= nil) ~= bright then
			error(`supplyBright: {item} is {if bright then "pale" else "still strong"}`)
		end
		for _, piece in row:GetDescendants() do
			-- the ink in the letters' holes (UI/TextInkPlugs) stays ink, also when the rows are painted again
			if piece.Name == "TextInkPlug" and piece.TextColor3.R > 0.9 then
				error(`supplyBright: "{piece.Text}" on {item} has white letter holes`)
			end
		end
		for _, name in { "Name", "Does" } do
			local label = row:FindFirstChild(name)
			local white = math.min(label.TextColor3.R, label.TextColor3.G, label.TextColor3.B) > 0.9
			local outlined = label:FindFirstChildOfClass("UIStroke") ~= nil
			if white ~= bright or outlined ~= bright then
				error(
					`supplyBright: "{label.Text}" is not drawn for {if bright
						then "a strong"
						else "a white"} row`
				)
			end
		end
	end
	if seen < 3 then
		error(`supplyBright: {seen} rows`)
	end
end

return {
	scenes = {
		{
			"SupplyBright",
			function()
				h.flag("supplyBright", true)
				open(254613)
				check(true)
			end,
		},
		{
			"SupplyBrightShort",
			function()
				h.flag("supplyBright", true)
				open(0)
				open(0) -- the rows are kept: painted a second time
				check(true)
			end,
		},
		{
			"SupplyBrightOff",
			function()
				local storage = game:GetService("ReplicatedStorage")
				h.flag("supplyBright", true)
				open(254613)
				storage:SetAttribute("LiveFlag_supplyBright", false)
				h.UIShim.advance(0.1)
				check(false)
				storage:SetAttribute(
					"LiveFlag_supplyBright",
					storage:GetAttribute("UIGatePin_supplyBright") == true
				)
			end,
		},
	},
}
