--!strict
-- PerfumeBeatRules (switch perfumeBeat, issue 4730). Derek, 2026-12-27: "change the perfume minigame to be instead of
-- holding areas it makes you click in certain circles that appear at the correct time like a mini rhythm game (and have
-- it effect stars/bonus pay)". With the switch on the perfume step is COUNT circles on the cat, one after another. A
-- ring closes onto each; a press as the ring meets the circle is Perfect, near it Good, else a Miss. Holding does
-- nothing. The step never waits or starts over: with no press at all it ends after the last circle and pays nothing.
--
-- What it pays, worked out by the server (SpaService.payPhoto) and only ever added:
--   * a bonus of up to BONUS of the wash's own coins, on a line of its own on the result card. (The issue suggested a
--     quarter of the tip; an Epic cat's tip is 7 coins, so that was 2 coins at the very best.)
--   * at STAR_SHARE or better it wins back one star of the wash's five that was missed: the clock, the bolt or the
--     heart, the first of them. Never the fifth, so a wash with no perfume can score as high as one with it.
-- The client says once how many were Perfect and Good; `allowed` holds that to what the step has and to how many
-- circles can have passed since the cat was brushed. A changed client gains at most the most an honest one can.
--
-- Pure: Spa/PerfumeBeat runs the step, UI/HUD/BeatCircles draws it, tests/specs/PerfumeBeatRules.spec.luau covers this.
local DirtStepRules = require(script.Parent:WaitForChild("DirtStepRules"))
local LaterStepRules = require(script.Parent:WaitForChild("LaterStepRules"))

local PerfumeBeatRules = {}

