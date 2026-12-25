--!strict
-- HeartRules: the heart bar over each waiting customer's cat, and the wash pay formula (switch heartBar, issue 507;
-- the owner on the plan page, 2026-11-25: pay is "a base money amount" multiplied by "how fast you cleaned them (stars
-- received), how long the cat waited ... within the first 10% of heart bar it should be a big bonus ... no penalty if
-- it was above another certain amount ... and how dirty there were", and waiting cats get "grumpy and leave after bar
-- is fully empty").
--
-- A customer's bar starts full when they join the line and empties over `lasts` seconds of server time. Picked while
-- at least 1 - EARLY_SHARE of it is left, the wash pays EARLY_TIMES; any other wait costs nothing. At empty the
-- customer leaves with their cat and that job is lost; nothing else is taken. In a save's first minutes of play the
-- bars are long and stop at a sliver, so a new player on a phone never loses a cat; nothing drains before the spa's
-- first serve (the tutorial). Nothing is ever sold to keep or bring back a cat, and no price shows on a leaving cat.
--
-- The wash grade is the "stars received": 1 to 3 by the seconds per step the wash took, each with a pay multiplier.
-- Pay = base x grade x early x dirt, rounded once (tuning section 3), then the stations' bonus and the tip.
-- The numbers are Design-Agent's starting values in docs/design/clean-a-cat/tuning.md, sections 3 and 4.
-- Pure, so tests/specs/HeartRules.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local DirtRules = require(script.Parent:WaitForChild("DirtRules"))

local HeartRules = {}

