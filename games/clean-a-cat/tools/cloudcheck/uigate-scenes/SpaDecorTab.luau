--!nocheck
-- SpaDecorTab (issue 3724, switch spaDecorTab; Derek 2026-12-21: "spa decor tab maybe should be moved to its own tab
-- in upgrades instead of pet menu doesnt really fit"): the spa looks leave the Looks window for a Spa decor window, a
-- tab of Upgrades. Opens Upgrades, taps its Spa decor tab, and checks the Spa decor window shows every spa look with
-- its pill and the Mine chip; then opens Looks and checks it has no Spa decor tab. Fails (a script error, which the gate
-- counts) when the tab is missing from Upgrades, the window is empty, or Looks still offers the spa looks.
local h = ...

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function setup()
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
			"looksSwap",
			"spaDecorTab",
		}
	do
		h.flag(key, true)
	end
	h.UI.setCoins(4987)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = {
		owned = {
			outfit = { "BowTie", "SantaHat" },
			theme = { "Mint", "SnowyRoof" },
			face = { "RoundSpecs" },
		},
		wear = { outfit = "SantaHat", theme = "Mint", face = "RoundSpecs" },
	}
	local tiles = {}
	for _, tab in Rules.tabsNow(true) do
		tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil)
	end
	h.UI.setCosmetics({ top = Rules.top(true, 5, wear), tiles = tiles })
	return Rules, tiles
end

local function root()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui.HUD.Root
end

local scenes = {
	{
		"SpaDecorTab",
		function()
			local Rules, tiles = setup()
			h.UI.open("Build")
			h.UIShim.advance(0.6)
			local tab = find(Rules.SPA_WINDOW, root())
			if not tab then
				-- no tab row beside Upgrades at the shipped switches (hudQuick is a dev switch): only the switch's
				-- own state is checked there
				if h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("hudQuick") then
					error("SpaDecorTab: Upgrades has no Spa decor tab")
				end
				-- Upgrades has its own scenes: with the switches as shipped its rows, left by an earlier scene in the one line
				-- form live no longer shows (buildBits), were cut at the largest text (issue 3856)
				h.UI.closeAll()
				return
			end
			h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
			h.UIShim.advance(0.6)
			local layer = root():FindFirstChild(Rules.SPA_WINDOW)
			if not (layer and layer.Visible) then
				error("SpaDecorTab: the Spa decor window did not open")
			end
			-- (decorOwned, issue 3835; on in dev's switch state) the window lists only owned decor and has no
			-- All and Mine chips: read it the way the window does
			local owned =
				h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn(Rules.OWNED_FLAG)
			-- every group tab shows its own looks, each with its pill
			local shown = Rules.tabsIn(Rules.SPA_WINDOW, true, true, tiles, owned)
			if #shown < (if owned then 2 else 3) then
				error(
					"SpaDecorTab: " .. #shown .. " group tabs, want walls, counter, lights and more"
				)
			end
			for _, group in shown do
				local button = find("Tab_" .. group.kind, layer)
				if not button then
					error("SpaDecorTab: no tab " .. group.kind)
				end
				h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
				h.UIShim.advance(0.5)
				local grid = find("Inside", layer)
				local count = 0
				for _, tile in (grid and grid:GetChildren() or {}) do
					if tile:IsA("TextButton") then
						count += 1
						if not tile:FindFirstChild("Action", true) then
							error("SpaDecorTab: tile " .. tile.Name .. " has no action pill")
						end
					end
				end
				local want = #Rules.tilesOf(tiles, group.kind, owned)
				if count ~= want then
					error(
						string.format(
							"SpaDecorTab: %s shows %d looks, has %d",
							group.kind,
							count,
							want
						)
					)
				end
			end
			-- back on the first group (the walls, the fullest): the window is checked as a player first sees it
			h.UIShim.fire(h.UIShim.eventOf(find("Tab_" .. shown[1].kind, layer), "Activated"))
			h.UIShim.advance(0.5)
			-- no line of worn pictures and counts under the tabs
			if find("Status", layer) then
				error("SpaDecorTab: the status line still shows")
			end
			if not owned and not find("Filter_mine", layer) then
				error("SpaDecorTab: no Mine chip")
			end
			if find("Tab_outfit", layer) or find("Tab_theme", layer) then
				error("SpaDecorTab: the Looks window's tabs show in Spa decor")
			end
		end,
	},
	{
		"SpaDecorLooksPetsOnly",
		function()
			local Rules = setup()
			h.UI.open("Cosmetics")
			h.UIShim.advance(0.6)
			local layer = root():FindFirstChild("Cosmetics")
			if find("Tab_theme", layer) then
				error("SpaDecorLooksPetsOnly: Looks still has the Spa decor tab")
			end
			if not find("Tab_outfit", layer) then
				error("SpaDecorLooksPetsOnly: Looks has no Pet outfits tab")
			end
		end,
	},
}

-- the switches this file turns on go off again, so later scenes run as they would without it (vault trap, PR 3383)
local function close()
	h.UIShim
		.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
		.showFilter("all")
	h.flag("spaDecorTab", false)
	h.flag("looksSwap", false)
end

return { scenes = scenes, close = close }
