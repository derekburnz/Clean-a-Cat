--!nocheck
-- SupplyOddsNames (issue 4320): the Catnip Bubble Bomb's chances in Supplies each carry a rarity pill that is as wide
-- as its name, so odds read by name and not by colour alone. The scene fails (a script error, which the gate counts)
-- when a pill is narrower than its word, when a chance has no pill, or when the line runs under the buy button.
-- Before the fix the smallest phone (a06dev) drew the pills 1 px wide. SupplyOddsNamesLong has the widest numbers.
local h = ...

local before = {} -- each switch as it was before these scenes, put back in close

local function root()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui").HUD.Root
end

local function open(percents)
	h.hud(true)
	for _, key in
		{
			"chipFit",
			"spaSupplies",
			"supplyCountByUse",
			"supplyRow",
			"supplyShop",
			"textSizeFit",
			"windowFit",
		}
	do
		if before[key] == nil then
			before[key] = game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. key)
				== true
		end
		h.flag(key, true)
	end
	local odds = {}
	for index, rarity in { "Rare", "Epic", "Legendary" } do
		table.insert(odds, { rarity = rarity, percent = percents[index] })
	end
	h.UI.setCoins(419)
	h.UI.setSupplies({ BubbleShampoo = 99, CatnipBomb = 99 }, {}, odds, 419)
	h.UI.closeAll()
	h.UI.open("Supplies")
	h.UIShim.advance(0.8)
	local layer = root():FindFirstChild("Supplies")
	if not (layer and layer.Visible) then
		error("SupplyOddsNames: Supplies did not open")
	end
	local row = layer:FindFirstChild("CatnipBomb", true)
	local line, buy = row:FindFirstChild("Odds"), row:FindFirstChild("Buy")
	local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
	local scale = Kit.screenScale()
	local pills, last = 0, 0
	for _, piece in line:GetChildren() do
		if not piece:IsA("GuiObject") then
			continue
		end
		last = math.max(last, piece.AbsolutePosition.X + piece.AbsoluteSize.X)
		if piece.Name == "Rarity" then
			pills += 1
			local word = piece:FindFirstChild("Text")
			local need = game:GetService("TextService")
				:GetTextSize(word.Text, word.TextSize, Kit.FONT, Vector2.new(1000, 100)).X * scale
			if piece.AbsoluteSize.X < need then
				error(
					string.format(
						"SupplyOddsNames: %s pill is %.1f px, its name %.1f",
						word.Text,
						piece.AbsoluteSize.X,
						need
					)
				)
			end
		end
	end
	if pills ~= 3 then
		error(`SupplyOddsNames: {pills} pills for 3 chances`)
	end
	local beside = line.AbsolutePosition.Y < buy.AbsolutePosition.Y + buy.AbsoluteSize.Y
	if beside and last > buy.AbsolutePosition.X then
		error("SupplyOddsNames: the chances run under the buy button")
	end
end

return {
	scenes = {
		{
			"SupplyOddsNames",
			function()
				open({ 58, 28.8, 13.2 })
			end,
		},
		{
			"SupplyOddsNamesLong",
			function()
				open({ 53.8, 30.9, 15.3 })
			end,
		},
	},
	close = function()
		-- a scene after this one drew without textSizeFit, which a small phone at the largest text needs
		for key, was in before do
			h.flag(key, was)
		end
		table.clear(before)
	end,
}
