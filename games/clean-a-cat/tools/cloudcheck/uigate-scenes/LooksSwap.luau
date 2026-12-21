--!nocheck
-- LooksSwap (issue 3723, switch looksSwap): a Looks tab or chip tap draws once. Before, a tab tap drew the whole
-- window, then the card's new height changed the room its tab group's frame left and Window.onFill drew it all again
-- a frame later (Derek: "little lag spikje when switching between these tabs"). Opens Pet outfits, then taps
-- Accessories, Spa decor, the Mine chip and Pet outfits. Fails (a script error, which the gate counts) when a tap
-- draws the whole window again, the card moves or changes size, the grid shows the wrong tab's looks, or the tapped
-- tab is not the gold one.
local h = ...

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") then
			return piece
		end
	end
	return nil
end

local function swap(scene)
	h.hud(true)
	for _, key in
		{
			"cosmeticsMenu",
			"passWear",
			"collectionBonus",
			"looksClear",
			"looksEasy",
			"petAccessories",
			"windowFit",
		}
	do
		h.flag(key, true)
	end
	h.flag("looksSwap", true)
	h.UI.setCoins(4987)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = {
		owned = {
			outfit = { "BowTie", "SantaHat", "ReindeerAntlers" },
			theme = { "Mint" },
			face = { "RoundSpecs" },
		},
		wear = { outfit = "SantaHat", theme = "Mint", face = "RoundSpecs" },
	}
	local tiles = {}
	for _, tab in Rules.tabsNow(true) do
		tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil)
	end
	h.UI.setCosmetics({ top = Rules.top(true, 5, wear), tiles = tiles })
	local window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
	window.showFilter("all")
	window.showTab("outfit")
	h.UI.open("Cosmetics")
	h.UIShim.advance(1)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui.HUD.Root.Cosmetics
	local card = find("Card", layer)
	local at, size = card.AbsolutePosition, card.AbsoluteSize
	local redraws = 0
	local real = window.refresh
	window.refresh = function(...)
		redraws += 1
		return real(...)
	end
	local ok, problem = pcall(function()
		for _, step in
			{
				{ "Tab_accessory", "accessory", "all" },
				{ "Tab_theme", "theme", "all" },
				{
					"Filter_mine",
					"theme",
					"mine",
				},
				{ "Filter_all", "theme", "all" },
				{ "Tab_outfit", "outfit", "all" },
			}
		do
			local button = find(step[1], layer)
			if not button then
				error(scene .. ": no " .. step[1])
			end
			h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
			h.UIShim.advance(0.5)
			if redraws > 0 then
				error(scene .. ": " .. step[1] .. " drew the whole window " .. redraws .. " times")
			end
			if
				(card.AbsolutePosition - at).Magnitude > 1
				or (card.AbsoluteSize - size).Magnitude > 1
			then
				error(
					string.format(
						"%s: %s moved the card (%.0f,%.0f %.0fx%.0f, was %.0f,%.0f %.0fx%.0f)",
						scene,
						step[1],
						card.AbsolutePosition.X,
						card.AbsolutePosition.Y,
						card.AbsoluteSize.X,
						card.AbsoluteSize.Y,
						at.X,
						at.Y,
						size.X,
						size.Y
					)
				)
			end
			local want = Rules.filter(tiles[step[2]], step[3])
			local grid = find("Inside", layer)
			local count = 0
			for _, tile in grid:GetChildren() do
				if tile:IsA("TextButton") then
					count += 1
					if not tile:FindFirstChild("Action", true) then
						error(scene .. ": tile " .. tile.Name .. " has no action pill")
					end
				end
			end
			if count ~= #want then
				error(
					string.format(
						"%s: %s shows %d tiles, %s has %d",
						scene,
						step[1],
						count,
						step[2],
						#want
					)
				)
			end
			local open = find("Tab_" .. step[2], layer)
			if not open or open:GetAttribute("Open") ~= true then
				error(scene .. ": Tab_" .. step[2] .. " is not the open tab after " .. step[1])
			end
		end
	end)
	window.refresh = real
	if not ok then
		error(problem)
	end
end

-- LooksKeep: Looks opened, then Pets, then Looks again with nothing changed keeps the drawing it had (the same grid
-- and tiles): before, each Pets tab tap back to Looks built its about 500 pieces two or three times over.
local function keep(scene)
	h.hud(true)
	for _, key in
		{
			"cosmeticsMenu",
			"passWear",
			"collectionBonus",
			"looksClear",
			"looksEasy",
			"petAccessories",
			"windowFit",
		}
	do
		h.flag(key, true)
	end
	h.flag("looksSwap", true)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = { owned = { outfit = { "BowTie" } }, wear = { outfit = "BowTie" } }
	local tiles = {}
	for _, tab in Rules.tabsNow(true) do
		tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil)
	end
	h.UI.setCosmetics({ top = Rules.top(true, 5, wear), tiles = tiles })
	h.UI.open("Cosmetics")
	h.UIShim.advance(1)
	local layer = game:GetService("Players").LocalPlayer
		:FindFirstChildOfClass("PlayerGui").HUD.Root.Cosmetics
	local first = find("Item_BowTie", layer)
	h.UI.open("Pets")
	h.UIShim.advance(1)
	h.UI.open("Cosmetics")
	h.UIShim.advance(1)
	local again = find("Item_BowTie", layer)
	if first == nil or again ~= first then
		error(scene .. ": Looks drew its tiles again on a reopen with nothing changed")
	end
end

return {
	scenes = {
		{
			"LooksSwap",
			function()
				swap("LooksSwap")
			end,
		},
		{
			"LooksKeep",
			function()
				keep("LooksKeep")
			end,
		},
	},
	close = function()
		h.UIShim
			.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
			.showFilter("all")
		h.flag("looksSwap", false)
	end,
}
