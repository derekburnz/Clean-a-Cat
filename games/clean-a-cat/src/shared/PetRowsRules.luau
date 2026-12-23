--!strict
-- PetRowsRules (issue 3895, switch petRows; the bug run of 2026-12-22 on a tablet and a PC: "Big empty gaps on large
-- screens: Pets cards"): the Pets window's tiles stood in a grid, every tile as tall as the pet with the most perk
-- lines plus the Fuse button's row, so a Common with one line had a blank area as tall as a Legendary's four other
-- lines under it. With the switch on, on a tablet or a PC, each ROW of tiles is as tall as its own tallest pet. Pure,
-- so tests/specs/PetRowsRules.spec.luau covers it; UI/PetsWindow places the tiles.
local PetRowsRules = {}

PetRowsRules.FLAG = "petRows"

-- One row of tiles: its first and last tile (from 1), its top in px under the list's own top, and its height.
export type Row = { from: number, to: number, top: number, height: number }

-- The rows of a list `cols` tiles wide whose tile i needs `heights[i]` px, `gap` px between rows: each row is as tall
-- as its tallest tile. Also the height of all the rows with their gaps.
function PetRowsRules.rows(heights: { number }, cols: number, gap: number): ({ Row }, number)
	local per = math.max(math.floor(cols), 1)
	local out: { Row } = {}
	local top = 0
	for from = 1, #heights, per do
		local to = math.min(from + per - 1, #heights)
		local tall = 0
		for index = from, to do
			tall = math.max(tall, heights[index])
		end
		table.insert(out, { from = from, to = to, top = top, height = tall })
		top += tall + gap
	end
	return out, if #out > 0 then top - gap else 0
end

-- The row (from 1) and the column (from 0) of tile `index` in a list `cols` tiles wide.
function PetRowsRules.cell(index: number, cols: number): (number, number)
	local per = math.max(math.floor(cols), 1)
	local at = math.max(math.floor(index), 1) - 1
	return at // per + 1, at % per
end

-- Of an empty row's own height: with less room than that under the pets, no empty row. Three tenths, not half: half
-- left a blank band of up to 125 px under two pets on a laptop (1366 x 768), which is the finding all over again.
PetRowsRules.LEAST = 0.3

-- The rows of empty slots under the pets' rows: how many, and how tall each, so they end at the foot of a view
-- `view` px tall whose pets' rows take `total` px (`gap` px before each row; an empty row is `blank` px tall by
-- itself). As many whole rows as fit, stretched to share what is left, so no blank band stays under them; with less
-- than a row's room but LEAST of it, one shorter row. None when the pets' rows fill the view or scroll.
function PetRowsRules.spare(
	total: number,
	view: number,
	blank: number,
	gap: number
): (number, number)
	local left = view - total - gap
	if blank <= 0 or left < blank * PetRowsRules.LEAST then
		return 0, 0
	end
	local rows = math.max(1, math.floor((left + gap + 0.01) / (blank + gap)))
	return rows, math.floor((left - (rows - 1) * gap) / rows)
end

-- (issue 4053, switch petStacks; left open by issue 3895: "a one buff pet in a row with a Legendary still has blank
-- space under it") A row keeps one height, so a short pet beside a tall one still had a blank band under its lines.
-- With this switch on as well, each tile is as tall as its own pet and the next pet moves up under it: the tiles
-- stand in columns, close together from the top, and no row is held open by its tallest pet.
PetRowsRules.STACKS_FLAG = "petStacks"

-- One tile's place: its column (from 0), its top in px under the list's own top, and its height.
export type Place = { col: number, top: number, height: number }

-- The places of tiles that need `heights[i]` px in a list `cols` tiles wide, `gap` px under each tile: every tile
-- goes in the column that is shortest so far (the leftmost of equals), right under the tile above it. Tiles of one
-- height land in the rows of the old grid, in the same order. Also each column's foot (0 for a column with no tile).
function PetRowsRules.stacks(
	heights: { number },
	cols: number,
	gap: number
): ({ Place }, { number })
	local per = math.max(math.floor(cols), 1)
	local feet: { number } = table.create(per, 0)
	local held: { number } = table.create(per, 0)
	local out: { Place } = {}
	for index, height in heights do
		local best = 1
		for col = 2, per do
			-- half a px: two columns that differ by a rounding never swap the reading order
			if feet[col] < feet[best] - 0.5 then
				best = col
			end
		end
		local top = if held[best] > 0 then feet[best] + gap else 0
		out[index] = { col = best - 1, top = top, height = height }
		feet[best] = top + height
		held[best] += 1
	end
	return out, feet
end

-- How far down the columns' empty slots run in a list whose view is `inside` px tall: the view's foot, or the
-- tallest column's where the list scrolls. Where the tallest column ends too near that foot for a slot of its own,
-- the other columns' slots end level with it and not past it, so the columns end on one line.
function PetRowsRules.stackView(
	feet: { number },
	inside: number,
	blank: number,
	gap: number
): number
	local tallest = 0
	for _, foot in feet do
		tallest = math.max(tallest, foot)
	end
	local view = math.max(inside, tallest)
	if tallest > 0 and view - tallest - gap < blank * PetRowsRules.LEAST then
		return tallest
	end
	return view
end

-- The empty slots under one column whose tiles end at `foot` (0: no tile), down to `view` px: how many, how tall
-- each, and the first one's top. The same sharing as `spare`, a column at a time.
function PetRowsRules.stackSpare(
	foot: number,
	view: number,
	blank: number,
	gap: number
): (number, number, number)
	local total = if foot > 0 then foot else -gap
	local more, high = PetRowsRules.spare(total, view, blank, gap)
	return more, high, total + gap
end

return PetRowsRules
