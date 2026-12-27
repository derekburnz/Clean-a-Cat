--!strict
-- WashFinalRules (switch washFinal, issue 3214, round 6 of the wash loop polish; Derek 2026-12-15: "the fun part of
-- the game is meant to be the most polished frictionless experience"): the three things Sync's round 6 timing run
-- still saw inside the wash (docs/playtests/2026-12-15-wash-loop-timing-r6.md). Pure numbers and rules; client only.
-- The server counts the same brush strokes (5, or 6 for a slow starter cat) and its checks (WashTimingRules, the
-- rate limits) are unchanged; nothing here makes a wash faster than washTrim did. Needs washTrim and barsNeverStick
-- (with brushParts, washMeter) for the brush, printTick, quickPrint, quickerPrint, washNoWait and loopQuick for the
-- photo, clawSnip and stepsFinish for the claws.
--
-- Brush (full in 3 swipes from 0, and 85% full from the rinse drag). Why, from the code: with washTrim a stroke takes
-- 1.25 studs, so a swipe over the whole cat (1.75 studs or more) counted one stroke on the way and a second one
-- when it ended (the 0.5 studs left over made the lift's share); and a drag that began in the rinse went on as
-- brushing the moment the brush step opened. With the switch on:
--   * one swipe is one stroke: after a swipe's first stroke the next one in the same swipe takes AGAIN_TRAVEL studs
--     (a scribble back and forth still moves the bar), no more than KEEP of a stroke is carried over a counted
--     stroke, and a swipe's end counts only when the swipe has counted nothing yet
--   * brushing counts only on a press that began in the brush step: a press that scrubbed, lathered or rinsed never
--     brushes, however long it is held
--     (switch brushHold, issue 4728, takes this back: BrushHoldRules)
--
-- Photo (1.39 to 1.45 s to the card, and no print seen). Why, from the code: the beat spent 0.62 s on blinks and the
-- flash, the print then ticked 0.6 s with the cat's poof starting 0.15 s into it and the card drawn over its second
-- half; and the printed card lay flat, 0.45 studs out of the camera's back, which points at the screen's side. With
-- the switch on the lead-in is LEAD (two quick blinks, the flash, the print from 0.22 s), the print ticks over the
-- 0.84 s of quickerPrint and is seen whole, the cat leaves LEAVE_BEFORE before its end and the card draws
-- CARD_BEFORE before it: 1.06 s after the snap. The printed card stands up out of the camera's top, its face to the
-- player (CARD wide and tall at most, OUT of it out of the body, leaning LEAN degrees back).
--
-- Claws (about 1 claw in 8 moved off its tap spot). Why, from the code: the close-up was taken again from the claws
-- still long every time a paw was done and whenever they had moved 0.15 studs, so it slid to the other paw mid-step,
-- and the first shot was taken while the cat still shook off the rinse. With the switch on the shot is taken once,
-- on every claw, from the cat at rest, and taken again only when the cat itself stands somewhere new (TURN degrees
-- or MOVE studs from where the shot was taken, and still since the last look). While the camera eases in (SETTLE
-- seconds from the shot) a tap that lands on no claw snips the claw nearest it, so no tap is lost to the move.
--
--   WashFinalRules.strokeTravel(on, counted, old) -> number     studs of brushing for the swipe's next stroke
--   WashFinalRules.keep(on, pool) -> number                     the brush pot (in strokes) after a counted stroke
--   WashFinalRules.lifts(on, counted) -> boolean                may this swipe's end count as a stroke?
--   WashFinalRules.brushes(on, press, workPress) -> boolean     may brushing on this press count?
--   WashFinalRules.printSeconds(on, full, old) -> number        seconds the print ticks out
--   WashFinalRules.leaveBefore(on, old) -> number               seconds before the print's end the cat leaves
--   WashFinalRules.cardBefore(on, old) -> number                seconds before the print's end the card draws
--   WashFinalRules.cardSize(depth, height) -> (number, number)  the upright print's width and height in a body
--   WashFinalRules.keepShot(on, has) -> boolean                 does the claw close-up stay when a paw is done?
--   WashFinalRules.retake(anchor, anchorLook, last, lastLook, now, nowLook) -> boolean   take the shot again?
--   WashFinalRules.forgives(on, since) -> boolean               does a claw tap that missed snip the nearest claw?
local WashFinalRules = {}

WashFinalRules.FLAG = "washFinal"

-- The brush
WashFinalRules.AGAIN_TRAVEL = 3.75 -- studs: three strokes' worth, so a second stroke needs about 4 studs in one swipe
WashFinalRules.KEEP = 0.25 -- of a stroke; under WashTrimRules.LIFT_SHARE, so what is kept never counts by itself

-- The photo
export type Lead = { blinks: { number }, blinkOn: number, flashAt: number, printAt: number }
WashFinalRules.LEAD = table.freeze({
	blinks = table.freeze({ 0, 0.09 }),
	blinkOn = 0.06,
	flashAt = 0.16,
	printAt = 0.22,
}) :: Lead
WashFinalRules.LEAVE_BEFORE = 0.25
WashFinalRules.CARD_BEFORE = 0
WashFinalRules.CARD = Vector2.new(0.6, 0.72) -- studs wide and tall: a small instant photo
WashFinalRules.FIT = 0.9 -- of the body's depth and height the card may take, so it starts hidden inside
WashFinalRules.OUT = 0.8 -- of the card's height ends out of the top
WashFinalRules.LEAN = 20 -- degrees the card leans back, towards a view from above

-- The claws
WashFinalRules.MOVE = 0.15 -- studs (StepsFinishRules.REFRAME)
WashFinalRules.TURN = 8 -- degrees
WashFinalRules.STILL = 0.02 -- studs between two looks that still count as standing still
WashFinalRules.STILL_TURN = 1 -- degrees
WashFinalRules.SETTLE = 0.75 -- seconds: WashCamera.SECONDS (0.6) and a little

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

-- `counted`: strokes this swipe has counted so far. Never less than `old`.
function WashFinalRules.strokeTravel(on: boolean, counted: number, old: number): number
	if not on or counted < 1 then
		return old
	end
	return math.max(WashFinalRules.AGAIN_TRAVEL, old)
end

function WashFinalRules.keep(on: boolean, pool: number): number
	if not on or not finite(pool) then
		return pool
	end
	return math.clamp(pool, 0, WashFinalRules.KEEP)
end

function WashFinalRules.lifts(on: boolean, counted: number): boolean
	return not on or counted < 1
end

-- `press` numbers the press held now, `workPress` the last press that did another step's work.
function WashFinalRules.brushes(on: boolean, press: number, workPress: number): boolean
	return not on or press ~= workPress
end

-- `full` is quickerPrint's print (0.84 s), `old` what the other switches made of it.
function WashFinalRules.printSeconds(on: boolean, full: number, old: number): number
	return if on and finite(full) and full > 0 then full else old
end

function WashFinalRules.leaveBefore(on: boolean, old: number): number
	return if on then WashFinalRules.LEAVE_BEFORE else old
end

function WashFinalRules.cardBefore(on: boolean, old: number): number
	return if on then WashFinalRules.CARD_BEFORE else old
end

-- The upright print inside a camera body `depth` studs deep and `height` high.
function WashFinalRules.cardSize(depth: number, height: number): (number, number)
	local wide, tall = WashFinalRules.CARD.X, WashFinalRules.CARD.Y
	if finite(depth) and depth > 0 then
		wide = math.min(wide, depth * WashFinalRules.FIT)
	end
	if finite(height) and height > 0 then
		tall = math.min(tall, height * WashFinalRules.FIT)
	end
	return wide, tall
end

function WashFinalRules.keepShot(on: boolean, has: boolean): boolean
	return on and has
end

local function degrees(a: Vector3, b: Vector3): number
	if a.Magnitude < 1e-6 or b.Magnitude < 1e-6 then
		return 0
	end
	return math.deg(math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1)))
end

-- The cat stood at `anchor` facing `anchorLook` when the shot was taken, at `last` facing `lastLook` at the look
-- before this one, and stands at `now` facing `nowLook`. True when it stands somewhere new and has stopped moving.
function WashFinalRules.retake(
	anchor: Vector3,
	anchorLook: Vector3,
	last: Vector3,
	lastLook: Vector3,
	now: Vector3,
	nowLook: Vector3
): boolean
	local still = (now - last).Magnitude <= WashFinalRules.STILL
		and degrees(nowLook, lastLook) <= WashFinalRules.STILL_TURN
	if not still then
		return false
	end
	return (now - anchor).Magnitude > WashFinalRules.MOVE
		or degrees(nowLook, anchorLook) > WashFinalRules.TURN
end

-- `since`: seconds since the claw close-up was taken.
function WashFinalRules.forgives(on: boolean, since: number): boolean
	return on and finite(since) and since >= 0 and since <= WashFinalRules.SETTLE
end

return table.freeze(WashFinalRules)
