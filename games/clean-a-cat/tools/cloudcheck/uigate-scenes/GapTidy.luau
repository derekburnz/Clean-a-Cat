--!nocheck
-- GapTidy (issue 3895, switch gapTidy; Studio bug run 2026-12-22, findings 21 and 31): on a tablet or a PC the Supplies
-- rows, the Profile tiles and the Spa decor looks fill their window from the top with small gaps. Each scene opens the
-- window from its tab group, as a player does, and fails (a script error, which the gate counts) when the first row
-- does not sit at the top of its list, when two rows stand further apart than a small gap, or when a look on sale
-- for coins shows a padlock. The layout is checked where the frame leaves room (the tab groups are dev switches) and
-- not on phones, which the switch leaves as they were.
local h = ...

local GAP_MOST = 30 -- real px between two rows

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

local function switch(key)
	return h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn(key)
end

local function phone()
	local _, short =
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit").screenScale()
	return short
end

-- Opens `first`, then taps the tab of window `name` in its row; opens the window itself where there is no tab row
local function openTab(first, name)
	h.UI.open(first)
	h.UIShim.advance(0.6)
	local tab = find(name, root():FindFirstChild(first) or root())
	if tab and tab:IsA("GuiButton") then
		h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
	else
		h.UI.closeAll()
		h.UI.open(name)
	end
	h.UIShim.advance(0.8)
	local layer = root():FindFirstChild(name)
	if not (layer and layer.Visible) then
		error("GapTidy: " .. name .. " did not open")
	end
	return layer
end

-- `pieces` stand in rows from `top` (real px) down with no wide gap
local function close(what, top, pieces)
	if phone() or not (switch("roomFill") and switch("tabFill")) then
		return
	end
	local rows = {}
	for _, piece in pieces do
		local from, to = piece.AbsolutePosition.Y, piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
		rows[math.floor(from + 0.5)] = to
	end
	local starts = {}
	for from in rows do
		table.insert(starts, from)
	end
	table.sort(starts)
	local last = top
	for _, from in starts do
		if from - last > GAP_MOST then
			error(string.format("GapTidy: %s has a blank band of %d px", what, from - last))
		end
		last = rows[from]
	end
end

local scenes = {
	{
		"GapTidySupplies",
		function()
			h.hud(true)
			for _, key in
				{ "gapTidy", "spaSupplies", "supplyRow", "supplyShop", "windowFit", "textSizeFit" }
			do
				h.flag(key, true)
			end
			h.UI.setCoins(254613)
			h.UI.setSupplies(
				{ BubbleShampoo = 7, SpeedySoap = 2, SilkRibbon = 0, CatnipBomb = 0 },
				{
					"BubbleShampoo",
				},
				{
					{ rarity = "Rare", percent = 53.8 },
					{ rarity = "Epic", percent = 31 },
					{ rarity = "Legendary", percent = 15.2 },
				},
				254613
			)
			local layer = openTab("Build", "Supplies")
			local body = find("Body", layer)
			local rows = {}
			for _, piece in body:GetChildren() do
				if piece:IsA("Frame") and piece.Visible then
					table.insert(rows, piece)
				end
			end
			if #rows ~= 4 then
				error("GapTidySupplies: " .. #rows .. " rows, want 4")
			end
			close("Supplies", body.AbsolutePosition.Y, rows)
		end,
	},
	{
		"GapTidyProfile",
		function()
			h.hud(true)
			for _, key in { "gapTidy", "profile", "windowFit", "textSizeFit" } do
				h.flag(key, true)
			end
			local all = {
				seconds = 40200,
				washes = 123456,
				coins = 98765432,
				bestStars = 5,
				legendary = 1234,
				pets = 456,
				builds = 78,
				friendWashes = 9999,
			}
			h.UI.setProfile({ name = "Longdisplaynamehere", all = all, week = all })
			local layer = openTab("Settings", "Profile")
			local head, grid = find("Head", layer), find("Tiles", layer)
			local tiles, across = {}, 0
			for _, piece in grid:GetChildren() do
				if piece:IsA("GuiObject") then
					table.insert(tiles, piece)
				end
			end
			for _, piece in tiles do
				if math.abs(piece.AbsolutePosition.Y - tiles[1].AbsolutePosition.Y) < 2 then
					across += 1
				end
			end
			if not phone() and across ~= 4 then
				error("GapTidyProfile: " .. across .. " tiles in the first row, want 4")
			end
			close("Profile", head.AbsolutePosition.Y + head.AbsoluteSize.Y, tiles)
		end,
	},
	{
		"GapTidyDecor",
		function()
			h.hud(true)
			for _, key in
				{
					"gapTidy",
					"cosmeticsMenu",
					"passWear",
					"looksClear",
					"looksEasy",
					"looksFill",
					"looksSwap",
					"windowFit",
					"spaDecorTab",
					"decorOwned",
					"patternLooks",
				}
			do
				h.flag(key, true)
			end
			h.UI.setCoins(254613)
			local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
			local wear = { owned = {}, wear = {} }
			local tiles = {}
			for _, tab in Rules.tabsNow(true) do
				tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil, true)
			end
			h.UI.setCosmetics({ top = Rules.top(true, 0, wear), tiles = tiles })
			local layer = openTab("Build", Rules.SPA_WINDOW)
			local grid, scroll = find("Inside", layer), find("Grid", layer)
			local looks = {}
			for _, piece in grid:GetChildren() do
				if piece:IsA("TextButton") then
					table.insert(looks, piece)
					if find("Shade", piece) or find("Lock", piece) then
						error("GapTidyDecor: " .. piece.Name .. " is on sale and shows a padlock")
					end
				end
			end
			if #looks == 0 then
				error("GapTidyDecor: no look on sale")
			end
			close("Spa decor", scroll.AbsolutePosition.Y, looks)
		end,
	},
}

local function done()
	for _, key in { "gapTidy", "spaDecorTab", "decorOwned", "looksSwap", "patternLooks" } do
		h.flag(key, false)
	end
end

return { scenes = scenes, close = done }
