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

-- (tabFill, issue 3595) The doors as big as `inner` across and `room` down let them be, whole, with no scrolling: the
-- count in COLUMN_CHOICES (six skipped on a short screen) whose doors come out biggest. Nil when no count fits doors
-- of `minSide` or more. For a board grown to fill its tab group's frame, where the first count that fits (layout's
-- rule) can leave much of the board empty above and below its lines.
function AdventViewRules.biggest(
	doors: number,
	inner: number,
	room: number,
	gap: number,
	minSide: number,
	short: boolean
): Layout?
	local pad = AdventViewRules.BOARD_PAD
	local best: Layout? = nil
	for _, columns in AdventViewRules.COLUMN_CHOICES do
		if not (short and columns == 6) then
			local rows = math.ceil(doors / columns)
			local wide = math.floor((inner - pad - gap * (columns - 1)) / columns)
			local tall = math.floor((room - pad - gap * (rows - 1)) / rows)
			local side = math.min(wide, tall)
			if side >= minSide and (best == nil or side > best.side) then
				best = {
					columns = columns,
					side = side,
					height = rows * side + (rows - 1) * gap + pad,
					width = columns * side + (columns - 1) * gap + pad,
					scrolls = false,
				}
			end
		end
	end
	return best
end

-- (switch adventLook, issue 3506, Derek 2026-12-17: "the advent calendar rewards look repeating too much update them
-- to look better and not nearly as small") How one door looks: its prize's picture, coins as a pile of one, two or
-- three coins by how many (so the coin doors stop all showing one coin; the shop's coin pack pictures say "2x" and
-- "3x", which would read as a boost), a second picture where a door gives two things (shampoo and soap, a Snow Crate
-- on top, the star's coins), and its own festive colour, so no two doors side by side or one above the other share
-- one at six, eight or twelve across (five colours: 6, 8 and 12 are not multiples of 5).
AdventViewRules.LOOK_FLAG = "adventLook"
AdventViewRules.SMALL_COINS = 200 -- up to this: one coin
AdventViewRules.BIG_COINS = 400 -- from this: three coins; between: two
AdventViewRules.COLOURS =
	table.freeze({ "FFF6E0", "D8F5DD", "FFDCE6", "FFF0B3", "D9ECFF" }) :: { string }

export type Look = {
	icon: string, -- the prize's picture (Icons)
	count: number, -- how many of it the picture shows: 1, or 2 or 3 coins in a pile
	extra: string?, -- a second, smaller picture in the door's corner
	colour: string, -- the shut door's colour, hex
}

-- Door `door`'s look; `snowOn` is the switch snowCrate (doors 12 and 22 then add a Snow Crate).
function AdventViewRules.look(door: number, snowOn: boolean): Look
	local reward = AdventRules.REWARDS[door]
	local colours = AdventViewRules.COLOURS
	local colour = colours[(door - 1) % #colours + 1]
	if reward == nil then
		return { icon = "Gift", count = 1, extra = nil, colour = colour }
	end
	local icon = AdventRules.iconOf(reward, door)
	local count = 1
	local extra: string? = nil
	if door == AdventRules.STAR_DOOR then
		extra = "Coins"
	elseif reward.coins then
		count = if reward.coins <= AdventViewRules.SMALL_COINS
			then 1
			elseif reward.coins < AdventViewRules.BIG_COINS then 2
			else 3
	elseif reward.supplies and #reward.supplies > 1 then
		extra = "SupplySoap"
	end
	if AdventRules.snowCrates(door, snowOn) > 0 then
		extra = "CrateSnow"
	end
	return { icon = icon, count = count, extra = extra, colour = colour }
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

-- (switch adventSnappy, issue 3578; Derek 2026-12-19: "advent callendar claim button sometimes doesnt work right away or
-- takes time") A tapped door shows as opened at once, before the server's answer: the door is pending until the
-- server's opened list has it, or until PENDING_SECONDS pass (the server said no), when it waits again. The server
-- still decides and pays (AdventService); this only changes what the card draws meanwhile.
AdventViewRules.SNAPPY_FLAG = "adventSnappy"
AdventViewRules.PENDING_SECONDS = 5

-- `opened` (the server's list) with each door of `pending` (door -> the os.clock time it gives up) whose time has not
-- passed at `clock`, sorted, no door twice.
function AdventViewRules.merge(
	opened: { number },
	pending: { [number]: number },
	clock: number
): { number }
	local out = table.clone(opened)
	for door, ends in pending do
		if clock < ends and not table.find(out, door) then
			table.insert(out, door)
		end
	end
	table.sort(out)
	return out
end

-- Whether two card states draw the same doors and top line, so the card need not be drawn again (a redraw destroys
-- the door under a finger mid tap).
function AdventViewRules.same(
	a: { AdventRules.Door },
	b: { AdventRules.Door },
	aTexts: { string? },
	bTexts: { string? }
): boolean
	if #a ~= #b then
		return false
	end
	for i = 1, 2 do
		if aTexts[i] ~= bTexts[i] then
			return false
		end
	end
	for i, d in a do
		local e = b[i]
		if
			d.door ~= e.door
			or d.state ~= e.state
			or d.icon ~= e.icon
			or d.amount ~= e.amount
			or d.say ~= e.say
		then
			return false
		end
	end
	return true
end

-- (switch adventHidden, issue 3579; Derek 2026-12-19: "next reward is not clear on advent calendar and should be like
-- a hidden thing until opened and uncovered") A door not opened yet hides its prize: a wrapped gift and "?" in place
-- of its picture and amount; the prize is uncovered when the door opens. Prizes are fixed and free (AdventRules: none
-- is random or sold), so there are no odds to show.
AdventViewRules.HIDDEN_FLAG = "adventHidden"
AdventViewRules.HIDDEN_ICON = "Gift"
AdventViewRules.HIDDEN_AMOUNT = "?"

function AdventViewRules.hides(d: AdventRules.Door, hiddenOn: boolean): boolean
	return hiddenOn and d.state ~= "open"
end

-- (switch adventCalm, issue 4008; Derek 2026-12-22: "the advent days are highlighted weirdly like 24 is highlighted
-- when its not 23 yet") What a door is painted as. Before it, door 24 was gold from the first day and the doors to
-- come had bright festive colours, so days nobody can open yet looked ready. With `calm` only a door to tap now is
-- gold ("ready"), door 24 too, and every door still to come is the same plain "later" with a small clock.
AdventViewRules.CALM_FLAG = "adventCalm"
AdventViewRules.LATER_ICON = "Clock"

export type Paint = "open" | "missed" | "ready" | "later" | "star" | "shut"

function AdventViewRules.paint(d: AdventRules.Door, calm: boolean): Paint
	if d.state == "open" then
		return "open"
	elseif d.state == "missed" then
		return "missed"
	elseif calm then
		return if d.state == "today" then "ready" else "later"
	end
	return if d.big then "star" else "shut" -- star: always gold; shut: its festive colour (adventLook) or cream
end

return table.freeze(AdventViewRules)
