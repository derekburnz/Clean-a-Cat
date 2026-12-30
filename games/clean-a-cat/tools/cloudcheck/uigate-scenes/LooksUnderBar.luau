--!nocheck
-- LooksUnderBar (issue 3809, switch underBar; Derek 2026-12-21 on a PC: "sometimes when swapping to looks tab it brings
-- it too high overlapping buttons from roblox"). The Pets window, then its Looks tab and back, four times, read every
-- frame: fails (a script error, which the gate counts) when a card's top or its X stands above the room, under
-- Roblox's top bar. The gate never placed it there, so LooksUnderBarForced stands in for the device's stray pass: the
-- Looks card is moved 150 design px up by hand, and with underBar on it must come back under the bar. Group tabs are
-- dev switches: at the shipped switch sizes there is no Looks tab beside Pets, and the scene only checks Pets.
local h = ...

local function shownIn(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function tabOf(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Tabs"
			and piece:IsA("Frame")
			and shownIn(piece, gui)
			and piece:FindFirstChild(name)
		then
			return piece:FindFirstChild(name)
		end
	end
	return nil
end

local function run(scene, petCount, owned, forced)
	h.hud(true)
	h.UI.setCoins(4987)
	local list = {}
	for i = 1, petCount do
		table.insert(
			list,
			{ id = i, kind = "Midas", star = 1, slot = if i <= 3 then "player" else nil }
		)
	end
	h.UI.setPets(list, {}, false)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = if owned
		then { owned = { outfit = { "BowTie" } }, wear = { outfit = "BowTie" } }
		else { owned = {}, wear = {} }
	local tiles = {}
	for _, tab in Rules.tabsNow(true) do
		tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil)
	end
	h.UI.setCosmetics({ top = Rules.top(true, 5, wear), tiles = tiles })
	h.UI.open("Pets")
	h.UIShim.advance(0.6)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local root = gui.HUD.Root
	local worst = math.huge
	local log = {}
	local function check(label)
		for _, name in { "Pets", "Cosmetics" } do
			local layer = root:FindFirstChild(name)
			if layer and layer.Visible then
				local card = layer:FindFirstChild("Card", true)
				local close = card:FindFirstChild("Close")
				local top = card.AbsolutePosition.Y - layer.AbsolutePosition.Y
				-- the X, the corner badge and the band's tabs may stand out above the card
				for _, piece in card:GetDescendants() do
					if
						piece:IsA("GuiObject")
						and piece.Visible
						and (piece == close or piece.Name == "Badge" or piece.Parent.Name == "Tabs")
					then
						top = math.min(top, piece.AbsolutePosition.Y - layer.AbsolutePosition.Y)
					end
				end
				if top < worst then
					worst = top
					table.insert(log, string.format("%s %s top %.1f", label, name, top))
				end
			end
		end
	end
	if not tabOf("Cosmetics") then
		check("pets")
		if worst < -0.5 then
			error(string.format("%s: the Pets window stands %.1f px above the room", scene, -worst))
		end
		return
	end
	if forced then
		-- the device's stray pass, by hand: the Looks card left 150 design px higher than placed
		h.flag("underBar", true)
		h.UIShim.fire(h.UIShim.eventOf(tabOf("Cosmetics"), "Activated"))
		h.UIShim.advance(0.6)
		local layer = root:FindFirstChild("Cosmetics")
		local card = layer:FindFirstChild("Card", true)
		local at = card.Position
		card.Position = UDim2.new(at.X.Scale, at.X.Offset, at.Y.Scale, at.Y.Offset - 150)
		h.UIShim.advance(0.1)
		check("forced")
		if worst < -0.5 then
			error(
				string.format(
					"%s: the moved Looks card stayed %.1f px above the room",
					scene,
					-worst
				)
			)
		end
		return
	end
	for round = 1, 4 do
		for _, name in { "Cosmetics", "Pets" } do
			local tab = tabOf(name)
			if not tab then
				error(scene .. ": no tab " .. name)
			end
			h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
			for step = 1, 20 do
				h.UIShim.advance(1 / 60)
				check(string.format("r%d %s f%d", round, name, step))
			end
			h.UIShim.advance(0.4)
			check(string.format("r%d %s settled", round, name))
		end
	end
	if worst < -0.5 then
		error(
			string.format(
				"%s: a card stood %.1f px above the room (%s)",
				scene,
				-worst,
				table.concat(log, "; ")
			)
		)
	end
end

return {
	scenes = {
		{
			"LooksUnderBarFew",
			function()
				run("LooksUnderBarFew", 1, false)
			end,
		},
		{
			"LooksUnderBarMany",
			function()
				run("LooksUnderBarMany", 40, true)
			end,
		},
		{
			"LooksUnderBarForced",
			function()
				run("LooksUnderBarForced", 1, false, true)
			end,
		},
	},
}
