--!nocheck
-- LooksEasy (issue 3602, switch looksEasy): the Looks window after Catch a Cat Cafe's decor menu. Every tile ends in a
-- pill saying what a tap does or where it comes from, a status line under the tabs shows the worn look and the count
-- owned, and All and Mine chips sit at its right. Drawn on every tab with All, on Pet outfits with Mine, and on Spa
-- decor with Mine and nothing owned (the "None yet" line). Fails (a script error, which the gate counts) when a shown
-- tile has no pill or the status line or its chips are missing.
local h = ...

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function check(scene)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = find("Cosmetics", gui)
	local status = layer and find("Status", layer)
	if not status then
		error(scene .. ": no status line under the tabs")
	end
	if not (find("Filter_all", status) and find("Filter_mine", status)) then
		error(scene .. ": the All and Mine chips are missing")
	end
	local grid = find("Inside", layer)
	for _, tile in (grid and grid:GetChildren() or {}) do
		if tile:IsA("TextButton") and not find("Action", tile) then
			error(scene .. ": tile " .. tile.Name .. " has no action pill")
		end
	end
end

local function looks(scene, kind, filter, bare)
	h.hud(true)
	h.flag("cosmeticsMenu", true)
	h.flag("passWear", true)
	h.flag("collectionBonus", true)
	h.flag("looksClear", true)
	h.flag("looksEasy", true)
	h.flag("petAccessories", true)
	h.flag("windowFit", true)
	h.UI.setCoins(4987)
	local CosmeticsViewRules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = if bare
		then { owned = {}, wear = {} }
		else {
			owned = {
				outfit = { "BowTie", "SantaHat", "ReindeerAntlers" },
				theme = { "Mint", "SnowyRoof" },
				face = { "RoundSpecs" },
				back = { "CozyCape" },
			},
			wear = { outfit = "SantaHat", theme = "Mint", face = "RoundSpecs", back = "CozyCape" },
		}
	local tiles = {}
	for _, tab in CosmeticsViewRules.tabsNow(true) do
		tiles[tab.kind] = CosmeticsViewRules.tabTiles(tab, wear, true, nil)
	end
	h.UI.setCosmetics({ top = CosmeticsViewRules.top(true, 5, wear), tiles = tiles })
	h.UI.open("Cosmetics")
	local window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
	window.showFilter(filter)
	window.showTab(kind)
	h.UIShim.advance(0.6)
	check(scene)
end

local scenes = {}
for _, each in
	{
		{ "LooksEasyOutfits", "outfit", "all" },
		{ "LooksEasyAccessories", "accessory", "all" },
		{ "LooksEasySpa", "theme", "all" },
		{ "LooksEasyOutfitsMine", "outfit", "mine" },
		{ "LooksEasySpaNone", "theme", "mine", true },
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
	-- only this file's own switch and chip (Scenes.close runs every file's close after every scene)
	close = function()
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow").showFilter("all")
		h.flag("looksEasy", false)
	end,
}
