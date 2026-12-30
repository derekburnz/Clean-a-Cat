--!nocheck
-- SupplyPriceInk (issue 4109, found by the Studio check after the live push): the Supplies buy buttons a player CAN
-- pay for showed "x10" and the price as dark blobs. The words were red first (the window draws before the coins
-- arrive), and when they went back to ink their red edge was taken away but its letter hole plugs (inkPlugs) stayed,
-- in the same ink as the words. The scene opens Supplies short of coins, then hands over plenty, and fails (a script
-- error, which the gate counts) when a word on a buy button still has a plug or an edge in its own colour.
local h = ...

local function root()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui").HUD.Root
end

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function same(a, b)
	return math.abs(a.R - b.R) < 0.02 and math.abs(a.G - b.G) < 0.02 and math.abs(a.B - b.B) < 0.02
end

-- The word's letters must differ from everything drawn right behind them: an edge of its own or a plug
local function readable(where, words)
	for _, child in words:GetChildren() do
		if child:IsA("UIStroke") and child.Enabled and child.Transparency < 1 then
			if same(child.Color, words.TextColor3) then
				error(where .. ": the edge has the colour of the letters")
			end
		elseif child:IsA("TextLabel") and child.Name == "TextInkPlug" and child.Visible then
			if same(child.TextColor3, words.TextColor3) then
				error(where .. ": a letter plug has the colour of the letters")
			end
		end
	end
end

local function check(layer, coins)
	local Supply = h.UIShim.require("ReplicatedStorage.Shared.SupplyRules")
	local seen = 0
	for _, item in Supply.ITEMS do
		local row = find(item, layer)
		local buy = row and find("Buy", row)
		if buy then
			for _, name in { "Amount", "Price" } do
				local words = buy:FindFirstChild(name)
				if words and words.Visible then
					readable(`SupplyPriceInk: {item} {name} with {coins} coins`, words)
					seen += 1
				end
			end
		end
	end
	if seen == 0 then
		error("SupplyPriceInk: no buy button words were checked")
	end
end

local function supplies(coins)
	h.UI.setCoins(coins)
	h.UI.setSupplies(
		{ BubbleShampoo = 1, SpeedySoap = 2, SilkRibbon = 0, CatnipBomb = 0 },
		{},
		{},
		coins
	)
	h.UIShim.advance(0.3)
end

return {
	scenes = {
		{
			"SupplyPriceInkAfford",
			function()
				h.hud(true)
				for _, key in
					{
						"shortEvery",
						"shortRed",
						"warmTheme",
						"windowFit",
						"spaSupplies",
						"supplyRow",
						"supplyShop",
						"textInk",
						"inkPlugs",
						"inkCover",
					}
				do
					h.flag(key, true)
				end
				supplies(0)
				h.UI.closeAll()
				h.UI.open("Supplies")
				h.UIShim.advance(0.8)
				local layer = root():FindFirstChild("Supplies")
				if not (layer and layer.Visible) then
					error("SupplyPriceInk: Supplies did not open")
				end
				check(layer, 0)
				-- the coins arrive: every pack is within reach, and its words go back to plain ink
				supplies(50000)
				check(layer, 50000)
				-- and once more round: spent down to nothing, then paid again
				supplies(0)
				check(layer, 0)
				supplies(50000)
				check(layer, 50000)
			end,
		},
	},
}
