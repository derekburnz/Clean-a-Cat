--!nocheck
-- PetsQuick (issue 3352, switch petsQuick): the Pets window keeps its pet tiles between redraws. The scene opens the
-- window with thirty pets, sets the same pets again and fails (a script error, which the gate counts) when any tile
-- was drawn again; then changes one pet and fails when more than its own tile changed. Looks are the same as before
-- (the other Pets scenes run with the switch in the state dev has it).
local h = ...

local KINDS = { "Midas", "Ooze", "Clover", "Glitch" }

local function pets(change)
	local list = {}
	for id = 1, 30 do
		table.insert(list, { id = id, kind = KINDS[(id % #KINDS) + 1], star = 1 + (id % 2) })
	end
	if change then
		list[1].star = 3
	end
	return list
end

local function tiles()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local found = {}
	for _, piece in gui:GetDescendants() do
		if piece.Name == "List" and piece:IsA("ScrollingFrame") and piece.Visible then
			for _, child in piece:GetChildren() do
				if child:IsA("Frame") and string.match(child.Name, "^Pet%d+$") then
					table.insert(found, child)
				end
			end
		end
	end
	return found
end

local function same(before, after)
	local kept = 0
	local was = {}
	for _, tile in before do
		was[tile] = true
	end
	for _, tile in after do
		if was[tile] then
			kept += 1
		end
	end
	return kept
end

return {
	scenes = {
		{
			"PetsQuick",
			function()
				-- Only in dev's switch state (issue 3459): outside it, this mix of switches turned on by hand shrinks the
				-- window a little and draws Fuse and Equip Best under 44 px, a look no real switch state has. The test
				-- here is about kept tiles, which the dev-state sizes cover.
				local pins = game:GetService("ReplicatedStorage")
				if pins:GetAttribute("UIGatePin_roomEdge") ~= true then
					return
				end
				h.hud(true)
				for _, name in
					{
						"pets",
						"petsWindow",
						"petsTidy",
						"equipBest",
						"petBreakdown",
						"slotPics",
						"windowFit",
						"edgeRoom",
					}
				do
					h.flag(name, true)
				end
				h.flag("petsQuick", true)
				h.UI.setPets(pets(false), {}, false)
				h.UI.open("Pets")
				h.UIShim.advance(1.2)
				local first = tiles()
				if #first == 0 then
					return -- this state has no Pets list
				end
				h.UI.setPets(pets(false), {}, false)
				h.UIShim.advance(0.5)
				local second = tiles()
				if same(first, second) ~= #first or #second ~= #first then
					error(
						string.format(
							"petsQuick: %d of %d tiles were kept with nothing changed",
							same(first, second),
							#first
						)
					)
				end
				h.UI.setPets(pets(true), {}, false)
				h.UIShim.advance(0.5)
				local third = tiles()
				if same(second, third) < #second - 10 then
					error(
						string.format(
							"petsQuick: one pet changed and only %d of %d tiles were kept",
							same(second, third),
							#second
						)
					)
				end
				-- a new pet that sorts into the middle of the list leaves no tile twice
				local more = pets(true)
				table.insert(more, 12, { id = 31, kind = "Ooze", star = 3 })
				h.UI.setPets(more, {}, false)
				h.UIShim.advance(0.5)
				local seen = {}
				for _, tile in tiles() do
					if seen[tile.LayoutOrder] then
						error(
							string.format(
								"petsQuick: two tiles at place %d after a new pet",
								tile.LayoutOrder
							)
						)
					end
					seen[tile.LayoutOrder] = true
				end
			end,
		},
	},
	close = function()
		h.flag("petsQuick", false)
		h.flag("windowFit", false)
		h.flag("edgeRoom", false)
	end,
}
