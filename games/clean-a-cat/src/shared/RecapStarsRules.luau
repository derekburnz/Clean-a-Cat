--!strict
-- RecapStarsRules (switch recapStars, issue 4762). Derek, 2026-12-27: "make the stars score bigger better looking and
-- more obvious for the reward cards after wash even it means that the score breakdown needs to have a scroll bar to go
-- through it all (or can remove some of the bloat pop-ups for score)". With the switch on, the middle recap card of a
-- wash with a score out of 5:
--   * shows five big stars in the middle of its column, gold or an empty grey one, and nothing else that says the score
--     again: no star badge on the card's corner, no "3/5" beside them, no "+N" pill;
--   * joins the small bonus rows into one, "Bonuses", with the picture of each bonus in it (`rows`): the coins still
--     add up to the total. What the wash, the stars and the tip paid, a coin boost or pass and the opening gift keep
--     their own rows;
--   * keeps the rows in the room the stars leave (`fit`): when they do not fit they scroll, half a row in view at the
--     foot under a soft fade (`fadeSide`, `fadeShow`) and a scroll bar at their side (UI/RecapMore, issue 4813), with
--     the total and Claim! under them;
--   * fills the stars one after another (`popAt`, `popScale`). Claim! works from the first frame.
-- Pure, so tests/specs/RecapStarsRules.spec.luau covers it; UI/Recap and UI/RecapStars read it.
local FiveStarRules = require(script.Parent.FiveStarRules)
local RecapRules = require(script.Parent.RecapRules)
local RecapTidyRules = require(script.Parent.RecapTidyRules)

local RecapStarsRules = {}

RecapStarsRules.FLAG = "recapStars"

-- One star's side, design px: on a big screen, on a phone, and on the shortest phones (was 60, 40 and 32).
RecapStarsRules.SIZE = table.freeze({ full = 112, short = 88, tiny = 80 })
RecapStarsRules.GAP = 10 -- design px between two stars
RecapStarsRules.TOTAL_MORE = 6 -- design px the total's number grows by

RecapStarsRules.JOINED = "bonuses" -- the joined row's key
RecapStarsRules.JOINED_SAY = "Bonuses"
-- The rows that are never joined. Everything else is a small bonus.
RecapStarsRules.OWN = table.freeze({
	wash = true,
	speed = true, -- what the stars paid
	tip = true,
	beat = true, -- (perfumeBeat) what the perfume's circles paid: the player sees their hits
	pass = true, -- bought
	lucky = true, -- 2x coins
	opening = true, -- a gift given once
}) :: { [string]: boolean }

RecapStarsRules.ALONE = 3 -- this many rows at most stand one to a line; more stand two to a line
RecapStarsRules.LINE_GAP = 4 -- design px between lines
RecapStarsRules.ROW_LEAST = 26 -- design px: lines shorter than this scroll instead
RecapStarsRules.ROW_MORE = 6 -- design px a line may grow over its usual height when there is room
RecapStarsRules.END_SLACK = 1 -- design px: this little below counts as the list's end

RecapStarsRules.FIRST_POP = 0.12 -- seconds from the card to the first star
RecapStarsRules.NEXT_POP = 0.13 -- seconds from one star to the next
RecapStarsRules.POP = 0.28 -- seconds one star takes to pop in
RecapStarsRules.PEAK = 1.3 -- how big it swells on the way
RecapStarsRules.PITCH = 0.12 -- how much higher each star's chime is than the one before
RecapStarsRules.BURST = 0.7 -- seconds of the burst at five of five

export type Row = { key: string, say: string, value: number, of: { string }? }

function RecapStarsRules.on(isOn: (name: string) -> boolean): boolean
	return isOn(RecapStarsRules.FLAG) and RecapTidyRules.on(isOn)
end

-- The score the big stars show, 1 to 5, or nil for a wash with none (an older server, fiveStars off): that card stays
-- as it was.
function RecapStarsRules.score(recap: RecapRules.Recap): number?
	local score = recap.score or 0
	if score < 1 or FiveStarRules.unpack(recap.earned) == nil then
		return nil
	end
	return math.clamp(math.floor(score), 1, FiveStarRules.MAX)
