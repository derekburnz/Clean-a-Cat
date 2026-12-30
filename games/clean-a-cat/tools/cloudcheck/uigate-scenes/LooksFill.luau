--!nocheck
-- LooksFill (issue 3516, switch looksFill): the Looks window's grid of looks reaches down to its window's bottom on
-- each of its tabs, after the Pets tab (many pets, a tall frame) was open, so no blank room sits under a cut row (Derek
-- 2026-12-17: "not so much blank space at bottom of menu"). Fails (a script error, which the gate counts) when the
-- grid's bottom stands more than GAP design px above the card's bottom while rows still wait below. Checked in dev's
-- switch state only: there Looks is a tab of Pets and the frame switches are on.
local h = ...

local GAP = 40 -- design px: the window's own padding and the grid's foot room, never a row's worth
local KINDS = { "outfit", "accessory", "theme" }

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function check(kind)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = find("Cosmetics", gui)
	local card = layer and find("Card", layer)
	local holder = card and find("GridHolder", card)
	local grid = holder and holder:FindFirstChild("Grid")
	if not (card and holder and grid) then
		return
	end
	local scale = card.AbsoluteSize.X / math.max(1, card.Size.X.Offset)
	if scale <= 0 or card.Size.X.Offset <= 0 then
		scale = 1
	end
	local hidden = grid.AbsoluteCanvasSize.Y - grid.AbsoluteWindowSize.Y
	local gap = (
		card.AbsolutePosition.Y
		+ card.AbsoluteSize.Y
		- (holder.AbsolutePosition.Y + holder.AbsoluteSize.Y)
	) / scale
	if hidden > 1 and gap > GAP then
		error(
			string.format(
				"looksFill: the %s grid stops %.0f design px above its card's bottom with %.0f px of rows below",
				kind,
				gap,
				hidden
			)
		)
	end
end

local function many()
	local pets = {}
	local kinds = { "Solstice", "Ooze", "Lotus", "Clover", "Sprout", "Page" }
	for id = 1, 24 do
		table.insert(pets, { id = id, kind = kinds[(id - 1) % #kinds + 1], star = 1 })
	end
	return pets
end

local function looks(kind)
	h.hud(true)
	local CosmeticsViewRules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = {
		owned = { outfit = { "BowTie" }, theme = { "Mint" } },
		wear = { outfit = "BowTie", theme = "Mint" },
	}
	local tiles = {}
	for _, tab in CosmeticsViewRules.tabsNow(true) do
		tiles[tab.kind] = CosmeticsViewRules.tiles(tab.kind, wear, true)
	end
	h.UI.setCosmetics({ top = CosmeticsViewRules.top(true, 1, wear), tiles = tiles })
	h.UI.setPets(many(), {}, true)
	pcall(h.UI.open, "Pets")
	h.UIShim.advance(1.2)
	h.UI.open("Cosmetics")
	local window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
	window.showTab(kind)
	h.UIShim.advance(1.2)
	if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_looksFill") == true then
		check(kind)
	end
end

local scenes = {}
for _, kind in KINDS do
	table.insert(scenes, {
		"LooksFill" .. kind,
		function()
			looks(kind)
		end,
	})
end

return {
	scenes = scenes,
	close = function()
		h.UI.setPets({}, {}, true)
	end,
}
