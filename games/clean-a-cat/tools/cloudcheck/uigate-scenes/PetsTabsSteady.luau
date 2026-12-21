--!nocheck
-- PetsTabsSteady (issue 3706, switch petsFill): the Pets window with one pet, then its Looks tab tapped. With petsFill
-- the pets' row starts at the top and soft empty slots fill the rest of the list's view (no big empty middle). Fails (a
-- script error, which the gate counts) when the window's tab row moves sideways between the Pets and Looks tabs (the
-- bug hunt saw it jump from the middle to the left), or when the Pets tab shows no empty slot beside one pet.
local h = ...

local function shownIn(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		if up:IsA("ScreenGui") and not up.Enabled then
			return false
		end
		up = up.Parent
	end
	return true
end

local function rowOf()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Tabs"
			and piece:IsA("Frame")
			and shownIn(piece, gui)
			and piece:FindFirstChild("Cosmetics")
		then
			return piece
		end
	end
	return nil
end

local function pets()
	h.hud(true)
	h.UI.setCoins(4987)
	h.UI.setPets({
		{ id = 1, kind = "Midas", star = 1, slot = "player" },
	}, {}, false)
	local CosmeticsViewRules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = { owned = { outfit = { "BowTie" } }, wear = { outfit = "BowTie" } }
	local tiles = {}
	for _, tab in CosmeticsViewRules.tabsNow(true) do
		tiles[tab.kind] = CosmeticsViewRules.tabTiles(tab, wear, true, nil)
	end
	h.UI.setCosmetics({ top = CosmeticsViewRules.top(true, 5, wear), tiles = tiles })
	h.flag("petsFill", true)
	h.UI.open("Pets")
	h.UIShim.advance(0.6)
end

return {
	scenes = {
		{
			"PetsTabsSteadyPets",
			function()
				pets()
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local empty = 0
				for _, piece in gui:GetDescendants() do
					if piece.Name == "EmptySlot" and shownIn(piece, gui) then
						empty += 1
					end
				end
				if empty == 0 then
					error("petsFill: no empty slot beside the one pet")
				end
			end,
		},
		{
			"PetsTabsSteadyLooks",
			function()
				pets()
				local row = rowOf()
				if not row then
					return -- shipped switch sizes: Pets has no Looks tab beside it yet (the group tab is a dev switch)
				end
				local x1 = row.AbsolutePosition.X
				local tab = row:FindFirstChild("Cosmetics")
				h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
				h.UIShim.advance(0.6)
				local row2 = rowOf()
				local x2 = row2 and row2.AbsolutePosition.X
				if not x2 then
					error("petsFill: no tab row on the Pets or the Looks tab")
				end
				if math.abs(x1 - x2) > 1 then
					error(
						string.format(
							"petsFill: the tab row moved from x %.0f to %.0f on Looks",
							x1,
							x2
						)
					)
				end
			end,
		},
	},
}
