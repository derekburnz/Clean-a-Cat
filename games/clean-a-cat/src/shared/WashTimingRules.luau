--!strict
-- WashTimingRules: the server's own check that a wash was done by hand (switch washTimeFloor, issue 3009, research
-- #2949). The grade comes from server-timed seconds, but the server sees only three hops of a wash: the scrub
-- (ReportScrubbed), the brush strokes (ReportBrushStroke) and the bow. A changed client could send them in a burst.
-- These floors sit under the fastest honest wash measured on phones in Studio (#2949: about 1 s a step, the photo
-- less), so a real player never loses a star; a wash under them is "rushed" and paid as a slow one. Nothing is
-- refused: a stroke that arrives early still counts (packets can arrive bunched), so a cat never gets stuck.
-- Pure, so tests/specs/WashTimingRules.spec.luau covers it.
local HeartRules = require(script.Parent:WaitForChild("HeartRules"))

local WashTimingRules = {}

WashTimingRules.FLAG = "washTimeFloor"
WashTimingRules.STEP_FLOOR = 1.0 -- seconds a hand step on average, the whole wash; fastest honest step about 1 s
WashTimingRules.SCRUB_FLOOR = 0.5 -- seconds from the tub to the scrub report: half the fastest scrub measured (about 1 s,
-- #2949), for the best sponge and soap; a burst client still reads about 0 s, and STEP_FLOOR covers the rest
WashTimingRules.STROKE_GAP = 0.15 -- seconds a gap between brush strokes, over the whole brushing; the client sends
-- no faster than SpaRules.MIN_STROKE_GAP (0.2), so lag that bunches two strokes is absorbed by the others

-- Was the scrub reported too soon after the cat went into the tub? `washFrom` nil (not in a tub) is never rushed.
function WashTimingRules.scrubRushed(washFrom: number?, now: number): boolean
	if washFrom == nil then
		return false
	end
	return now - washFrom < WashTimingRules.SCRUB_FLOOR
end

-- Did `strokes` brush strokes, the first at `first` and the last at `last`, come too fast? Measured over the whole
-- brushing, never one gap, so a single bunched pair is fine.
function WashTimingRules.brushRushed(first: number?, last: number, strokes: number): boolean
	if first == nil or strokes < 2 then
		return false
	end
	return last - first < (strokes - 1) * WashTimingRules.STROKE_GAP
end

-- The seconds the grade and the stars should see. A rushed wash, or one under STEP_FLOOR a step, gives 0, which every
-- grade reads as too fast to be a hand wash (no speed stars, grade 1). Any other wash is held at least at
-- HeartRules.MIN_STEP_SECONDS a step, so the old 2 s floor, above the fastest honest step, no longer takes a star.
function WashTimingRules.graded(seconds: number, steps: number, rushed: boolean): number
	local count = math.max(steps, 1)
	if rushed or seconds ~= seconds or seconds < WashTimingRules.STEP_FLOOR * count then
		return 0
	end
	return math.max(seconds, HeartRules.MIN_STEP_SECONDS * count)
end

return WashTimingRules
