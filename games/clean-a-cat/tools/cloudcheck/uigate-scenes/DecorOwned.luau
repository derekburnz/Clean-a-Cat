--!nocheck
-- DecorOwned (issue 3835, switch decorOwned; Derek 2026-12-21: "don't show locked decor items players dont have and
-- only show ones you have"): the Spa decor window lists only owned decor. DecorOwned opens Upgrades > Spa decor with
-- two looks owned and the coin wallpapers on sale, taps every group tab and fails (a script error, which the gate
-- counts) when a tab shows a look it should not, a group with nothing owned has a tab, the Shop tab is missing or the
-- All and Mine chips still show. DecorOwnedEmpty owns nothing and fails without the picture card.
local h = ...

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function setup(wear, patterns)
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
			"decorOwned",
		}
	do
		h.flag(key, true)
	end
	h.flag("patternLooks", patterns)
	h.UI.setCoins(4987)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local tiles = {}
	for _, tab in Rules.tabsNow(true) do
		tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil, patterns)
	end
	h.UI.setCosmetics({ top = Rules.top(true, 2, wear), tiles = tiles })
	return Rules, tiles
end

local function root()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui.HUD.Root
end

-- Upgrades, then its Spa decor tab; nil where the shipped switches give Upgrades no tab row (hudQuick is a dev switch)
local function openSpa(Rules)
	h.UI.open("Build")
	h.UIShim.advance(0.6)
	local tab = find(Rules.SPA_WINDOW, root())
	if not tab then
		if h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("hudQuick") then
			error("DecorOwned: Upgrades has no Spa decor tab")
		end
		-- Upgrades has its own scenes: with the switches as shipped its rows, left by an earlier scene in the one line
		-- form live no longer shows (buildBits), were cut at the largest text (issue 3856)
		h.UI.closeAll()
		return nil
	end
	h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
	h.UIShim.advance(0.6)
	local layer = root():FindFirstChild(Rules.SPA_WINDOW)
	if not (layer and layer.Visible) then
		error("DecorOwned: the Spa decor window did not open")
	end
	return layer
end

local scenes = {
	{
		"DecorOwned",
		function()
			local Rules, tiles = setup({
				owned = { outfit = { "BowTie" }, theme = { "Mint", "SnowyRoof" } },
				wear = { outfit = "BowTie", theme = "Mint" },
			}, true)
			local layer = openSpa(Rules)
			if not layer then
				return
			end
			local shown = Rules.tabsIn(Rules.SPA_WINDOW, true, true, tiles, true)
			local shopKind = Rules.DECOR_PREFIX .. Rules.SHOP_GROUP.key
			-- walls (Mint), roof (Snowy roof) and the Shop: nothing else
			if #shown ~= 3 or shown[3].kind ~= shopKind then
				error("DecorOwned: " .. #shown .. " tabs, want walls, roof and Shop")
			end
			if find("Tab_" .. Rules.DECOR_PREFIX .. "counter", layer) then
				error("DecorOwned: the Counter tab shows with no counter look owned")
			end
			for _, group in shown do
				local button = find("Tab_" .. group.kind, layer)
				if not button then
					error("DecorOwned: no tab " .. group.kind)
				end
				h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
				h.UIShim.advance(0.5)
				local grid = find("Inside", layer)
				local count = 0
				for _, tile in (grid and grid:GetChildren() or {}) do
					if tile:IsA("TextButton") then
						count += 1
					end
				end
				local want = #Rules.tilesOf(tiles, group.kind, true)
				if count ~= want then
					error(
						string.format(
							"DecorOwned: %s shows %d looks, has %d",
							group.kind,
							count,
							want
						)
					)
				end
			end
			h.UIShim.fire(h.UIShim.eventOf(find("Tab_" .. shown[1].kind, layer), "Activated"))
			h.UIShim.advance(0.5)
			if find("Filter_mine", layer) or find("Filter_all", layer) then
				error("DecorOwned: the All and Mine chips still show")
			end
		end,
	},
	{
		"DecorOwnedEmpty",
		function()
			local Rules =
				setup({ owned = { outfit = { "BowTie" } }, wear = { outfit = "BowTie" } }, false)
			local layer = openSpa(Rules)
			if not layer then
				return
			end
			-- the picture note fills the grid's room (RoomFill.note) where roomFill is on, a picture row where it is off
			if not (find("EmptyNote", layer) or find("EmptyDecor", layer)) then
				error("DecorOwnedEmpty: no picture card with no decor owned")
			end
			if find("Filter_mine", layer) then
				error("DecorOwnedEmpty: the Mine chip shows")
			end
		end,
	},
}

-- the switches this file turns on go off again, so later scenes run as they would without it (vault trap, PR 3383)
local function close()
	h.flag("decorOwned", false)
	h.flag("spaDecorTab", false)
	h.flag("looksSwap", false)
end

return { scenes = scenes, close = close }
