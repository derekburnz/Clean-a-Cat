--!strict
-- WashTrimRules (switch washTrim, issue 3192, round 5 of the wash loop polish; Derek 2026-12-15: "the fun part of the
-- game is meant to be the most polished frictionless experience", and 2026-12-09: "the brush the fur minigame takes a
-- little too long feels tedious"): the last slow bits inside the wash that Sync's round 5 timing run saw
-- (docs/playtests/2026-12-15-wash-loop-timing-r5.md). Pure numbers; client only. The server still counts the same
-- brush strokes (5, or 6 for a slow starter cat, with brushQuick) and its checks (WashTimingRules, the rate limits)
-- are unchanged. Needs barsNeverStick (and brushParts, washMeter) for the brush and foam halves, washNoWait and
-- loopQuick for the photo half, clawSnip and stepsFinish for the claw half.
--
-- Brush (10 or 11 swipes from 0). Why: the server's count was already 5 or 6, but a counted stroke took 2.5 studs of
-- brushing on the cat, and one swipe across a cat is about 1.4 studs, so each stroke took two swipes. With the
-- switch on a stroke takes STROKE_TRAVEL studs, a swipe that ends (the finger lifts or slides off the cat) with
-- LIFT_SHARE of a stroke brushed counts as that stroke, and two strokes may count STROKE_GAP apart (it was 0.45 s):
-- one swipe is one stroke, so the bar is full in 5 or 6.
--
-- Foam (a slow wobbly drag sat at 96% for over 10 s). With the switch on, once the bar is FOAM_NEAR full the foam
-- finishes by itself FOAM_IDLE seconds after the rubbing stops, held or lifted.
--
-- Photo (the Photo! step to the recap card took 1.56 to 1.66 s: 0.4 s before the camera snapped, 0.62 s of blinks
-- and flash, 0.6 s of print with the card 0.1 s before its end). With the switch on the camera snaps SNAP_SECONDS
-- after it shows and the card draws CARD_BEFORE before the print's end, so the first half of the print is seen bare
-- and the rest beside the card: about 1.2 s.
--
-- Clip (8 presses a clawed cat). Each claw was a tap already (clawSnip); the step was slow because every claw needs
-- its own press. With the switch on a finger that slides on snips each long claw it passes, so one swipe over a paw
-- trims it: a claw is snipped when the finger has moved SLIDE_STEP pixels since the last snip and is within
-- SLIDE_SHARE of the tap radius of it. A tap on each claw works as before.
--
--   WashTrimRules.strokeTravel(on, old) -> number           studs of brushing that make a stroke
--   WashTrimRules.strokeGap(on, old) -> number              seconds between two strokes that count
--   WashTrimRules.liftPool(on, pool) -> number              the brush pot (in strokes) after a swipe ended
--   WashTrimRules.foamDone(on, fill, idle) -> boolean       does the foam finish by itself now?
--   WashTrimRules.snap(on, old) -> number                   seconds from the camera showing to its own snap
--   WashTrimRules.cardBefore(on, old) -> number             seconds before the print's end the recap card draws
--   WashTrimRules.slideSnips(on, moved, toClaw, radius) -> boolean   does a sliding finger snip the claw nearest it?
local WashTrimRules = {}

WashTrimRules.FLAG = "washTrim"
WashTrimRules.STROKE_TRAVEL = 1.25 -- studs; half the old 2.5, a little under one swipe across a cat
WashTrimRules.STROKE_GAP = 0.35 -- seconds; the server's own floor is WashTimingRules.STROKE_GAP (0.15)
WashTrimRules.LIFT_SHARE = 0.4 -- of a stroke: a swipe this long or longer counts when it ends (0.5 studs)
WashTrimRules.FOAM_NEAR = 0.85 -- of the foam bar
WashTrimRules.FOAM_IDLE = 0.4 -- seconds with no rubbing
WashTrimRules.SNAP_SECONDS = 0.15
WashTrimRules.CARD_BEFORE = 0.3
WashTrimRules.SLIDE_STEP = 12 -- pixels; claws sit about 10 px apart on a phone, so a tap that wobbles snips one
WashTrimRules.SLIDE_SHARE = 0.5 -- of the tap radius

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

-- Never more than it was.
function WashTrimRules.strokeTravel(on: boolean, old: number): number
	return if on then math.min(WashTrimRules.STROKE_TRAVEL, old) else old
end

function WashTrimRules.strokeGap(on: boolean, old: number): number
	return if on then math.min(WashTrimRules.STROKE_GAP, old) else old
end

-- A swipe ended with `pool` strokes' worth of brushing not yet counted: LIFT_SHARE of a stroke or more is a whole
-- one. A tap (nothing brushed) and a pot that already holds a stroke are left alone.
function WashTrimRules.liftPool(on: boolean, pool: number): number
	if not on or not finite(pool) then
		return pool
	end
	if pool >= WashTrimRules.LIFT_SHARE and pool < 1 then
		return 1
	end
	return pool
end

-- `fill` is the foam bar, 0 to 1; `idle` the seconds since the last rubbing counted.
function WashTrimRules.foamDone(on: boolean, fill: number, idle: number): boolean
	return on
		and finite(fill)
		and finite(idle)
		and fill >= WashTrimRules.FOAM_NEAR
		and idle >= WashTrimRules.FOAM_IDLE
end

function WashTrimRules.snap(on: boolean, old: number): number
	return if on then math.min(WashTrimRules.SNAP_SECONDS, old) else old
end

-- Never later than it was.
function WashTrimRules.cardBefore(on: boolean, old: number): number
	return if on then math.max(WashTrimRules.CARD_BEFORE, old) else old
end

-- The held finger has moved `moved` pixels since its press or its last snip and is `toClaw` pixels from the nearest
-- long claw; a tap lands within `radius` pixels (StepsFinishRules.tapRadius).
function WashTrimRules.slideSnips(
	on: boolean,
	moved: number,
	toClaw: number,
	radius: number
): boolean
	if not on or not finite(moved) or not finite(toClaw) or not finite(radius) then
		return false
	end
	return moved >= WashTrimRules.SLIDE_STEP and toClaw <= radius * WashTrimRules.SLIDE_SHARE
end

return table.freeze(WashTrimRules)