HeartRules.FLAG = "heartBar"
HeartRules.SPACING_FLAG = "barSpacing" -- spacedSince is used only while this is on (issue 573)
-- A waiting customer's bar, full to empty, by rarity (tuning heart.seconds): rarer cats are a bit more urgent.
HeartRules.SECONDS = table.freeze({
	Common = 150,
	Uncommon = 140,
	Rare = 120,
	Epic = 100,
	Legendary = 90,
	Special = 240, -- heart.seconds.special
}) :: { [string]: number }
-- (switch benchSix, issue 1247; Derek 2026-11-30: "make cats leave faster so maybe it rotates through customers more
-- often") Shorter bars once the first minutes are over (tuning heart.seconds, Design 2026-11-30); specials as before.
HeartRules.SHORT_FLAG = "benchSix"
HeartRules.SHORT_SECONDS = table.freeze({
	Common = 90,
	Uncommon = 85,
	Rare = 75,
	Epic = 65,
	Legendary = 60,
	Special = 240,
}) :: { [string]: number }
-- (switch washPause, issue 1247: "Patience bar should stop when starting wash") While the player's own tub holds a cat
-- being washed, every waiting bar stands still; the server moves each start on by the time it stood.
HeartRules.PAUSE_FLAG = "washPause"
-- The hold's cap (Design on #1247, 2026-11-30): it ends HOLD_IDLE seconds after the player's last wash input, and it
-- never holds one cat's line more than HOLD_MAX seconds in all, so a cat left in the tub never freezes the line.
HeartRules.HOLD_IDLE = 20
HeartRules.HOLD_MAX = 120
-- (switch holdWhileWashing, issue 3144; Sync's timing run, 2026-12-15: a child-speed scrub of about 2 minutes let all
-- 3 waiting cats leave) A slow player who keeps touching the wash keeps the line for up to HOLD_MAX_LONG seconds a
-- cat. The idle rule is unchanged: a cat left in the tub with no input still lets the line move after HOLD_IDLE.
-- Needs washPause on (the hold itself).
HeartRules.LONG_FLAG = "holdWhileWashing"
HeartRules.HOLD_MAX_LONG = 240
-- Whether the bars may stand still now: the last wash input (server time; nil: none yet, the cat's hold start counts)
-- within HOLD_IDLE and this cat's hold so far under HOLD_MAX (HOLD_MAX_LONG with `long`, holdWhileWashing).
-- With `idle` (holdPauses) the idle rule is that many seconds in place of HOLD_IDLE.
function HeartRules.holds(
	now: number,
	lastInput: number?,
	heldSeconds: number,
	holdFrom: number,
	long: boolean?,
	idle: number?
): boolean
	local since = now - (lastInput or holdFrom)
	local cap = if long then HeartRules.HOLD_MAX_LONG else HeartRules.HOLD_MAX
	return since <= (idle or HeartRules.HOLD_IDLE) and heldSeconds < cap
end
-- (switch holdPauses, issue 3165; Sync's timing run round 3, 2026-12-15: with holdWhileWashing on, cats still left in
-- long washes, while the recap was up, and at join before any wash) The game's own pauses hold the bars too. Each
-- phase between washes starts on a player action (the photo, Next cat, a take) or on join, and holds the bars at most
-- PAUSE_MAX seconds (JOIN_MAX before the session's first take), so an idle player still sees the line move:
--   "done": the washed cat waits in the tub while the recap (and any card after it) is up
--   "door": Next cat pressed, the front customer holds the next cat until the take
--   "arms": the cat in the player's arms on the way to the tub
--   "none": no cat out yet (join)
-- During the wash itself the idle rule is PAUSE_IDLE in place of HOLD_IDLE, as a press on a wash button, a stuck
-- step or a camera move can leave more than 20 s between counted touches. Needs washPause on (the hold itself).
HeartRules.PAUSES_FLAG = "holdPauses"
HeartRules.PAUSE_IDLE = 30
HeartRules.PAUSE_MAX = 45
HeartRules.JOIN_MAX = 60
export type Phase = "wash" | "done" | "door" | "arms" | "none"
-- The phase of a player's spa: their cat (nil: none out), whether it is still being carried (at the door or in the
-- arms) and its stage.
function HeartRules.phase(hasCat: boolean, carried: string?, stage: string?): Phase
	if not hasCat then
		return "none"
	elseif carried == "door" then
		return "door"
	elseif carried ~= nil then
		return "arms"
	elseif stage == "done" then
		return "done"
	end
	return "wash"
end
-- Whether a phase between washes may still hold the bars after `heldSeconds` of holding; `taken`: the player has
-- taken a cat this session (before that, join gets JOIN_MAX).
function HeartRules.holdsPause(phase: Phase, heldSeconds: number, taken: boolean): boolean
	if phase == "wash" then
		return false
	end
	local cap = if not taken and (phase == "none" or phase == "door")
		then HeartRules.JOIN_MAX
		else HeartRules.PAUSE_MAX
	return heldSeconds < cap
end
-- (switch emptyLeaves, issue 4633; Derek 2026-12-25: "Some cats hit 0 patience and they just get stuck on 0") A bar
-- on its last bit is not held: held at under 1% it was drawn empty for a whole wash and the cat never left. With
-- LAST_SHARE or less left it runs out, a few seconds at most, and the customer leaves; every other bar is held.
HeartRules.EMPTY_FLAG = "emptyLeaves"
HeartRules.LAST_SHARE = 0.05
-- Whether a bar that had this much left when the hold last looked runs on through the hold.
function HeartRules.runsOut(since: number, lasts: number, heldAt: number): boolean
	return HeartRules.left(since, lasts, heldAt) <= HeartRules.LAST_SHARE
end
HeartRules.FIRST_SPECIAL_SECONDS = 600 -- heart.seconds.firstSpecial: the scripted first visitor, "so nobody rushes"
HeartRules.FIRST_MINUTES_SECONDS = 240 -- every bar while the save has played less than FIRST_MINUTES
HeartRules.FIRST_MINUTES = 10 * 60 -- seconds of play
-- Before NO_LEAVE_BEFORE seconds of play a bar stops at SLIVER: the cat stays grumpy but never leaves (heart.noLeaveBefore).
HeartRules.NO_LEAVE_BEFORE = 10 * 60
HeartRules.SLIVER = 0.03
HeartRules.EARLY_SHARE = 0.1 -- picked within this share of the bar: the early bonus
HeartRules.EARLY_TIMES = 1.25 -- tuning pay.early
HeartRules.GRUMPY_AT = 0.3 -- the cat looks grumpy once this share of its bar or less is left
HeartRules.FILL_ATTRIBUTE = "HeartFill" -- number 0 to 1 on each waiting customer's figure, for the mood poses

-- The wash grade (tuning pay.starTimes): 3 stars at GRADE_STEP_SECONDS[1] seconds or less per hand step on average,
-- 2 at [2] or less, else 1. A slow wash is never a cut (tuning pay.stars).
HeartRules.GRADE_STEP_SECONDS = table.freeze({ 12, 20 }) :: { number }
HeartRules.GRADE_TIMES = table.freeze({ 1, 1.1, 1.2 }) :: { number } -- by grade 1, 2, 3 (tuning pay.stars)
-- Suds and a new spa's first TUTORIAL_STARS_CUSTOMERS customers always get 3 stars (tuning pay.starsTutorial).
HeartRules.TUTORIAL_STARS_CUSTOMERS = 2

-- (switch barsFaster, issue 4183; Derek 2026-12-23: "make the patient bars like 30% faster") Every rarity's bar, and
-- the first minutes' bar, drains FAST_TIMES as fast: its length divided by it, to a whole second (Common 90 to 69,
-- Uncommon 85 to 65, Rare 75 to 58, Epic 65 to 50, Legendary 60 to 46, the first minutes 240 to 185). A special
-- visitor's bar too (Derek, 2026-12-23: "rush a special its fine"): 240 to 185, the first one's 600 to 462. Nothing
-- else moves: before NO_LEAVE_BEFORE no cat leaves, and the wash and its pauses still hold every bar.
HeartRules.FAST_FLAG = "barsFaster"
HeartRules.FAST_TIMES = 1.3

-- A bar of `seconds` with barsFaster: FAST_TIMES as fast, to a whole second.
function HeartRules.faster(seconds: number): number
	return math.floor(seconds / HeartRules.FAST_TIMES + 0.5)
end

-- How long a customer with a cat of `name` joining the line now waits at most, after `played` seconds of play.
-- With `short` (benchSix) the shorter bars after the first minutes; with `fast` (barsFaster) FAST_TIMES as fast.
function HeartRules.lasts(name: string, played: number, short: boolean?, fast: boolean?): number
	local rarity = CatRules.rarityOf(name) or "Common"
	local table_ = if short then HeartRules.SHORT_SECONDS else HeartRules.SECONDS
	local seconds = if played < HeartRules.FIRST_MINUTES
		then HeartRules.FIRST_MINUTES_SECONDS
		else table_[rarity] or table_.Common
	return if fast then HeartRules.faster(seconds) else seconds
end

-- How much of the bar is left, 1 (full) to 0 (empty), `now` for a customer who joined at `since`. A bar of no length
-- (a customer whose cat is already taken) stays full.
function HeartRules.left(since: number, lasts: number, now: number): number
	if lasts <= 0 then
		return 1
	end
	return math.clamp(1 - (now - since) / lasts, 0, 1)
end

-- What the bar shows after `played` seconds of play: before NO_LEAVE_BEFORE it never drops under SLIVER.
function HeartRules.shown(since: number, lasts: number, now: number, played: number): number
	local left = HeartRules.left(since, lasts, now)
	if played < HeartRules.NO_LEAVE_BEFORE then
		return math.max(left, HeartRules.SLIVER)
	end
	return left
end

-- Extra seconds of grace per place in the line when the first minutes end (tuning heart.releaseStagger), so the cats
-- held on the sliver leave one at a time.
HeartRules.RELEASE_STAGGER = 15

-- The start of a bar once the first minutes end (Review-QA on #543): a bar that sat at the sliver, or anywhere under
-- GRUMPY_AT, gets GRUMPY_AT of itself back, plus RELEASE_STAGGER seconds for each place after the first (`place`,
-- 1 at the front), so the cats that waited on the sliver do not all leave together. Any other bar keeps its start.
function HeartRules.graceSince(since: number, lasts: number, now: number, place: number?): number
	if HeartRules.left(since, lasts, now) >= HeartRules.GRUMPY_AT then
		return since
	end
	local stagger = HeartRules.RELEASE_STAGGER * math.max((place or 1) - 1, 0)
	return now - lasts * (1 - HeartRules.GRUMPY_AT) + stagger
end

-- The start of a bar of `lasts` seconds joining the line `now` behind a bar that ends at `aheadEnds` (nil for the
-- front): never before now, and late enough that it ends RELEASE_STAGGER seconds or more after the one ahead, so bars
-- that start in the same second (the line unpausing at the first serve, a returning save's line rolled on join) do
-- not all empty and leave together (Sync's bug hunt B2). A start after now shows a full bar until then.
function HeartRules.spacedSince(now: number, lasts: number, aheadEnds: number?): number
	if aheadEnds == nil then
		return now
	end
	return math.max(now, aheadEnds + HeartRules.RELEASE_STAGGER - lasts)
end

-- (switch barSpread, issue 2000; Sync-Agent in Studio, 2026-12-07: "some heart bars stay full for more than 2 minutes
-- while others drain fast"; Motion-FX found the cause.) spacedSince made every new bar end after the bar at the back
-- of the line, so a short bar behind a long one started minutes in the future and stood full all that time: a
-- Legendary's 60 s behind a Special's 240 s sat full for about 3 minutes. This rule keeps what the spacing is for
-- and no more: the bar starts now, and moves later only while its end would fall within RELEASE_STAGGER of another
-- bar's end (`ends`, every bar in the line), so no two customers leave together. A bar that ends well before or well
-- after the others starts now. Bars rolled in the same second still end a stagger apart, as before.
HeartRules.SPREAD_FLAG = "barSpread"

function HeartRules.spreadSince(now: number, lasts: number, ends: { number }): number
	local since = now
	-- each move clears one bar for good (the start only moves later), so one pass a bar and one more is enough
	for _ = 1, #ends + 1 do
		local moved = false
		for _, other in ends do
			if math.abs(since + lasts - other) < HeartRules.RELEASE_STAGGER then
				since = other + HeartRules.RELEASE_STAGGER - lasts
				moved = true
			end
		end
		if not moved then
			break
		end
	end
	return since
end

-- (switch barsMove, issue 4183; Derek 2026-12-23: "the lower tier cats don't seem to move at all") spreadSince keeps
-- two customers from leaving together by starting the new bar later, and a bar that starts later stands full and
-- still until then. Bars of one length meet most: most of a line is Common, and in a save's first minutes every bar
-- is the same, so on a join or after a wash the second, third and later Commons stood full for 15, 30, up to 75 s
-- while a lone Epic or Legendary beside them drained. With the switch on the bar starts now and is that much longer
-- instead: it ends at the same moment as before, so nobody leaves sooner or together, and it drains from its first
-- second. Returns the bar's length; `lasts` is its own length (SpaService keeps it as the order's span).
HeartRules.MOVE_FLAG = "barsMove"

function HeartRules.spreadLasts(now: number, lasts: number, ends: { number }): number
	return lasts + math.max(HeartRules.spreadSince(now, lasts, ends) - now, 0)
end

-- True once the bar is empty and the save has played NO_LEAVE_BEFORE: the customer leaves.
function HeartRules.gone(since: number, lasts: number, now: number, played: number): boolean
	return lasts > 0 and played >= HeartRules.NO_LEAVE_BEFORE and now - since >= lasts
end

-- True while a pick now still gets the early bonus.
function HeartRules.early(since: number, lasts: number, now: number): boolean
	return now - since <= lasts * HeartRules.EARLY_SHARE
end

export type Heart = { since: number, lasts: number, stops: boolean, paused: boolean, frozen: number? }

-- A card's heart bar as the server sent it beside the line ({ since, lasts, stops, paused, frozen? }), or nil.
-- `frozen` (washPause): the share left, held still while the player washes.
function HeartRules.cleanHeart(raw: unknown): Heart?
	if type(raw) ~= "table" then
		return nil
	end
	local t = raw :: { [number]: unknown }
	local since, lasts, stops, paused = t[1], t[2], t[3], t[4]
	if
		type(since) ~= "number"
		or since ~= since
		or type(lasts) ~= "number"
		or lasts ~= lasts
		or lasts < 0
		or lasts > 3600
	then
		return nil
	end
	local held = t[5]
	local frozen = if type(held) == "number" and held == held then math.clamp(held, 0, 1) else nil
	return {
		since = since,
		lasts = lasts,
		stops = stops == 1,
		paused = paused == 1,
		frozen = frozen,
	}
end

-- What a card's bar shows `now` (server time): full while paused, never under SLIVER while it stops.
function HeartRules.fill(heart: Heart, now: number): number
	if heart.paused then
		return 1
	end
	local held = heart.frozen
	local left = if held ~= nil then held else HeartRules.left(heart.since, heart.lasts, now)
	return if heart.stops then math.max(left, HeartRules.SLIVER) else left
end

-- No hand step takes less than this: a wash reported faster than MIN_STEP_SECONDS a step is not a hand wash, and
-- grades 1 (Review-QA on #543), so a client that rushes its reports gains nothing.
HeartRules.MIN_STEP_SECONDS = 2

-- The wash grade, 1 to 3 stars, for a wash of `steps` hand steps that took `seconds` of hand work.
function HeartRules.grade(seconds: number, steps: number): number
	local each = seconds / math.max(steps, 1)
	if each < HeartRules.MIN_STEP_SECONDS then
		return 1
	end
	for index, most in HeartRules.GRADE_STEP_SECONDS do
		if each <= most then
			return 4 - index
		end
	end
	return 1
end

export type Pay = {
	base: number, -- the rarity's coins for the wash
	speed: number, -- extra coins for the wash grade
	early: number, -- extra coins for picking the cat early
	dirt: number, -- extra coins for a dirtier cat
	coins: number, -- base + speed + early + dirt
	tip: number,
	stars: number, -- spa stars, by rarity
	grade: number, -- 1 to 3, the wash's stars (with fiveStars the score, 1 to 5)
}

export type Wash = {
	grade: number?, -- nil: no grade multiplier (switch off)
	-- (fiveStars, issue 1751) the grade's multiplier given outright (FiveStarRules.payTimes), `grade` then being the
	-- score, 1 to 5
	times: number?,
	early: boolean,
	dirt: number?, -- nil: no dirt multiplier (switch off)
}

-- What a customer's cat of `name` pays after `wash`: the base times each multiplier in turn, each step's extra kept
-- as its own amount so the recap lists one line per multiplier and the lines add up to the coins exactly. The tip
-- stays as it is.
function HeartRules.pay(name: string, wash: Wash): Pay
	local rarity = CatRules.pay(name)
	local scored = wash.times
	local grade = if scored
		then math.clamp(math.floor(wash.grade or 1), 1, 5)
		else math.clamp(wash.grade or 1, 1, #HeartRules.GRADE_TIMES)
	local gradeTimes = if scored
		then scored
		elseif wash.grade then HeartRules.GRADE_TIMES[grade]
		else 1
	local earlyTimes = if wash.early then HeartRules.EARLY_TIMES else 1
	local dirtTimes = if wash.dirt then DirtRules.PAY[DirtRules.clean(wash.dirt) or 1] else 1
	local function round(value: number): number
		return math.floor(value + 0.5)
	end
	local base = rarity.coins
	local afterSpeed = round(base * gradeTimes)
	local afterEarly = round(base * gradeTimes * earlyTimes)
	local afterDirt = round(base * gradeTimes * earlyTimes * dirtTimes)
	return {
		base = base,
		speed = afterSpeed - base,
		early = afterEarly - afterSpeed,
		dirt = afterDirt - afterEarly,
		coins = afterDirt,
		tip = rarity.tip,
		stars = rarity.stars,
		grade = grade,
	}
end

return table.freeze(HeartRules)
