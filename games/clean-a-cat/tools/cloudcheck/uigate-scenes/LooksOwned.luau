--!nocheck
-- LooksOwned (issues 3920 and 3921, switches looksBare and looksOwned; Derek 2026-12-22: "remove this area from looks
-- juts adds bloat", "remove being able to see locked (not owned) styles from the looks area"): the Looks window with a
-- few looks owned, many owned, and none. Fails (a script error, which the gate counts) when the worn looks line or the
-- All and Mine chips show, a tab shows a look not owned, or a tab with none owned has no picture note.
-- LooksBare has looksBare alone: no worn looks line, the chips in the tab row.
local h = ...

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local FEW = {
	owned = {
		outfit = { "BowTie", "SantaHat", "ReindeerAntlers" },
		face = { "RoundSpecs" },
		back = { "CozyCape" },
	},
	wear = { outfit = "SantaHat", face = "RoundSpecs" },
}
local ONE = { owned = { outfit = { "BowTie" } }, wear = { outfit = "BowTie" } }
local NONE = { owned = {}, wear = {} }

-- `tall`: the Pets tab first with many pets, so its frame is as tall as it gets and the few looks must fill it
local function looks(scene, wear, ownedOnly, tall)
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
			"looksBare",
		}
	do
		h.flag(key, true)
	end
	h.flag("looksOwned", ownedOnly)
	-- dev's switch state keeps every switch on: LooksBare lists only owned looks there too
	ownedOnly = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("looksOwned")
	h.UI.setCoins(4987)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	if wear == nil then
		local Wear = h.UIShim.require("ReplicatedStorage.Shared.PassWearRules")
		wear = { owned = {}, wear = { outfit = "SantaHat" } }
		for _, kind in { "outfit", "face", "back" } do
			wear.owned[kind] = table.clone(Wear.ITEMS[kind])
		end
	end
	local tiles = {}
	for _, tab in Rules.tabsNow(true) do
		tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil)
	end
	h.UI.setCosmetics({ top = Rules.top(true, 5, wear), tiles = tiles })
	if tall then
		local pets = {}
		local kinds = { "Solstice", "Ooze", "Lotus", "Clover", "Sprout", "Page" }
		for id = 1, 24 do
			table.insert(pets, { id = id, kind = kinds[(id - 1) % #kinds + 1], star = 1 })
		end
		h.UI.setPets(pets, {}, true)
		pcall(h.UI.open, "Pets")
		h.UIShim.advance(1.2)
	end
	h.UI.open("Cosmetics")
	local window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
	window.showFilter("all")
	window.showTab("outfit")
	h.UIShim.advance(0.8)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui.HUD.Root:FindFirstChild("Cosmetics")
	if not (layer and layer.Visible) then
		error(scene .. ": the Looks window is not open")
	end
	for _, kind in { "accessory", "outfit" } do
		local tab = find("Tab_" .. kind, layer)
		if not tab then
			error(scene .. ": no tab " .. kind)
		end
		h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
		h.UIShim.advance(0.6)
		if find("Status", layer) then
			error(scene .. ": the worn looks line still shows on " .. kind)
		end
		local chips = find("Filter_all", layer) ~= nil or find("Filter_mine", layer) ~= nil
		if chips == ownedOnly then
			error(scene .. ": the All and Mine chips are wrong on " .. kind)
		end
		local grid = find("Inside", layer)
		local count = 0
		for _, tile in (grid and grid:GetChildren() or {}) do
			if tile:IsA("TextButton") then
				count += 1
				local pill = find("Action", tile)
				if ownedOnly and (pill == nil or pill:GetAttribute("Tone") == "locked") then
					error(scene .. ": " .. tile.Name .. " is not owned and still shows")
				end
			end
		end
		local want = #Rules.tilesOf(tiles, kind, false, ownedOnly)
		if count ~= want then
			error(string.format("%s: %s shows %d looks, want %d", scene, kind, count, want))
		end
		if want == 0 and not (find("EmptyNote", layer) or find("Empty", layer)) then
			error(scene .. ": no picture note with no look owned on " .. kind)
		end
	end
end

local scenes = {}
for _, each in
	{
		{ "LooksBare", FEW, false },
		{ "LooksOwned", FEW, true },
		{ "LooksOwnedOne", ONE, true, true },
		{ "LooksOwnedTall", FEW, true, true },
		{ "LooksOwnedAll", nil, true },
		{ "LooksOwnedNone", NONE, true },
	}
do
	table.insert(scenes, {
		each[1],
		function()
			looks(each[1], each[2], each[3], each[4])
		end,
	})
end

return {
	scenes = scenes,
	close = function()
		h.UI.setPets({}, {}, true)
	end,
}
