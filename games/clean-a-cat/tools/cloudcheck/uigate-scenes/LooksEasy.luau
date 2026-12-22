--!nocheck
-- LooksEasy (issue 3602, switch looksEasy): the Looks window after Catch a Cat Cafe's decor menu. Every tile ends in a
-- pill saying what a tap does or where it comes from, a status line under the tabs shows the worn look and the count
-- owned, and All and Mine chips sit at its right (on a short screen the chips end the tab row, with no status line).
-- Drawn on every tab with All, on Pet outfits with Mine, and on Spa
-- decor with Mine and nothing owned (the "None yet" line). Fails (a script error, which the gate counts) when a shown
-- tile has no pill, the chips are missing or a chip or tab sticks out of the card.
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
	-- the Looks window itself (HUD/Root/Cosmetics), never the Index's Cosmetics tab of the same name, which stays
	-- Visible inside a closed Index once an earlier scene has opened it (the full run's order: IndexTabsCosmetics,
	-- IndexLegendCosmeticsPop, IndexOneListCosmetics and EdgeRoomIndexLooks all come before this file)
	local hud = gui:FindFirstChild("HUD")
	local root = if hud then hud:FindFirstChild("Root") else nil
	local layer = if root then root:FindFirstChild("Cosmetics") else nil
	if not layer then
		error(scene .. ": the Looks window is not open")
	end
	-- the status line shows on a screen with room; a short one puts the chips at the end of the tab row
	-- (looksOwned, issue 3921) only owned looks show, so All and Mine go: LooksOwned.luau checks that form
	local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
	if
		not LiveFlags.isOn("looksOwned")
		and not (find("Filter_all", layer) and find("Filter_mine", layer))
	then
		error(scene .. ": the All and Mine chips are missing")
	end
	-- every chip and tab inside the card (on a short screen they share one row)
	local card = find("Card", layer)
	if card then
		local left, right = card.AbsolutePosition.X, card.AbsolutePosition.X + card.AbsoluteSize.X
		for _, piece in layer:GetDescendants() do
			if
				piece:IsA("GuiButton")
				and (piece.Name:match("^Filter_") or piece.Name:match("^Tab_"))
			then
				local x = piece.AbsolutePosition.X
				if x < left - 1 or x + piece.AbsoluteSize.X > right + 1 then
					error(
						string.format(
							"%s: %s sticks out of the card (%.0f to %.0f, card %.0f to %.0f)",
							scene,
							piece.Name,
							x,
							x + piece.AbsoluteSize.X,
							left,
							right
						)
					)
				end
			end
		end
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
		h.UIShim
			.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
			.showFilter("all")
		h.flag("looksEasy", false)
	end,
}
