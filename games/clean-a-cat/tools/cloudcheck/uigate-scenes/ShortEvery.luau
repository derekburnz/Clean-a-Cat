--!nocheck
-- ShortEvery (issue 4017, switch shortEvery; Derek 2026-12-22 on the green wallpaper prices: "i dont have enough money
-- swhould show red"): the Shop tab of Spa decor with 1,800 coins (one wallpaper within reach, two not) and the
-- Supplies window with 60. Each scene fails (a script error, which the gate counts) when a price the player cannot
-- pay is not the clear red or one they can pay is, and the Shop scene when a name reaches its button or its words are
-- taller than their box.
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

local function isRed(piece)
	local top = h.UIShim.require("ReplicatedStorage.Shared.ShortLookRules").TOP
	local face = piece:FindFirstChildOfClass("UIGradient")
	local got = face and face.Color.Keypoints[1].Value
	return got ~= nil
		and math.abs(got.R - top.R) < 0.02
		and math.abs(got.G - top.G) < 0.02
		and math.abs(got.B - top.B) < 0.02
end

-- Opens Build, then taps the tab of window `name` in its row; opens the window itself where there is no tab row
local function openTab(name)
	h.UI.open("Build")
	h.UIShim.advance(0.6)
	local tab = find(name, root():FindFirstChild("Build") or root())
	if tab and tab:IsA("GuiButton") then
		h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
	else
		h.UI.closeAll()
		h.UI.open(name)
	end
	h.UIShim.advance(0.8)
	local layer = root():FindFirstChild(name)
	if not (layer and layer.Visible) then
		error("ShortEvery: " .. name .. " did not open")
	end
	return layer
end

local function start(coins, keys)
	h.hud(true)
	for _, key in { "shortEvery", "shortRed", "warmTheme", "windowFit", "textSizeFit" } do
		h.flag(key, true)
	end
	for _, key in keys do
		h.flag(key, true)
	end
	h.UI.setCoins(coins)
end

local scenes = {
	{
		"ShortEveryDecor",
		function()
			local coins = 1800
			start(coins, {
				"cosmeticsMenu",
				"passWear",
				"looksClear",
				"looksEasy",
				"looksFill",
				"looksSwap",
				"spaDecorTab",
				"decorOwned",
				"patternLooks",
			})
			local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
			local wear = {
				owned = { theme = { "CandyStripes", "SnowyRoof" } },
				wear = { theme = "CandyStripes" },
			}
			local tiles = {}
			for _, tab in Rules.tabsNow(true) do
				tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil, true)
				Rules.markShort(tiles[tab.kind], coins)
			end
			h.UI.setCosmetics({ top = Rules.top(true, 2, wear), tiles = tiles })
			local layer = openTab(Rules.SPA_WINDOW)
			local shop = find("Tab_" .. Rules.DECOR_PREFIX .. Rules.SHOP_GROUP.key, layer)
			if not shop then
				error("ShortEveryDecor: no Shop tab")
			end
			h.UIShim.fire(h.UIShim.eventOf(shop, "Activated"))
			h.UIShim.advance(0.6)
			-- a window that spends coins shows them, where the HUD's own count steps away for it (noBandCoins)
			local flags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
			if flags.isOn("coinBand") and flags.isOn("noBandCoins") then
				local supplies = root():FindFirstChild("Supplies")
				local chip = find("Coins", layer:FindFirstChild("Band", true) or layer)
				if supplies and not chip then
					error("ShortEveryDecor: no coins shown beside the X")
				end
			end
			for id, red in { PicnicPlaid = false, Diamonds = true, PawPrints = true } do
				local card = find("Item_" .. id, layer)
				local pill = card and find("Action", card)
				if not pill then
					error("ShortEveryDecor: " .. id .. " has no price")
				end
				if isRed(pill) ~= red then
					error(
						"ShortEveryDecor: " .. id .. " is " .. (if red then "not " else "") .. "red"
					)
				end
				local name = find("Name", card)
				local foot = name.AbsolutePosition.Y + name.AbsoluteSize.Y
				if foot > pill.AbsolutePosition.Y + 1 then
					error("ShortEveryDecor: the name of " .. id .. " runs under its price")
				end
				if name.TextBounds.Y > name.AbsoluteSize.Y + 1 then
					error("ShortEveryDecor: the name of " .. id .. " is taller than its box")
				end
			end
		end,
	},
	{
		"ShortEveryRefused",
		function()
			start(
				600,
				{
					"spaSupplies",
					"supplyRow",
					"supplyShop",
					"toastCards",
					"toastMiddle",
					"toastTop",
				}
			)
			h.UI.setSupplies(
				{ BubbleShampoo = 1, SpeedySoap = 2, SilkRibbon = 0, CatnipBomb = 0 },
				{},
				{},
				600
			)
			local layer = openTab("Supplies")
			h.UI.toast("Catnip Bubble Bomb costs 1800 coins", "warning")
			h.UIShim.advance(0.3)
			local toast = root():FindFirstChild("Toast")
			if not (toast and toast.Visible and toast.ZIndex > layer.ZIndex) then
				error("ShortEveryRefused: the refusal is not in front of the window")
			end
		end,
	},
	{
		"ShortEverySupplies",
		function()
			local Supply = h.UIShim.require("ReplicatedStorage.Shared.SupplyRules")
			local coins = 60
			start(coins, { "spaSupplies", "supplyRow", "supplyShop" })
			h.UI.setSupplies(
				{ BubbleShampoo = Supply.MAX, SpeedySoap = 2, SilkRibbon = 0, CatnipBomb = 0 },
				{ "SpeedySoap" },
				{
					{ rarity = "Rare", percent = 53.8 },
					{ rarity = "Epic", percent = 31 },
					{ rarity = "Legendary", percent = 15.2 },
				},
				coins
			)
			local layer = openTab("Supplies")
			local reds = 0
			for _, item in Supply.ITEMS do
				local row = find(item, layer)
				local buy = row and find("Buy", row)
				local info = Supply.info(item, true)
				if buy and info.price then
					local want = info.price > coins and item ~= "BubbleShampoo" -- a full shelf stays pale
					if isRed(buy) ~= want then
						error(
							"ShortEverySupplies: "
								.. item
								.. " is "
								.. (if want then "not " else "")
								.. "red"
						)
					end
					reds += if want then 1 else 0
				end
			end
			if reds == 0 then
				error("ShortEverySupplies: no pack is short of coins")
			end
		end,
	},
}

local function close()
	for _, key in { "shortEvery", "spaDecorTab", "decorOwned", "looksSwap", "patternLooks" } do
		h.flag(key, false)
	end
end

return { scenes = scenes, close = close }
