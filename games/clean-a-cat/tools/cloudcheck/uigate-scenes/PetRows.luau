--!nocheck
-- PetRows (issue 3895, switch petRows; the bug run of 2026-12-22 on a tablet and a PC: "Big empty gaps on large
-- screens: Pets cards"): the Pets window with pets of one to five lines (a Legendary Blaze, an Epic Dragon, Rares,
-- Uncommons and Commons, petTrim on) and three Clover that can fuse.
--   PetsRows: eleven pets. On a tablet or a PC each row of tiles is as tall as its own tallest pet.
--   PetsRowsFew: two pets: one row, and the empty slots under it take the list's view down to its foot.
--   PetsRowsMany: thirty-two pets: the list scrolls and its last row ends at the canvas's end.
--   PetsRowsFollow: two pets, and the list made shorter and taller after the window drew it, as the window's
--     placement does: the empty rows still end at the list's foot. Outside dev's switch state only, with the
--     window's fill (tabFill, roomFill) off: a list's height changed by hand sets that loop off, and the room it
--     then kept on the card changed the next file's Pets scene (PetsSlotsFillPop at desktop).
-- Each fails (a script error, which the gate counts) when, on a screen that is not short, a row's tiles differ in top
-- or height, a row has more than 24 design px of blank under the lowest piece of EVERY one of its tiles (the blank
-- area of the finding: a row as tall as some other row's pet), two rows or a tile and an empty slot overlap, or a
-- piece runs out of the list. On a short screen (a phone) the tiles must all be one height, as before. A size or
-- switch state with no Pets window is left out.
local h = ...

-- outside dev's switch state: the window's own switches and the placement chain, as dev has them
local CHAIN = {
	"hudQuick",
	"springUi",
	"windowFit",
	"windowClear",
	"windowCentre",
	"coinBand",
	"tabRowStill",
	"tabRowWide",
	"tabRowCalm",
	"tabRowFirst",
	"tabFrame",
	"tabFrameFirst",
	"windowBig",
	"windowRoom",
	"windowSteady",
	"tabRoom",
	"underBar",
	"tallTuck",
	"groupRoom",
	"tabFill",
	"roomFill",
	"fillNoLift",
	"menuEdgeFit",
	"roomEdge",
	"pets",
	"petsWindow",
	"petsTidy",
	"petSingles",
	"equipBest",
	"bestAlways",
	"petBreakdown",
	"petOneLine",
	"petPerks",
	"bigSteps",
	"rarityLadder",
	"petTrim",
	"slotPics",
	"petsRead",
	"petFit",
	"petsRoomy",
	"petsFill",
	"petsQuick",
	"crateMenu",
	"crateBuyRow",
	"fuseShow",
	"fuseSoft",
	"fuseAll",
	"petTileClear",
	"slotsFill",
	"petRows",
}

local MIX = { "Blaze", "Dragon", "Angler", "Nebula", "Ooze", "Glitch", "Ghost" }
local MANY = { "Ghost", "Ooze", "Angler", "Glitch", "Nebula", "Dragon" }

local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")

-- the open Pets window's pets list, or nil
local function listOf()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Pets" and piece:IsA("GuiObject") and piece.Visible then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			local columns = card and card:FindFirstChild("Columns", true)
			local own = columns and columns:FindFirstChild("Own")
			local list = own and own:FindFirstChild("List")
			if list and list.Visible then
				return list
			end
		end
	end
	return nil
end

-- dev's switch state (every switch pinned on), where a scene's own switches do nothing
local function devState()
	return game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_windowRoom") == true
end

-- `without`: switches of the chain this scene leaves off
local function open(pets, without)
	h.hud(true)
	if not devState() then
		for _, name in CHAIN do
			h.flag(name, not (without and without[name]))
		end
	end
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	h.UI.setPets(pets, { Jo = true }, false)
	h.UI.setPetCrates("normal", 2)
	h.UI.open("Pets")
	h.UIShim.advance(1.2)
	return listOf()
end

local function foot(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

-- the lowest thing a tile shows: its last line of words, its picture or its Fuse button
local function lowest(tile)
	local low = tile.AbsolutePosition.Y
	for _, piece in tile:GetDescendants() do
		if piece:IsA("GuiObject") and piece.Visible and piece.AbsoluteSize.Y > 0 then
			local counts = (piece:IsA("TextLabel") and piece.Text ~= "")
				or piece.Name == "Pic"
				or piece.Name == "Fuse"
			if counts then
				low = math.max(low, foot(piece))
			end
		end
	end
	return low
end

local function check(what, list)
	local tiles, slots = {}, {}
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") and child.Visible then
			if string.match(child.Name, "^Pet%d+$") then
				table.insert(tiles, child)
			elseif child.Name == "EmptySlot" then
				table.insert(slots, child)
			end
		end
	end
	if #tiles == 0 then
		error(`petRows: {what}: the list drew no pet tile, the scene checks nothing`, 0)
	end
	table.sort(tiles, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	local scale, short = Kit.screenScale()
	if short then
		-- a phone keeps its grid: one height for every tile
		for _, tile in tiles do
			if math.abs(tile.AbsoluteSize.Y - tiles[1].AbsoluteSize.Y) > 0.5 then
				error(
					string.format(
						"petRows: %s: on a short screen the tiles differ in height (%.1f and %.1f px)",
						what,
						tiles[1].AbsoluteSize.Y,
						tile.AbsoluteSize.Y
					),
					0
				)
			end
		end
		return
	end
	-- the rows, by their tiles' tops
	local rows = {}
	for _, tile in tiles do
		local row = rows[#rows]
		if row == nil or math.abs(tile.AbsolutePosition.Y - row.top) > 1 then
			row = { top = tile.AbsolutePosition.Y, tiles = {} }
			table.insert(rows, row)
		end
		table.insert(row.tiles, tile)
	end
	local left, right = list.AbsolutePosition.X, list.AbsolutePosition.X + list.AbsoluteSize.X
	for index, row in rows do
		local blank = math.huge
		for _, tile in row.tiles do
			if math.abs(tile.AbsoluteSize.Y - row.tiles[1].AbsoluteSize.Y) > 0.5 then
				error(`petRows: {what}: the tiles of row {index} differ in height`, 0)
			end
			if
				tile.AbsolutePosition.X < left - 1
				or tile.AbsolutePosition.X + tile.AbsoluteSize.X > right + 1
			then
				error(`petRows: {what}: {tile.Name} runs out of the list sideways`, 0)
			end
			local low = lowest(tile)
			if low > foot(tile) + 1 then
				error(
					string.format(
						"petRows: %s: %s's lines run %.1f px past the foot of its tile",
						what,
						tile.Name,
						low - foot(tile)
					),
					0
				)
			end
			blank = math.min(blank, foot(tile) - low)
		end
		if blank > 24 * scale then
			error(
				string.format(
					"petRows: %s: row %d has a blank area of %.0f px under every one of its %d tiles (tiles %.0f px tall)",
					what,
					index,
					blank,
					#row.tiles,
					row.tiles[1].AbsoluteSize.Y
				),
				0
			)
		end
		local nextRow = rows[index + 1]
		if nextRow and nextRow.top < foot(row.tiles[1]) + 2 then
			error(`petRows: {what}: row {index + 1} starts inside row {index}`, 0)
		end
	end
	-- the empty slots: in the list's view, beside or under the tiles, never over one
	local last = rows[#rows]
	for _, slot in slots do
		if
			foot(slot) > foot(list) + 1
			and list.CanvasPosition.Y == 0
			and foot(last.tiles[1]) <= foot(list)
		then
			error(`petRows: {what}: an empty slot runs under the list's view`, 0)
		end
		if
			slot.AbsolutePosition.X < left - 1
			or slot.AbsolutePosition.X + slot.AbsoluteSize.X > right + 1
		then
			error(`petRows: {what}: an empty slot runs out of the list sideways`, 0)
		end
		for _, tile in tiles do
			local apart = slot.AbsolutePosition.X
					>= tile.AbsolutePosition.X + tile.AbsoluteSize.X - 1
				or tile.AbsolutePosition.X >= slot.AbsolutePosition.X + slot.AbsoluteSize.X - 1
				or slot.AbsolutePosition.Y >= foot(tile) - 1
				or tile.AbsolutePosition.Y >= foot(slot) - 1
			if not apart then
				error(`petRows: {what}: an empty slot lies over {tile.Name}`, 0)
			end
		end
	end
	return rows, slots
end

local function mixed()
	local pets = { { id = 1, kind = "Icicle", star = 1, slot = "player" } }
	for index, kind in MIX do
		table.insert(pets, { id = 1 + index, kind = kind, star = 1 })
	end
	for id = 20, 22 do
		table.insert(pets, { id = id, kind = "Clover", star = 1 })
	end
	return pets
end

-- Every scene of the gate shares one client, and these scenes open Pets under windowFit and tabFrame: the window's
-- card keeps the frame height it was given after the switches go back off, and a list keeps the place it was
-- scrolled to. A later Pets scene without those switches then drew its card too tall for the room and shrank
-- (PetTileClear at ipadmini: buttons 42.7 px, issue 3895). So the file hands the window back as it found it: the
-- card at its own height, the lists at their top, nothing remembered.
local function tidy()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Pets" and piece:IsA("GuiObject") then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			if card and card:IsA("GuiObject") then
				card.Size = UDim2.fromOffset(card.Size.X.Offset, 0)
				for _, list in card:GetDescendants() do
					if list:IsA("ScrollingFrame") then
						list.CanvasPosition = Vector2.zero
					end
				end
			end
		end
	end
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
end

return {
	scenes = {
		{
			"PetsRows",
			function()
				local list = open(mixed())
				if list == nil then
					return
				end
				local rows = check("eleven pets", list)
				local _, short = Kit.screenScale()
				if rows and not short then
					-- the finding itself: the rows are not all one height here
					local same = true
					for _, row in rows do
						same = same
							and math.abs(
									row.tiles[1].AbsoluteSize.Y - rows[1].tiles[1].AbsoluteSize.Y
								)
								< 0.5
					end
					if same and #rows > 1 then
						error(
							"petRows: eleven pets: every row is one height, the scene checks nothing",
							0
						)
					end
				end
			end,
		},
		{
			"PetsRowsFew",
			function()
				local list = open({
					{ id = 1, kind = "Icicle", star = 1, slot = "player" },
					{ id = 2, kind = "Ghost", star = 1 },
				})
				if list == nil then
					return
				end
				local rows, slots = check("two pets", list)
				local scale, short = Kit.screenScale()
				if rows and not short then
					-- one row of pets and room under it: the empty slots take it, down to the list's foot
					local low = foot(rows[#rows].tiles[1])
					for _, slot in slots do
						low = math.max(low, foot(slot))
					end
					local band = foot(list) - low
					if band > 110 * scale then
						error(
							string.format(
								"petRows: two pets: a blank band of %.0f px under the last row of tiles and empty slots",
								band
							),
							0
						)
					end
				end
			end,
		},
		{
			"PetsRowsFollow",
			function()
				local list = open({
					{ id = 1, kind = "Icicle", star = 1, slot = "player" },
					{ id = 2, kind = "Ghost", star = 1 },
				}, { tabFill = true, roomFill = true })
				if list == nil then
					return
				end
				local rows = check("two pets", list)
				local scale, short = Kit.screenScale()
				if rows == nil or short or devState() then
					return
				end
				-- The window's placement trims or grows the list after the Pets window drew it. Seen at the tablet dev
				-- sizes when Pets opened after scenes that left the tab group a taller frame: the last empty row ran
				-- 7 px under the list's view. The same by hand: 16 px off, a good part of a row off, a little
				-- more room, then the list as it was.
				local function slotsFoot()
					local low = 0
					for _, child in list:GetChildren() do
						if child:IsA("GuiObject") and child.Visible and child.Name == "EmptySlot" then
							low = math.max(low, foot(child))
						end
					end
					return low
				end
				local own = list.Size
				local first = slotsFoot() - foot(list)
				for _, off in { 16, 120, -9, 0 } do
					list.Size = UDim2.new(own.X.Scale, own.X.Offset, own.Y.Scale, own.Y.Offset - off)
					h.UIShim.advance(0.2)
					local what = string.format("two pets, the list %d px shorter", off)
					local now = check(what, list)
					if now == nil then
						return
					end
					local low = math.max(foot(now[#now].tiles[1]), slotsFoot())
					local band = foot(list) - low
					if band > 110 * scale then
						error(
							string.format(
								"petRows: %s: a blank band of %.0f px under the last row of tiles and empty slots",
								what,
								band
							),
							0
						)
					end
				end
				local last = slotsFoot() - foot(list)
				if math.abs(last - first) > 1 then
					error(
						string.format(
							"petRows: two pets: with the list as it was again the empty slots end %.1f px from its foot, not %.1f px",
							last,
							first
						),
						0
					)
				end
			end,
		},
		{
			"PetsRowsMany",
			function()
				local pets = mixed()
				for id = 30, 50 do
					table.insert(pets, { id = id, kind = MANY[(id % #MANY) + 1], star = 1 })
				end
				local list = open(pets)
				if list == nil then
					return
				end
				check("thirty-two pets", list)
				local _, short = Kit.screenScale()
				if short then
					return
				end
				-- at the end of the scroll the last row is whole in view, its outline inside the list
				list.CanvasPosition = Vector2.new(0, 1e6)
				h.UIShim.advance(0.2)
				local lastFoot = 0
				for _, child in list:GetChildren() do
					if child:IsA("GuiObject") and string.match(child.Name, "^Pet%d+$") then
						lastFoot = math.max(lastFoot, foot(child))
					end
				end
				local gap = foot(list) - lastFoot
				if gap < 0 or gap > 12 then
					error(
						string.format(
							"petRows: thirty-two pets: at the end of the scroll the last row ends %.1f px from the list's foot",
							gap
						),
						0
					)
				end
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		tidy()
	end,
}
