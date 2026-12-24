--!strict
-- PetEvenRules (issue 4146; Derek 2026-12-23, with a picture of the Pets window on a PC: "pets are weird size frames
-- when in menu make them all same size of box and bars on right for pet slots should not have so much white space
-- gaps invbetween"). Two switches, each off by default:
--   petEven     on a tablet or a PC every box of "Your pets" has one size, filled or empty, in level rows: as tall
--               as the pet that needs the most room, and whole rows share the list's height, so no band is left
--               under the last row and no empty box is stretched to another size. It takes the place of petStacks
--               (tiles of their own heights in columns, which he had not seen) and of petRows' stretched empty rows
--               while on. Needs petRows. A phone keeps its grid, where every box already has one size.
--   slotsClose  on a tablet or a PC the slot bars (You and the helpers) keep their own small gap from the top, and
--               the bars themselves grow a little into the room under them: roomFill spread that room between them
--               as wide white gaps.
--               With no pet at all the bars stay as they were: the window is empty but for them, and bars
--               at the top would leave a blank band across it (the gate's emptyspace).
-- Pure, so tests/specs/PetEvenRules.spec.luau covers it; UI/PetsWindow places the boxes and bars.
local PetEvenRules = {}

PetEvenRules.FLAG = "petEven"
PetEvenRules.SLOTS_FLAG = "slotsClose"

-- The rows of boxes in a list whose view is `inside` px tall, `count` pets in `cols` columns, a box needing `need`
-- px, `gap` px between rows: how many rows of boxes stand in the list, and how tall every box is. Where the pets'
-- rows fit the view, as many whole rows as fit share its height, so the last row ends at the list's foot. Where
-- they do not (the list scrolls), the boxes keep `need` and the rows are the pets' own.
function PetEvenRules.rows(
	count: number,
	cols: number,
	need: number,
	inside: number,
	gap: number
): (number, number)
	local per = math.max(math.floor(cols), 1)
	local held = math.ceil(math.max(count, 0) / per)
	if need <= 0 then
		return held, 0
	end
	local fit = math.floor((inside + gap + 0.01) / (need + gap))
	if fit < 1 or fit < held then
		return held, need
	end
	return fit, math.max(need, math.floor((inside - (fit - 1) * gap) / fit))
end

-- The top of row `row` (from 1) of boxes `high` px tall, in px under the list's own top.
function PetEvenRules.top(row: number, high: number, gap: number): number
	return (math.max(math.floor(row), 1) - 1) * (high + gap)
end

PetEvenRules.STEP = 0.05 -- a bar's size moves in these steps, so a px of room more or less never redraws it
-- A bar grows at most this much. Its words get that much less room across (1.4 cut "Empty. Tap here, then tap a
-- pet" on an iPad mini), so the cap is modest and a narrow column grows less (BAR_WIDE).
PetEvenRules.BAR_MOST = 1.25
PetEvenRules.BAR_WIDE = 400 -- design px: a grown bar keeps at least this much width for its words and pet boxes
PetEvenRules.BAR_WORDS = 0.94 -- of that width its words are laid out for: a device draws them a little wider

-- The most a slot bar `inner` design px wide may grow: what a bar is drawn for.
function PetEvenRules.barMost(inner: number): number
	return math.clamp(inner / PetEvenRules.BAR_WIDE, 1, PetEvenRules.BAR_MOST)
end

-- How much larger the slot bars are drawn: `rows` bars `rowH` px tall and `gap` px apart in a list with `room` px
-- for them. 1 to `most`, in whole STEPs, and never so large that the bars and their gaps pass the room.
function PetEvenRules.barGrow(
	room: number,
	rows: number,
	rowH: number,
	gap: number,
	most: number
): number
	if rows < 1 or rowH <= 0 or room ~= room then
		return 1
	end
	local by = (room - math.max(rows - 1, 0) * gap) / (rows * rowH)
	local top = math.max(most, 1)
	if by <= 1 then
		return 1
	end
	return 1 + math.floor((math.min(by, top) - 1) / PetEvenRules.STEP + 1e-6) * PetEvenRules.STEP
end

return PetEvenRules
