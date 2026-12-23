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

return PetRowsRules
