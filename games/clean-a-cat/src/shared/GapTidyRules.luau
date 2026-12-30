--!strict
-- GapTidyRules (issue 3895, switch gapTidy): on a tablet or a PC the Supplies rows, the Profile tiles and the Spa decor
-- looks grow into the room their tab group's frame leaves, and sit at the top with their own small gaps, in place of
-- roomFill spreading them apart over blank bands. Derek's rules (vault, menus-and-windows): "List rows sit close
-- together from the top" and "A short list sits at the top". Phones are left as they were. The same switch draws a
-- Spa decor look that can be bought in full, with no padlock: only what cannot be bought yet looks locked. Pure, so
-- tests/specs/GapTidyRules.spec.luau covers it.
local GapTidyRules = {}

GapTidyRules.FLAG = "gapTidy"
GapTidyRules.STEP = 0.05 -- a size moves in these steps, so a px of room more or less never redraws at a new size
GapTidyRules.ROW_MOST = 1.6 -- a Supplies row grows at most this much
GapTidyRules.ROW_WIDE = 520 -- design px: a grown row keeps at least this much width for its words and buttons
GapTidyRules.ROW_GAP = 12 -- design px between two rows: their outlines (5 on the row in use, 3 on the next) and clear room
GapTidyRules.TILE_MOST = 2.1 -- a Profile tile's height grows at most this much
GapTidyRules.INSIDE_MOST = 1.6 -- and the picture and words in it this much
GapTidyRules.PIC_MOST = 1.45 -- a Spa decor look's picture grows at most this much
GapTidyRules.NUMBER_MOST = 1.3 -- but the number less: it is the widest thing in its tile
GapTidyRules.WIDE_COUNT = 4 -- this many looks in a Spa decor group: two rows of two wide cards, not one row over a band
GapTidyRules.FEW_MOST = 2 -- fewer looks than that: one row of looks up to this much larger
GapTidyRules.MANY_MOST = 1.6 -- more looks than that: rows of looks up to this much larger, in fewer columns
GapTidyRules.WIDE_LEAST = 150 -- design px: no wide cards where they would be lower than this
GapTidyRules.WIDE_MOST = 320 -- and none taller than this
GapTidyRules.PIC_SIDE = 7 -- design px kept beside a grown picture in its tile

-- How much larger content `held` design px tall is drawn to take `spare` more: 1 to `most`, in whole STEPs.
function GapTidyRules.grow(spare: number, held: number, most: number): number
	if held <= 0 or spare <= 0 or spare ~= spare then
		return 1
	end
	local by = math.clamp(spare / held, 0, most - 1)
	return 1 + math.floor(by / GapTidyRules.STEP + 1e-6) * GapTidyRules.STEP
end

-- The Supplies rows' growth: as `grow`, and never so large that a row `inner` design px wide has less than ROW_WIDE.
function GapTidyRules.rowGrow(spare: number, held: number, inner: number): number
	local most = math.min(GapTidyRules.ROW_MOST, inner / GapTidyRules.ROW_WIDE)
	return if most <= 1 then 1 else GapTidyRules.grow(spare, held, most)
end

-- Design px a Spa decor tile's picture (and so the tile) grows: its share of `spare` over `rows` rows, no more than
-- the tile's width holds.
function GapTidyRules.picGrow(spare: number, rows: number, pic: number, tileW: number): number
	if rows < 1 or spare <= 0 then
		return 0
	end
	local most =
		math.min(pic * (GapTidyRules.PIC_MOST - 1), tileW - 2 * GapTidyRules.PIC_SIDE - pic)
	return math.max(0, math.floor(math.min(spare / rows, most)))
end

-- How much larger one row of `count` looks (fewer than WIDE_COUNT), `tileW` by `tileH` design px and `gap` apart, is
-- drawn in a grid `gridW` wide and `room` tall: 1 to FEW_MOST, in whole STEPs.
function GapTidyRules.fewGrow(
	count: number,
	gridW: number,
	room: number,
	tileW: number,
	tileH: number,
	gap: number
): number
	if count < 1 or count >= GapTidyRules.WIDE_COUNT then
		return 1
	end
	local across = (gridW - (count - 1) * gap) / count / tileW
	local by = math.min(across, room / tileH)
	return GapTidyRules.grow(by - 1, 1, GapTidyRules.FEW_MOST)
end

-- (issue 5199) How much larger `count` looks (more than WIDE_COUNT) are drawn, so their rows take the grid's `room`: 1 to
-- MANY_MOST, in whole STEPs, the largest whose rows all fit. Nine looks were two rows of small ones over an empty third.
function GapTidyRules.manyGrow(
	count: number,
	gridW: number,
	room: number,
	tileW: number,
	tileH: number,
	gap: number
): number
	if count <= GapTidyRules.WIDE_COUNT then
		return 1
	end
	local steps = math.floor((GapTidyRules.MANY_MOST - 1) / GapTidyRules.STEP + 0.5)
	for step = steps, 1, -1 do
		local by = 1 + step * GapTidyRules.STEP
		local across = math.floor((gridW + gap) / (math.floor(tileW * by) + gap))
		if across >= 1 then
			local rows = math.ceil(count / across)
			if rows * math.floor(tileH * by) + (rows - 1) * gap <= room then
				return by
			end
		end
	end
	return 1
end

-- The height of a wide Spa decor card, two rows of them `gap` apart in `room` design px; nil where the group's
-- `count` looks do not make two rows of two, or the room is too low for them.
function GapTidyRules.wideHeight(count: number, room: number, gap: number): number?
	if count ~= GapTidyRules.WIDE_COUNT then
		return nil
	end
	local each = math.floor((room - gap) / 2)
	return if each < GapTidyRules.WIDE_LEAST then nil else math.min(each, GapTidyRules.WIDE_MOST)
end

return GapTidyRules
