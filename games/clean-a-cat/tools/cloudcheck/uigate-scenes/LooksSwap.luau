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
	-- a whole drawing builds the collection bar again: the same bar after a tap means only the tiles were drawn
	local bar = find("Collection", layer)
	local ok, problem = pcall(function()
		-- the Looks window's tabs as they show now (spaDecorTab moves Spa decor to Upgrades), then the chips on the
		-- last one, then back to the first
		local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
		local shownTabs = Rules.tabsIn("Cosmetics", true, LiveFlags.isOn("spaDecorTab"), tiles)
		local steps = {}
		for index = 2, #shownTabs do
			table.insert(steps, { "Tab_" .. shownTabs[index].kind, shownTabs[index].kind, "all" })
		end
		local last = shownTabs[#shownTabs].kind
		-- (looksOwned, issue 3921) only owned looks show, with no All and Mine chips
		local ownedOnly = LiveFlags.isOn("looksOwned")
		if not ownedOnly then
			table.insert(steps, { "Filter_mine", last, "mine" })
			table.insert(steps, { "Filter_all", last, "all" })
		end
		table.insert(steps, { "Tab_" .. shownTabs[1].kind, shownTabs[1].kind, "all" })
		for _, step in steps do
			local button = find(step[1], layer)
			if not button then
				error(scene .. ": no " .. step[1])
			end
			h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
			h.UIShim.advance(0.5)
			if bar == nil or find("Collection", layer) ~= bar then
				error(scene .. ": " .. step[1] .. " drew the whole window again")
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
			local want = Rules.filter(Rules.tilesOf(tiles, step[2], false, ownedOnly), step[3])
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
	-- Looks opens on the tab it was left on; an earlier scene in a full run can leave it on another (issue 3830)
	local outfitTab = find("Tab_outfit", layer)
	if outfitTab then
		h.UIShim.fire(h.UIShim.eventOf(outfitTab, "Activated"))
		h.UIShim.advance(1)
	end
	local first = find("Item_BowTie", layer)
	if first == nil then
		error(scene .. ": Looks shows no BowTie tile on its outfit tab")
	end
	h.UI.open("Pets")
	h.UIShim.advance(1)
	h.UI.open("Cosmetics")
	h.UIShim.advance(1)
	local again = find("Item_BowTie", layer)
	if first == nil or again ~= first then
		error(scene .. ": Looks drew its tiles again on a reopen with nothing changed")
	end
	-- (issue 3856) the width a window asks for is the same at every step of its pop: float noise rounded it to 1215 or
	-- 1216 design px at iPad mini, and a new width drew Looks again (seen only at some clock times of a full run)
	local pop = layer:FindFirstChild("MotionScale")
	if pop then
		local Window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window")
		local settled = Window.wide(100, { layer = layer })
		-- pop sizes at which it read 1215 on iPad mini before the fix, and round ones
		for _, size in
			{ 0.8, 0.85, 0.9, 0.9047, 0.9091, 0.9107, 0.9151, 0.921, 0.927, 0.9345, 0.942, 0.99 }
		do
			pop.Scale = size
			h.UIShim.advance(1 / 60)
			local now = Window.wide(100, { layer = layer })
			if now ~= settled then
				pop.Scale = 1
				error(
					string.format(
						"%s: %d px wide at pop %.4f, %d settled",
						scene,
						now,
						size,
						settled
					)
				)
			end
		end
		pop.Scale = 1
		h.UIShim.advance(1 / 60)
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