PerfumeBeatRules.FLAG = "perfumeBeat"
PerfumeBeatRules.STAGE = LaterStepRules.PERFUME -- the step bar's name for it
PerfumeBeatRules.COUNT = 5 -- circles
PerfumeBeatRules.LEAD = 2 -- seconds from the step's start to the first circle's moment: it comes up after "So fluffy!" goes
PerfumeBeatRules.FIRST_LEAD = 2.6 -- the same the first time a player meets it: the pointer tip shows the tap first
-- (switch perfumeQuick, issue 5193; Derek, 2026-12-29: "make the perfume minigame start faster when player hits that
-- task") The first circle comes up as the step starts (QUICK_LEAD is SHOW), and "So fluffy!" makes way for it; the first
-- time a player meets it a little later, so the pointer tip still shows the tap before its moment.
PerfumeBeatRules.QUICK_FLAG = "perfumeQuick"
PerfumeBeatRules.QUICK_LEAD = 1.15
PerfumeBeatRules.QUICK_FIRST_LEAD = 1.6
-- And it ends sooner (Derek, the same day: "perfume step stays a bit too long after hitting 100"): TAIL with the switch
-- on. The last circle has popped (BeatCircles' SHRINK, 0.22 s) and its word was read four times before.
PerfumeBeatRules.QUICK_TAIL = 0.3
PerfumeBeatRules.GAP = 0.9 -- seconds between two circles' moments
PerfumeBeatRules.SHOW = 1.15 -- seconds a circle is on the screen before its moment, its ring closing
PerfumeBeatRules.PERFECT = 0.15 -- seconds either side of the moment
PerfumeBeatRules.GOOD = 0.35
PerfumeBeatRules.EARLY = 0.6 -- a press sooner than this before the moment is let go: a child taps a circle as it appears
PerfumeBeatRules.TAIL = 0.55 -- seconds the last circle's word stays before the wash goes on
PerfumeBeatRules.MARK = 0.55 -- seconds a pressed or missed circle takes to pop away
PerfumeBeatRules.FRAME = 0.1 -- the most one frame counts for, so a frozen frame does not miss a circle by itself

PerfumeBeatRules.GOOD_WORTH = 0.5 -- of a Perfect
PerfumeBeatRules.BONUS = 0.2 -- of the wash's own coins, for all Perfect
PerfumeBeatRules.STAR_SHARE = 0.8 -- of all Perfect: four Perfect, or three and two Good
PerfumeBeatRules.SLACK = 0.5 -- seconds the server forgives the network
PerfumeBeatRules.STEP_ID = "perfumeBeat" -- the save's id for "has played it" (MetRules)

PerfumeBeatRules.RING_FROM = 2.4 -- the ring's size as a circle appears, in circles
PerfumeBeatRules.RING_STILL = 1.3 -- its size with Reduced Motion, where only its colour changes
PerfumeBeatRules.SIZE = 84 -- design px: a circle across
PerfumeBeatRules.LEAST = 52 -- real px: never smaller, on any screen
PerfumeBeatRules.FRESH = 0.7 -- how far a circle keeps from every place used already, in circles, where he has room
PerfumeBeatRules.REACH = 1.35 -- a press counts this far out, in circle radii
PerfumeBeatRules.SAY = "Tap when the ring closes"
PerfumeBeatRules.WORDS =
	table.freeze({ perfect = "Perfect!", good = "Good!", miss = "Miss" }) :: { [string]: string }

export type Mark = "perfect" | "good" | "miss"
-- One playing of the step: when the first circle's moment is, how long the last word stays, what became of each,
-- and when the last was settled.
export type Run = {
	lead: number,
	tail: number,
	marks: { [number]: Mark },
	settled: number,
	endsAt: number?,
}

-- Where the circles sit on the cat, as shares across and down his box on the screen: on his head, chest and flanks,
-- over the tub's rim, each a good way from the one before it. Cat after cat takes the next set.
PerfumeBeatRules.SPOTS = table.freeze({
	table.freeze({ { 0.26, 0.5 }, { 0.72, 0.28 }, { 0.3, 0.2 }, { 0.74, 0.58 }, { 0.48, 0.4 } }),
	table.freeze({ { 0.74, 0.5 }, { 0.28, 0.28 }, { 0.7, 0.2 }, { 0.26, 0.58 }, { 0.52, 0.4 } }),
	table.freeze({ { 0.5, 0.2 }, { 0.25, 0.55 }, { 0.75, 0.55 }, { 0.32, 0.24 }, { 0.68, 0.4 } }),
}) :: { { { number } } }

-- Does a customer's or stray's cat get the perfume step at all: an Epic, Legendary or special cat (rareSteps) and any
-- cat at the top dirt level (dirtSteps), but not a new player's first customer (`first`, FirstEpicRules.isCat). The
-- device plans the wash by it and the server takes no result for a cat without the step.
function PerfumeBeatRules.stepFor(
	kind: string?,
	dirt: number?,
	mascot: boolean,
	first: boolean,
	isOn: (flag: string) -> boolean
): boolean
	return not first
		and DirtStepRules.perfumes(
			dirt,
			LaterStepRules.perfumed(kind, mascot, isOn),
			mascot or kind == nil,
			isOn(DirtStepRules.FLAG) and isOn(LaterStepRules.PERFUME_FLAG)
		)
end

-- `quick` is the switch perfumeQuick.
function PerfumeBeatRules.newRun(first: boolean, quick: boolean): Run
	local lead = if quick then PerfumeBeatRules.QUICK_LEAD else PerfumeBeatRules.LEAD
	local firstLead = if quick
		then PerfumeBeatRules.QUICK_FIRST_LEAD
		else PerfumeBeatRules.FIRST_LEAD
	return {
		lead = if first then firstLead else lead,
		tail = if quick then PerfumeBeatRules.QUICK_TAIL else PerfumeBeatRules.TAIL,
		marks = {},
		settled = 0,
		endsAt = nil,
	}
end

-- Circle `index`'s moment, in seconds from the step's start.
function PerfumeBeatRules.moment(index: number, lead: number): number
	return lead + (index - 1) * PerfumeBeatRules.GAP
end

-- What a press `off` seconds after the moment (before it: less than 0) is worth; nil for one too soon to count.
function PerfumeBeatRules.judge(off: number): Mark?
	if off ~= off or off < -PerfumeBeatRules.EARLY then
		return nil
	end
	local away = math.abs(off)
	if away <= PerfumeBeatRules.PERFECT + 1e-6 then
		return "perfect"
	elseif away <= PerfumeBeatRules.GOOD + 1e-6 then
		return "good"
	end
	return "miss"
end

-- Is circle `index` on the screen and still to be pressed at `t`?
function PerfumeBeatRules.open(run: Run, index: number, t: number): boolean
	return index >= 1
		and index <= PerfumeBeatRules.COUNT
		and run.marks[index] == nil
		and t >= PerfumeBeatRules.moment(index, run.lead) - PerfumeBeatRules.SHOW
end

-- The next circle to press at `t`: the first open one; nil when none is on the screen.
function PerfumeBeatRules.next(run: Run, t: number): number?
	for index = 1, PerfumeBeatRules.COUNT do
		if PerfumeBeatRules.open(run, index, t) then
			return index
		end
	end
	return nil
end

local function settle(run: Run, index: number, mark: Mark, t: number)
	run.marks[index] = mark
	run.settled += 1
	if run.settled >= PerfumeBeatRules.COUNT then
		run.endsAt = t + run.tail
	end
end

-- A press on circle `index` at `t`: what it was worth, or nil when it changed nothing (no such circle open, or a
-- press too soon to count).
function PerfumeBeatRules.press(run: Run, index: number, t: number): Mark?
	if not PerfumeBeatRules.open(run, index, t) then
		return nil
	end
	local mark: Mark? = PerfumeBeatRules.judge(t - PerfumeBeatRules.moment(index, run.lead))
	if mark ~= nil then
		settle(run, index, mark, t)
	end
	return mark
end

-- The circles whose moment went by with no press, settled as misses now.
function PerfumeBeatRules.expire(run: Run, t: number): { number }
	local gone: { number } = {}
	for index = 1, PerfumeBeatRules.COUNT do
		if
			run.marks[index] == nil
			and t > PerfumeBeatRules.moment(index, run.lead) + PerfumeBeatRules.GOOD
		then
			settle(run, index, "miss", t)
			table.insert(gone, index)
		end
	end
	return gone
end

function PerfumeBeatRules.done(run: Run, t: number): boolean
	local ends = run.endsAt
	return ends ~= nil and t >= ends
end

-- How many circles were Perfect and how many Good.
function PerfumeBeatRules.tally(run: Run): (number, number)
	local perfect, good = 0, 0
	for _, mark in run.marks do
		if mark == "perfect" then
			perfect += 1
		elseif mark == "good" then
			good += 1
		end
	end
	return perfect, good
end

-- How well it went, 0 to 1: every circle Perfect is 1, a Good is worth half.
function PerfumeBeatRules.share(perfect: number, good: number): number
	return math.clamp((perfect + good * PerfumeBeatRules.GOOD_WORTH) / PerfumeBeatRules.COUNT, 0, 1)
end

local function count(raw: unknown): number?
	if
		type(raw) ~= "number"
		or raw ~= raw
		or raw % 1 ~= 0
		or raw < 0
		or raw > PerfumeBeatRules.COUNT
	then
		return nil
	end
	return raw
end

-- (server) What a client's report counts for, `elapsed` seconds after the cat was brushed: (Perfect, Good), or nil
-- for a report no run can give. No more circles count than can have had their moment by then. Timed by the soonest lead
-- whatever perfumeQuick says here: a switch reaches the server and the device seconds apart, and a hit is never lost.
function PerfumeBeatRules.allowed(
	rawPerfect: unknown,
	rawGood: unknown,
	elapsed: number
): (number?, number?)
	local perfect, good = count(rawPerfect), count(rawGood)
	if perfect == nil or good == nil or perfect + good > PerfumeBeatRules.COUNT then
		return nil, nil
	end
	local most = 0
	for index = 1, PerfumeBeatRules.COUNT do
		local soonest = PerfumeBeatRules.moment(index, PerfumeBeatRules.QUICK_LEAD)
			- PerfumeBeatRules.GOOD
			- PerfumeBeatRules.SLACK
		if elapsed >= soonest then
			most = index
		end
	end
	perfect = math.min(perfect, most)
	good = math.min(good, most - perfect)
	return perfect, good
end

-- (server) The bonus coins on a wash that paid `coins`: nothing with no hit, at least 1 with one.
function PerfumeBeatRules.bonus(coins: number, share: number): number
	if share <= 0 or share ~= share or coins <= 0 or coins ~= coins then
		return 0
	end
	return math.max(1, math.floor(coins * PerfumeBeatRules.BONUS * math.min(share, 1) + 0.5))
end

-- (server) The wash's five stars (FiveStarRules.earned's order: paw, clock, bolt, heart, sparkle) after a perfume that
-- went `share` well: the first missed one of the clock, the bolt and the heart is won back at STAR_SHARE or better.
-- A copy; the second value is whether one was. Never for a wash the server found too fast to be done by hand (`real`
-- false).
function PerfumeBeatRules.winBack(
	earned: { boolean },
	share: number,
	real: boolean
): ({ boolean }, boolean)
	local out = table.clone(earned)
	if real and share >= PerfumeBeatRules.STAR_SHARE - 1e-6 then
		for index = 2, 4 do
			if out[index] ~= true then
				out[index] = true
				return out, true
			end
		end
	end
	return out, false
end

-- The result card's words for `hits` circles hit (Perfect or Good).
function PerfumeBeatRules.line(hits: number): string
	return `Perfume beat {math.clamp(math.floor(hits), 0, PerfumeBeatRules.COUNT)}/{PerfumeBeatRules.COUNT}`
end

-- The ring's size at `off` seconds from the moment, in circles: RING_FROM as the circle appears, 1 at the moment.
function PerfumeBeatRules.ring(off: number, still: boolean): number
	if still then
		return PerfumeBeatRules.RING_STILL
	end
	local left = math.clamp(-off / PerfumeBeatRules.SHOW, 0, 1)
	return 1 + (PerfumeBeatRules.RING_FROM - 1) * left
end

-- What a press now would be worth, for the ring's colour: "wait" while it would be too soon.
function PerfumeBeatRules.look(off: number): string
	local mark = PerfumeBeatRules.judge(off)
	return if mark == "perfect" or mark == "good" then mark else "wait"
end

-- A circle's side in real px on a screen whose design px are `scale` real ones.
function PerfumeBeatRules.side(scale: number): number
	return math.max(PerfumeBeatRules.LEAST, math.floor(PerfumeBeatRules.SIZE * scale + 0.5))
end

-- The open circle a press at `at` lands on: of those within REACH the one whose moment comes first. `spots` are the
-- circles' middles on the screen and `side` their size.
function PerfumeBeatRules.under(
	run: Run,
	t: number,
	at: Vector2,
	spots: { [number]: Vector2 },
	side: number
): number?
	for index = 1, PerfumeBeatRules.COUNT do
		local spot = spots[index]
		if
			spot
			and PerfumeBeatRules.open(run, index, t)
			and (at - spot).Magnitude <= side / 2 * PerfumeBeatRules.REACH
		then
			return index
		end
	end
	return nil
end

export type Zone = { min: Vector2, max: Vector2 }

-- Is a circle of `side` at `at` wholly inside the screen `min` to `max` and off every zone?
function PerfumeBeatRules.clear(
	at: Vector2,
	side: number,
	min: Vector2,
	max: Vector2,
	zones: { Zone }
): boolean
	local half = side / 2
	if at.X - half < min.X or at.Y - half < min.Y or at.X + half > max.X or at.Y + half > max.Y then
		return false
	end
	for _, zone in zones do
		if
			at.X + half > zone.min.X
			and at.X - half < zone.max.X
			and at.Y + half > zone.min.Y
			and at.Y - half < zone.max.Y
		then
			return false
		end
	end
	return true
end

-- Where circle `index` of the set `set` goes on the screen. `low` and `high` are the corners of the cat's box there,
-- `before` the circles before it, in order: the last can still be up; `onCat` says whether a point is on him. Its own
-- spot, or that spot moved toward his middle, or another of the spots, or any place over him: the first that is on him,
-- clear, off the last circle and off every place used already, so a small cat on a phone gets more than two places.
-- When none is, new places give way first, then on him, then the room between two; last of all it is moved inside the
-- screen.
function PerfumeBeatRules.place(
	index: number,
	set: number,
	low: Vector2,
	high: Vector2,
	side: number,
	min: Vector2,
	max: Vector2,
	zones: { Zone },
	before: { Vector2 },
	onCat: (Vector2) -> boolean
): Vector2
	local function spot(which: number, at: number): Vector2
		local share = PerfumeBeatRules.SPOTS[(which - 1) % #PerfumeBeatRules.SPOTS + 1][at]
		return Vector2.new(low.X + (high.X - low.X) * share[1], low.Y + (high.Y - low.Y) * share[2])
	end
	local own = spot(set, index)
	local middle = Vector2.new((low.X + high.X) / 2, low.Y + (high.Y - low.Y) * 0.4)
	local tries: { Vector2 } = {}
	for step = 0, 3 do
		table.insert(tries, own + (middle - own) * (step * 0.2))
	end
	for which = 0, #PerfumeBeatRules.SPOTS - 1 do
		for at = 1, PerfumeBeatRules.COUNT do
			table.insert(tries, spot(set + which, at))
		end
	end
	-- a small screen, where he fills the height and the bar takes his top: anywhere over him, the farthest from his
	-- middle first, so two in a row stay apart
	local grid: { Vector2 } = {}
	for x = 0.1, 0.91, 0.1 do
		for y = 0.1, 0.91, 0.1 do
			table.insert(
				grid,
				Vector2.new(low.X + (high.X - low.X) * x, low.Y + (high.Y - low.Y) * y)
			)
		end
	end
	table.sort(grid, function(a: Vector2, b: Vector2): boolean
		return (a - middle).Magnitude > (b - middle).Magnitude
	end)
	table.move(grid, 1, #grid, #tries + 1, tries)
	for _, want in
		{
			{ cat = true, apart = true, fresh = PerfumeBeatRules.FRESH },
			{ cat = true, apart = true, fresh = PerfumeBeatRules.FRESH / 2 },
			{ cat = true, apart = true, fresh = 0 },
			{ cat = false, apart = true, fresh = 0 },
			{ cat = false, apart = false, fresh = 0 },
		}
	do
		for _, at in tries do
			local last: Vector2? = before[#before]
			local apart = last == nil or (at - last).Magnitude >= side * 1.1
			local fresh = true
			for _, used in before do
				fresh = fresh and (at - used).Magnitude >= side * want.fresh
			end
			if
				PerfumeBeatRules.clear(at, side, min, max, zones)
				and fresh
				and (apart or not want.apart)
				and (not want.cat or onCat(at))
			then
				return at
			end
		end
	end
	local half = side / 2
	return Vector2.new(
		math.clamp(own.X, min.X + half, math.max(max.X - half, min.X + half)),
		math.clamp(own.Y, min.Y + half, math.max(max.Y - half, min.Y + half))
	)
end

return table.freeze(PerfumeBeatRules)