end

-- `rows` (RecapRules.rows) with the small bonuses joined into one last row; `of` holds the keys in it, in order. One
-- small bonus alone keeps its own name.
function RecapStarsRules.rows(rows: { RecapRules.Row }): { Row }
	local small, value = {}, 0
	for _, row in rows do
		if not RecapStarsRules.OWN[row.key] then
			table.insert(small, row.key)
			value += row.value
		end
	end
	local out: { Row } = {}
	for _, row in rows do
		if #small < 2 or RecapStarsRules.OWN[row.key] then
			table.insert(out, { key = row.key, say = row.say, value = row.value })
		end
	end
	if #small >= 2 then
		table.insert(out, {
			key = RecapStarsRules.JOINED,
			say = RecapStarsRules.JOINED_SAY,
			value = value,
			of = small,
		})
	end
	return out
end

-- One star's side in a column `column` design px wide: `want`, or as much as five with their gaps leave.
function RecapStarsRules.side(want: number, column: number): number
	local most = (column - (FiveStarRules.MAX - 1) * RecapStarsRules.GAP) / FiveStarRules.MAX
	return math.max(1, math.min(want, math.floor(most)))
end

-- How `lines` lines of rows stand in `room` design px, `row` being a line's usual height: (a line's height, whether
-- they scroll). Lines that fit share the room, up to ROW_MORE over the usual height; lines that would be under
-- ROW_LEAST scroll, with as many whole ones in view as fit and half of the next.
function RecapStarsRules.fit(lines: number, room: number, row: number): (number, boolean)
	if lines <= 0 or room <= 0 then
		return row, false
	end
	local gap, least = RecapStarsRules.LINE_GAP, RecapStarsRules.ROW_LEAST
	local share = math.floor((room - (lines - 1) * gap) / lines)
	if share >= least then
		return math.min(share, row + RecapStarsRules.ROW_MORE), false
	end
	local whole = math.max(1, math.floor((room - least / 2) / (least + gap)))
	return math.max(least, math.floor((room - whole * gap) / (whole + 0.5))), true
end

-- The design px of the cut line at the foot of `room` when lines of `row` scroll: the soft fade over it is this tall,
-- so it never reaches a whole line's amount at the top of the list (issue 4813).
function RecapStarsRules.fadeSide(room: number, row: number): number
	local step = row + RecapStarsRules.LINE_GAP
	return math.max(0, room - math.floor(room / step) * step)
end

-- How strong that fade is, 0 to 1, with `left` design px of the list still below: gone at the list's end.
function RecapStarsRules.fadeShow(left: number, side: number): number
	if side <= 0 or left <= RecapStarsRules.END_SLACK then
		return 0
	end
	return math.min(1, left / side)
end

-- Seconds from the card to star `index`'s pop, and to the end of all of them for a score.
function RecapStarsRules.popAt(index: number): number
	return RecapStarsRules.FIRST_POP + (index - 1) * RecapStarsRules.NEXT_POP
end

function RecapStarsRules.popsEnd(score: number): number
	return RecapStarsRules.popAt(score) + RecapStarsRules.POP
end

-- A star's size `t` seconds into its pop: nothing, up past full, back to 1.
function RecapStarsRules.popScale(t: number): number
	if t <= 0 then
		return 0
	end
	local k = t / RecapStarsRules.POP
	if k >= 1 then
		return 1
	elseif k < 0.55 then
		local up = k / 0.55
		return RecapStarsRules.PEAK * (1 - (1 - up) * (1 - up))
	end
	local back = (k - 0.55) / 0.45
	return RecapStarsRules.PEAK - (RecapStarsRules.PEAK - 1) * back * back * (3 - 2 * back)
end

function RecapStarsRules.pitch(index: number): number
	return 1 + (index - 1) * RecapStarsRules.PITCH
end

return table.freeze(RecapStarsRules)
