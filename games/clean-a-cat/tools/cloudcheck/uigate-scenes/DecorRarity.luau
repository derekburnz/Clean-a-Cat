--!nocheck
-- DecorRarity (issue 5337, switch decorRarity; Derek 2026-12-30: "Show the rarity of decor still inside the decor
-- menu, not just the crate"): each look in the Spa decor window says its rarity. Fails when a look the Cosmetic Crate
-- gives has no pill or another rarity, when a look with none has one, or when the pill lies on the picture, the name
-- or the action. DecorRarityWalls: the Walls tab; DecorRarityHoliday: a few looks; DecorRarityShop: ones to buy.
local h = ...

local WEAR = {
	owned = {
		outfit = {},
		theme = {
			"Mint",
			"Hearts",
			"Clouds",
			"BubbleWallpaper",
			"Wreath",
			"LitTree",
			"AdventStar",
			"GingerbreadCounter",
			"SnowyRoof",
		},
	},
	wear = { theme = "Hearts" },
}
local WANT = {
	Item_Mint = "",
	Item_Hearts = "Rare",
	Item_BubbleWallpaper = "Rare",
	Item_Wreath = "Rare",
	Item_LitTree = "Epic",
	Item_AdventStar = "Legendary",
	Item_Fish = "Rare",
}

local function apart(a, b): boolean
	return a.AbsolutePosition.Y + a.AbsoluteSize.Y <= b.AbsolutePosition.Y + 1
		or b.AbsolutePosition.Y + b.AbsoluteSize.Y <= a.AbsolutePosition.Y + 1
		or a.AbsolutePosition.X + a.AbsoluteSize.X <= b.AbsolutePosition.X + 1
		or b.AbsolutePosition.X + b.AbsoluteSize.X <= a.AbsolutePosition.X + 1
end

local function scene(group: string, wanted: { string })
	h.hud(true)
	for _, key in
		{
			"cosmeticsMenu",
			"passWear",
			"looksClear",
			"looksEasy",
			"looksFill",
			"looksSwap",
			"looksBright",
			"windowFit",
			"shortEvery",
			"spaDecorTab",
			"decorOwned",
			"patternLooks",
			"moreWalls",
			"decorRarity",
		}
	do
		h.flag(key, true)
	end
	h.UI.setCoins(4987)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local tiles = {}
	for _, tab in Rules.tabsNow(true) do
		tiles[tab.kind] = Rules.tabTiles(tab, WEAR, true, nil, true, nil, true)
	end
	h.UI.setCosmetics({ top = Rules.top(true, 2, WEAR), tiles = tiles })
	h.UI.open(Rules.SPA_WINDOW)
	local window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
	window.showTab(Rules.DECOR_PREFIX .. group)
	h.UIShim.advance(3)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui.HUD.Root[Rules.SPA_WINDOW]
	for _, name in wanted do
		local item = layer:FindFirstChild(name, true)
		if item == nil then
			error(`decorRarity: {name} is not in {group}`)
		end
		local pill = item:FindFirstChild("Rarity", true)
		local said = if pill then pill:FindFirstChild("Text").Text else ""
		if said ~= WANT[name] then
			error(`decorRarity: {name} says "{said}", want "{WANT[name]}"`)
		end
		if pill then
			for _, piece in item:GetDescendants() do
				local other = piece.Name == "Name"
					or piece.Name == "Action"
					or string.sub(piece.Name, 1, 4) == "Pic_" and piece.Parent == item
				if other and piece:IsA("GuiObject") and not apart(pill, piece) then
					error(`decorRarity: the pill of {name} lies on its {piece.Name}`)
				end
			end
		end
	end
end

return {
	scenes = {
		{
			"DecorRarityWalls",
			function()
				scene("walls", { "Item_Mint", "Item_Hearts", "Item_BubbleWallpaper" })
			end,
		},
		{
			"DecorRarityHoliday",
			function()
				scene("holiday", { "Item_Wreath", "Item_LitTree", "Item_AdventStar" })
			end,
		},
		{
			"DecorRarityShop",
			function()
				scene("shop", { "Item_Fish" })
			end,
		},
	},
}
