--!strict
-- AdventViewRules: what the advent card and its ways in show (UI/AdventCard, AdventController; issue 2337, after
-- Catch a Cat Cafe's advent card). Pure, so tests/specs/AdventViewRules.spec.luau covers it.
--
-- Offered: the calendar has a way in (the Daily window's tab, the Event Booth's button, the board on the square)
-- whenever both switches are on and the event has not ended, also before it starts. Before issue 2337 the ways in
-- waited for the start (AdventRules.running), so nobody could see the calendar until Saturday. Before the start
-- the card shows every door closed and says when it opens; no door can open (AdventRules.canOpen and the server
-- still need the event to be running).
--
-- The top line, one picture and a few words: when it opens, today's door ready, the next door's clock time, or all
-- done.
local AdventRules = require(script.Parent:WaitForChild("AdventRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))

local AdventViewRules = {}

export type Kind = "soon" | "ready" | "next" | "done"
export type Line = { kind: Kind, icon: string, text: string }

-- Whether the calendar has a way in at `now`: both switches on and the event not over.
function AdventViewRules.offered(on: boolean, eventOn: boolean, now: number): boolean
	return on and eventOn and not ChristmasRules.ended(now)
end

-- Whether `now` is before the event's start (the card then says when it opens).
function AdventViewRules.early(now: number): boolean
	return now < ChristmasRules.START
end

-- The top line. `startText` is the start's date and clock time in the player's own clock ("Dec 12, 10:00 AM") while the
-- event has not started; `today` the door to tap now; `nextText` the next door's clock time ("7:00 PM").
function AdventViewRules.headline(startText: string?, today: number?, nextText: string?): Line
	if startText then
		return { kind = "soon", icon = "Calendar", text = `Opens {startText}` }
	elseif today then
		return { kind = "ready", icon = "Gift", text = `Door {today} is ready!` }
	elseif nextText then
		return { kind = "next", icon = "Calendar", text = `Next door {nextText}` }
	end
	return { kind = "done", icon = "Star", text = "See you next Christmas!" }
end

-- (switch adventOldest, issue 3289, Derek 2026-12-16: "it was going 16/15 it should be 14/15/16 like older ones
-- first") The door the top line names and OPEN opens. With adventTwoDays two doors can wait at once; the card took the
-- newest, so the older one, which shuts sooner, came second. With `oldest` it is the lowest waiting door, as
-- AdventRules.today gives the booth's button and the board. Nil when no door waits.
AdventViewRules.OLDEST_FLAG = "adventOldest"

function AdventViewRules.ready(doors: { AdventRules.Door }, oldest: boolean): number?
	local pick: number? = nil
	for _, d in doors do
		if d.state == "today" then
			if pick == nil or (if oldest then d.door < pick else d.door > pick) then
				pick = d.door
			end
		end
	end
	return pick
end

-- (issue 2484) How the doors lie on the card: `columns` across, each `side` px square, `height` px for the board
-- with its padding, `width` px for the doors with the board's padding, and whether the board still has to scroll.
-- `inner` is the widest the doors may be. Tries each count in COLUMN_CHOICES (six across is skipped on a short
-- screen) and takes the first whose lines all fit `room` with doors at least `minSide` (the 48 real px tap). When
-- none does (a phone held sideways), it takes the count whose doors fit `room` and `inner` at `floorSide` (44 real
-- px) or more, the biggest doors first; only if none fits does the board scroll. Before this the phone showed eight
-- across in three lines, and the third line was cut off in a scrolling box.
AdventViewRules.COLUMN_CHOICES = table.freeze({ 6, 8, 12 })
AdventViewRules.BOARD_PAD = 12 -- the board's padding around the doors, both sides together

export type Layout = {
	columns: number,
	side: number,
	height: number,
	width: number,
	scrolls: boolean,
}

function AdventViewRules.layout(
	doors: number,
	inner: number,
	room: number,
	gap: number,
	minSide: number,
	floorSide: number,
	short: boolean
): Layout
	local pad = AdventViewRules.BOARD_PAD
	local function make(columns: number, side: number): Layout
		local rows = math.ceil(doors / columns)
		local height = rows * side + (rows - 1) * gap + pad
		return {
			columns = columns,
			side = side,
			height = height,
			width = columns * side + (columns - 1) * gap + pad,
			scrolls = height > room,
		}
	end
	local function widest(columns: number): number
		return math.floor((inner - pad - gap * (columns - 1)) / columns)
	end
	for _, columns in AdventViewRules.COLUMN_CHOICES do
		if not (short and columns == 6) and widest(columns) >= minSide then
			local lay = make(columns, widest(columns))
			if not lay.scrolls then
				return lay
			end
		end
	end
	local best: Layout? = nil
	for _, columns in AdventViewRules.COLUMN_CHOICES do
		if not (short and columns == 6) then
			local rows = math.ceil(doors / columns)
			local tallest = math.floor((room - pad - gap * (rows - 1)) / rows)
			local side = math.max(math.min(widest(columns), tallest), floorSide)
			if side <= widest(columns) or best == nil then
				local lay = make(columns, math.min(side, math.max(widest(columns), floorSide)))
				local better = best == nil
					or (best.scrolls and not lay.scrolls)
					or (best.scrolls == lay.scrolls and lay.side > best.side)
				if better then
					best = lay
				end
			end
		end
	end
	return best :: Layout
end

-- The doors whose state changed from today to open between `before` and `after` (the card pops their tick).
function AdventViewRules.newlyOpened(
	before: { AdventRules.Door },
	after: { AdventRules.Door }
): { number }
	local was: { [number]: AdventRules.State } = {}
	for _, d in before do
		was[d.door] = d.state
	end
	local out: { number } = {}
	for _, d in after do
		local old = was[d.door]
		if d.state == "open" and old ~= nil and old ~= "open" then
			table.insert(out, d.door)
		end
	end
	return out
end

return table.freeze(AdventViewRules)
