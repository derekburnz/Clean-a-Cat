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
--
-- (issue 4053, switch petStacks; left open by issue 3895: "a one buff pet in a row with a Legendary still has blank
-- space under it") With that switch on as well every tile is as tall as its own pet and the next pet moves up under
-- it, so the tiles stand in columns:
--   PetsStacks: a Legendary Blaze beside four Commons, the report itself.
--   PetsStacksMixed: the eleven pets of PetsRows.
--   PetsStacksFew: two pets: each column's empty slots take the list's view down to its foot.
--   PetsStacksMany: thirty-two pets: the list scrolls, and at its end no column stops far over the others.
--   PetsStacksBack: the switch goes off and on again with the window open: rows, then columns again.
-- Each fails when, on a screen that is not short, ANY tile has more than 24 design px of blank under its lowest
-- piece, a tile does not stand right under the one above it (it lies on it, or a hole wider than the tiles' gap is
-- between them), a tile and an empty slot overlap, or a piece runs out of the list. Dev's switch state has the
-- switch on, so there the PetsRows scenes are held to these rules too.
--
-- (issue 4146, switch petEven; Derek 2026-12-23, with a picture of the Pets window on a PC: "pets are weird size
-- frames when in menu make them all same size of box") With that switch on, on a screen that is not short, every box
-- of the list has one size, filled or empty, in level rows, and it takes the place of the rows and columns above:
--   PetsEven: a Legendary Blaze beside two Commons, tiles that need different heights.
--   PetsEvenFew: his picture, two pets: the empty boxes are the pets' size and the rows end at the list's foot.
--   PetsEvenMixed: the eleven pets of PetsRows: the list scrolls.
--   PetsEvenBack: the switch goes off and on again with the window open.
-- Each fails when two boxes differ in width or height (tile or empty), a box is not in a level row right under the
-- row above, a tile's lines run past its foot, two boxes overlap or a box runs out of the list; and, where the pets'
-- rows fit the list, when a band taller than 24 design px is left under the last row. Dev's switch state has the
-- switch on, so there every scene of this file is held to these rules.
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

-- (petStacks) whether the tiles stand in columns of their own heights here: a scene asked for the switch, or dev's
-- switch state has it pinned on
local STACKS = "petStacks"
local stacksAsked = false
local function stacked()
	return stacksAsked
		or game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_" .. STACKS) == true
end

-- (petEven) whether every box has one size here: a scene asked for the switch, or dev's switch state has it pinned
local EVEN = "petEven"
local evenAsked = false
local function even()
	return evenAsked
		or game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_" .. EVEN) == true
end

-- `without`: switches of the chain this scene leaves off. `stacks`: with petStacks on as well. `evenly`: with
-- petEven on as well.
local function open(pets, without, stacks, evenly)
	h.hud(true)
	stacksAsked = stacks == true
	evenAsked = evenly == true
	if not devState() then
		for _, name in CHAIN do
			h.flag(name, not (without and without[name]))
		end
		h.flag(STACKS, stacksAsked)
		h.flag(EVEN, evenAsked)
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

-- the empty slots: in the list's view, beside or under the tiles, never over one
local function checkSlots(what, list, tiles, slots)
	local left, right = list.AbsolutePosition.X, list.AbsolutePosition.X + list.AbsoluteSize.X
	local tilesFoot = 0
	for _, tile in tiles do
		tilesFoot = math.max(tilesFoot, foot(tile))
	end
	for _, slot in slots do
		if
			foot(slot) > foot(list) + 1
			and list.CanvasPosition.Y == 0
			and tilesFoot <= foot(list)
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
end

-- (petStacks) The tiles in columns of their own heights: no tile with a blank band under its lowest piece, each one
-- right under the tile above it. Returns the columns, left to right, each with its tiles from the top and its empty
-- slots.
local function checkStacks(what, list, tiles, slots, scale)
	local left, right = list.AbsolutePosition.X, list.AbsolutePosition.X + list.AbsoluteSize.X
	local byX, xs = {}, {}
	for _, tile in tiles do
		if
			tile.AbsolutePosition.X < left - 1
			or tile.AbsolutePosition.X + tile.AbsoluteSize.X > right + 1
		then
			error(`petStacks: {what}: {tile.Name} runs out of the list sideways`, 0)
		end
		local low = lowest(tile)
		if low > foot(tile) + 1 then
			error(
				string.format(
					"petStacks: %s: %s's lines run %.1f px past the foot of its tile",
					what,
					tile.Name,
					low - foot(tile)
				),
				0
			)
		end
		if foot(tile) - low > 24 * scale then
			error(
				string.format(
					"petStacks: %s: %s has a blank area of %.0f px under its lowest piece (a tile %.0f px tall)",
					what,
					tile.Name,
					foot(tile) - low,
					tile.AbsoluteSize.Y
				),
				0
			)
		end
		local x = math.floor(tile.AbsolutePosition.X + 0.5)
		if byX[x] == nil then
			byX[x] = { x = x, tiles = {}, slots = {} }
			table.insert(xs, x)
		end
		table.insert(byX[x].tiles, tile)
	end
	table.sort(xs)
	-- the tiles' gap, read off two columns side by side
	local gap = if #xs > 1 then xs[2] - xs[1] - tiles[1].AbsoluteSize.X else nil
	local columns = {}
	for _, x in xs do
		local column = byX[x]
		table.insert(columns, column)
		table.sort(column.tiles, function(a, b)
			return a.AbsolutePosition.Y < b.AbsolutePosition.Y
		end)
		for index = 2, #column.tiles do
			local over, under = column.tiles[index - 1], column.tiles[index]
			local apart = under.AbsolutePosition.Y - foot(over)
			if apart < 2 then
				error(`petStacks: {what}: {under.Name} starts inside {over.Name}`, 0)
			end
			if gap and apart > gap + 1.5 then
				error(
					string.format(
						"petStacks: %s: a hole of %.0f px between %s and %s under it (the tiles' gap is %.0f px)",
						what,
						apart,
						over.Name,
						under.Name,
						gap
					),
					0
				)
			end
		end
	end
	checkSlots(what, list, tiles, slots)
	for _, slot in slots do
		local x = math.floor(slot.AbsolutePosition.X + 0.5)
		local near = nil
		for _, column in columns do
			if math.abs(column.x - x) <= 1 then
				near = column
			end
		end
		if near == nil then
			near = { x = x, tiles = {}, slots = {} }
			table.insert(columns, near)
		end
		table.insert(near.slots, slot)
	end
	for a = 1, #slots do
		for b = a + 1, #slots do
			local one, two = slots[a], slots[b]
			local apart = math.abs(one.AbsolutePosition.X - two.AbsolutePosition.X) > 1
				or one.AbsolutePosition.Y >= foot(two) - 1
				or two.AbsolutePosition.Y >= foot(one) - 1
			if not apart then
				error(`petStacks: {what}: two empty slots lie on each other`, 0)
			end
		end
	end
	return columns
end

-- the lowest piece of a column: its last tile or its last empty slot
local function columnFoot(column)
	local low = 0
	for _, piece in column.tiles do
		low = math.max(low, foot(piece))
	end
	for _, piece in column.slots do
		low = math.max(low, foot(piece))
	end
	return low
end

-- (petEven) Every box one size, filled or empty, in level rows, each row right under the one above; where the pets'
-- rows fit the list, the last row ends at its foot.
local function checkEven(what, list, tiles, slots, scale)
	local boxes = {}
	for _, tile in tiles do
		table.insert(boxes, tile)
		local low = lowest(tile)
		if low > foot(tile) + 1 then
			error(
				string.format(
					"petEven: %s: %s's lines run %.1f px past the foot of its box",
					what,
					tile.Name,
					low - foot(tile)
				),
				0
			)
		end
	end
	for _, slot in slots do
		table.insert(boxes, slot)
	end
	local first = boxes[1]
	local left, right = list.AbsolutePosition.X, list.AbsolutePosition.X + list.AbsoluteSize.X
	for _, box in boxes do
		if
			math.abs(box.AbsoluteSize.Y - first.AbsoluteSize.Y) > 0.5
			or math.abs(box.AbsoluteSize.X - first.AbsoluteSize.X) > 0.5
		then
			error(
				string.format(
					"petEven: %s: the boxes differ in size: %s is %.0f x %.0f px and %s is %.0f x %.0f px",
					what,
					first.Name,
					first.AbsoluteSize.X,
					first.AbsoluteSize.Y,
					box.Name,
					box.AbsoluteSize.X,
					box.AbsoluteSize.Y
				),
				0
			)
		end
		if
			box.AbsolutePosition.X < left - 1
			or box.AbsolutePosition.X + box.AbsoluteSize.X > right + 1
		then
			error(`petEven: {what}: {box.Name} runs out of the list sideways`, 0)
		end
	end
	-- level rows: every box's top is a whole number of rows under the first one's
	local step = nil
	for _, box in boxes do
		local down = box.AbsolutePosition.Y - first.AbsolutePosition.Y
		if down > 1 and (step == nil or down < step) then
			step = down
		end
	end
	local lowestBox = 0
	for _, box in boxes do
		lowestBox = math.max(lowestBox, foot(box))
		local down = box.AbsolutePosition.Y - first.AbsolutePosition.Y
		local rowsDown = if step then math.floor(down / step + 0.5) else 0
		if down < -1 or math.abs(down - rowsDown * (step or 0)) > 1.5 then
			error(
				string.format(
					"petEven: %s: %s is not in a level row (%.1f px under the first box, rows are %.1f px apart)",
					what,
					box.Name,
					down,
					step or 0
				),
				0
			)
		end
	end
	if step then
		local between = step - first.AbsoluteSize.Y
		if between < 2 or between > 24 * scale then
			error(
				string.format(
					"petEven: %s: %.1f px between a row and the one under it (boxes %.0f px tall)",
					what,
					between,
					first.AbsoluteSize.Y
				),
				0
			)
		end
	end
	for a = 1, #boxes do
		for b = a + 1, #boxes do
			local one, two = boxes[a], boxes[b]
			if
				math.abs(one.AbsolutePosition.X - two.AbsolutePosition.X) < 1
				and math.abs(one.AbsolutePosition.Y - two.AbsolutePosition.Y) < 1
			then
				error(`petEven: {what}: {one.Name} and {two.Name} stand in one place`, 0)
			end
		end
	end
	local tilesFoot = 0
	for _, tile in tiles do
		tilesFoot = math.max(tilesFoot, foot(tile))
	end
	if list.CanvasPosition.Y == 0 and tilesFoot <= foot(list) + 1 then
		if lowestBox > foot(list) + 1 then
			error(`petEven: {what}: a box runs under the list's view`, 0)
		end
		local band = foot(list) - lowestBox
		if band > 24 * scale then
			error(
				string.format(
					"petEven: %s: a blank band of %.0f px under the last row of boxes",
					what,
					band
				),
				0
			)
		end
	end
end

-- Returns the rows and the empty slots; with petStacks on (not on a short screen) nil, the empty slots and the
-- columns; with petEven on (not on a short screen) nil, the empty slots and nil.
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
	if even() then
		checkEven(what, list, tiles, slots, scale)
		return nil, slots, nil
	end
	if stacked() then
		return nil, slots, checkStacks(what, list, tiles, slots, scale)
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
	checkSlots(what, list, tiles, slots)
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
						if
							child:IsA("GuiObject")
							and child.Visible
							and child.Name == "EmptySlot"
						then
							low = math.max(low, foot(child))
						end
					end
					return low
				end
				local own = list.Size
				local first = slotsFoot() - foot(list)
				for _, off in { 16, 120, -9, 0 } do
					list.Size =
						UDim2.new(own.X.Scale, own.X.Offset, own.Y.Scale, own.Y.Offset - off)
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
		{
			"PetsStacks",
			function()
				-- the report: one buff pets (Commons) in a row with a Legendary
				local list = open({
					{ id = 1, kind = "Blaze", star = 1 },
					{ id = 2, kind = "Ghost", star = 1 },
					{ id = 3, kind = "Ghost", star = 1 },
					{ id = 4, kind = "Clover", star = 1 },
					{ id = 5, kind = "Clover", star = 1 },
				}, nil, true)
				if list == nil then
					return
				end
				local _, _, columns = check("a Legendary and four Commons", list)
				if columns == nil then
					return -- a short screen keeps its grid
				end
				local short, tall = math.huge, 0
				for _, column in columns do
					for _, tile in column.tiles do
						short = math.min(short, tile.AbsoluteSize.Y)
						tall = math.max(tall, tile.AbsoluteSize.Y)
					end
				end
				if tall - short < 24 then
					error(
						"petStacks: a Legendary and four Commons: every tile is one height, the scene checks nothing",
						0
					)
				end
			end,
		},
		{
			"PetsStacksMixed",
			function()
				local list = open(mixed(), nil, true)
				if list == nil then
					return
				end
				check("eleven pets", list)
			end,
		},
		{
			"PetsStacksFew",
			function()
				local list = open({
					{ id = 1, kind = "Icicle", star = 1, slot = "player" },
					{ id = 2, kind = "Ghost", star = 1 },
				}, nil, true)
				if list == nil then
					return
				end
				local _, _, columns = check("two pets", list)
				if columns == nil then
					return
				end
				-- room under every column: its empty slots take it, down to the list's foot
				local scale = Kit.screenScale()
				for index, column in columns do
					local band = foot(list) - columnFoot(column)
					if band > 110 * scale then
						error(
							string.format(
								"petStacks: two pets: a blank band of %.0f px under column %d's tiles and empty slots",
								band,
								index
							),
							0
						)
					end
				end
			end,
		},
		{
			"PetsStacksMany",
			function()
				local pets = mixed()
				for id = 30, 50 do
					table.insert(pets, { id = id, kind = MANY[(id % #MANY) + 1], star = 1 })
				end
				local list = open(pets, nil, true)
				if list == nil then
					return
				end
				local _, _, columns = check("thirty-two pets", list)
				if columns == nil then
					return
				end
				-- at the end of the scroll the tallest column is whole in view, and no other column stops far over it:
				-- an empty slot takes a column's foot from three tenths of a slot's room (PetRowsRules.LEAST)
				list.CanvasPosition = Vector2.new(0, 1e6)
				h.UIShim.advance(0.2)
				local scale = Kit.screenScale()
				local low, least = 0, math.huge
				for _, column in columns do
					low = math.max(low, columnFoot(column))
					for _, tile in column.tiles do
						least = math.min(least, tile.AbsoluteSize.Y)
					end
				end
				local gap = foot(list) - low
				if gap < 0 or gap > 12 then
					error(
						string.format(
							"petStacks: thirty-two pets: at the end of the scroll the tallest column ends %.1f px from the list's foot",
							gap
						),
						0
					)
				end
				for index, column in columns do
					local band = low - columnFoot(column)
					if band > 0.3 * least + 16 * scale then
						error(
							string.format(
								"petStacks: thirty-two pets: column %d ends %.0f px over the tallest column's foot (the shortest tile is %.0f px)",
								index,
								band,
								least
							),
							0
						)
					end
				end
			end,
		},
		{
			"PetsStacksBack",
			function()
				local pets = mixed()
				local list = open(pets, nil, true)
				if list == nil then
					return
				end
				check("eleven pets", list)
				if devState() then
					return -- dev's switch state keeps the switch on
				end
				-- the switch goes off with the window open: rows of one height each again
				stacksAsked = false
				h.flag(STACKS, false)
				h.UI.setPets(pets, { Jo = true }, false)
				h.UIShim.advance(1.2)
				check("eleven pets with the switch off again", list)
				-- and on again: the kept tiles move back into their columns
				stacksAsked = true
				h.flag(STACKS, true)
				h.UI.setPets(pets, { Jo = true }, false)
				h.UIShim.advance(1.2)
				check("eleven pets with the switch on again", list)
			end,
		},
		{
			"PetsEven",
			function()
				-- tiles that need different heights: a Legendary's lines beside two Commons'
				local list = open({
					{ id = 1, kind = "Blaze", star = 1, slot = "player" },
					{ id = 2, kind = "Ghost", star = 1 },
					{ id = 3, kind = "Clover", star = 1 },
				}, nil, false, true)
				if list == nil then
					return
				end
				check("a Legendary and two Commons", list)
				local scale, short = Kit.screenScale()
				if short then
					return -- a phone keeps its grid
				end
				local high, low = 0, math.huge
				for _, child in list:GetChildren() do
					if child:IsA("GuiObject") and string.match(child.Name, "^Pet%d+$") then
						local used = lowest(child) - child.AbsolutePosition.Y
						high, low = math.max(high, used), math.min(low, used)
					end
				end
				if high - low < 24 * scale then
					error(
						"petEven: a Legendary and two Commons: every pet needs one height, the scene checks nothing",
						0
					)
				end
			end,
		},
		{
			"PetsEvenFew",
			function()
				-- Derek's picture: two pets, one with a line more than the other, and four empty boxes
				local list = open({
					{ id = 1, kind = "Icicle", star = 1, slot = "player" },
					{ id = 2, kind = "Ghost", star = 1, slot = "Jo" },
				}, nil, false, true)
				if list == nil then
					return
				end
				local _, slots = check("two pets", list)
				local _, short = Kit.screenScale()
				if not short and (slots == nil or #slots == 0) then
					error("petEven: two pets: no empty box was drawn, the scene checks nothing", 0)
				end
			end,
		},
		{
			"PetsEvenMixed",
			function()
				local list = open(mixed(), nil, false, true)
				if list == nil then
					return
				end
				check("eleven pets", list)
				list.CanvasPosition = Vector2.new(0, 1e6)
				h.UIShim.advance(0.2)
				check("eleven pets at the end of the scroll", list)
			end,
		},
		{
			"PetsEvenBack",
			function()
				local pets = mixed()
				local list = open(pets, nil, true, true)
				if list == nil then
					return
				end
				check("eleven pets", list)
				if devState() then
					return -- dev's switch state keeps the switch on
				end
				-- the switch goes off with the window open: the columns of petStacks again
				evenAsked = false
				h.flag(EVEN, false)
				h.UI.setPets(pets, { Jo = true }, false)
				h.UIShim.advance(1.2)
				check("eleven pets with the switch off again", list)
				-- and on again: the kept tiles go back to one size
				evenAsked = true
				h.flag(EVEN, true)
				h.UI.setPets(pets, { Jo = true }, false)
				h.UIShim.advance(1.2)
				check("eleven pets with the switch on again", list)
			end,
		},
	},
	close = function()
		stacksAsked = false
		evenAsked = false
		if not devState() then
			h.flag(EVEN, false)
		end
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		tidy()
	end,
}
