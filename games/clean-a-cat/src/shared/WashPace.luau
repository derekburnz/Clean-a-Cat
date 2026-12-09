--!strict
-- WashPace: how much work each wash step takes, behind the switch washPace (issue 865). The owner on 2026-11-26,
-- after a playtest: "the brushing fur minigame goes way too fast they should take around 4-5 seconds each
-- minigame". With the switch off every step keeps its old amount; on, each one asks for about 4 to 5 seconds from a
-- normal player (Design-Agent's estimates in docs/design/clean-a-cat/tuning.md), the scrub too (it was about 8, with
-- the scrubFeel switch's two passes a patch). Pure, so tests/specs/WashPace.spec.luau covers it.
local ScrubRules = require(script.Parent:WaitForChild("ScrubRules"))
local SpaRules = require(script.Parent:WaitForChild("SpaRules"))
local WashDraft = require(script.Parent:WaitForChild("WashDraft"))

local WashPace = {}

WashPace.FLAG = "washPace"

export type Pace = {
	brushStrokes: number, -- strokes that brush the tangles out with the hand brush
	strokeGap: number, -- seconds between two strokes that count (client only)
	swirlTravel: number, -- studs of rubbing that lather the bath foam on (and swirl it off without the shower)
	rinseReach: number, -- sponge reaches round the finger that the shower pops foam within
	clawHold: number, -- seconds a paw is held to clip it
	rubToClear: number, -- studs of sponge over a mud patch to clear it, with the switch scrubFeel
}

WashPace.OFF = table.freeze({
	brushStrokes = SpaRules.BRUSH_STROKES, -- 3
	strokeGap = SpaRules.MIN_STROKE_GAP, -- 0.2
	swirlTravel = WashDraft.SWIRL_TRAVEL, -- 12
	rinseReach = WashDraft.RINSE_REACH, -- 1.6
	clawHold = WashDraft.CLAW_HOLD, -- 0.5
	rubToClear = ScrubRules.RUB_TO_CLEAR_PACED, -- 3.6
}) :: Pace

WashPace.ON = table.freeze({
	brushStrokes = 8, -- 7 gaps of 0.45 s is a 3.2 s floor; about 4.5 s at a normal stroke
	strokeGap = 0.45,
	swirlTravel = 26, -- about 4.5 s of rubbing, double the old
	rinseReach = 1, -- a narrower spray, so the rinse is a sweep over the whole cat
	clawHold = 0.8, -- four paws at 0.8 s plus the moves between is about 4.5 s
	rubToClear = 2, -- a little over one pass a patch: the scrub's about 8 s becomes about 4.5 s
}) :: Pace

-- (switch starterSlow, issue 1721 part B, was 1727) Derek on 2026-12-04 asked for the starter tools to be slower,
-- so the first tool bought is felt. Design-Agent's table: with nothing bought a hand step goes from about 4.5 s to
-- about 6 s, and back to today's pace with the tool. The scrub and the lather come back with Bubble Soap (SOAP); the
-- brush with the Pro Brush, which keeps its 6 strokes. The cat also turns twice in the scrub, the lather and the
-- rinse until Bubble Soap is owned (WashSidesRules). Suds and the tutorial's customers keep today's numbers, so the
-- first minute is no longer. Needs washPace: the old amounts (washPace off) are left alone.
WashPace.SLOW_FLAG = "starterSlow"
WashPace.SOAP = "BubbleSoap" -- ToolRules id
WashPace.SLOW = table.freeze({
	brushStrokes = 10, -- was 8
	strokeGap = WashPace.ON.strokeGap,
	swirlTravel = 34, -- was 26
	rinseReach = WashPace.ON.rinseReach,
	clawHold = WashPace.ON.clawHold,
	rubToClear = 2.6, -- was 2
}) :: Pace
WashPace.SLOW_TURNS = 2 -- turns in a step, at a third and two thirds of its bar; 1 at a half today

-- (switch brushQuick, issue 2599) Derek on dev, 2026-12-09: "the brush the fur minigame takes a little too long feels
-- tedious". With the switch every cat's brushing takes QUICK_SHARE of its strokes, rounded up, never under
-- QUICK_LEAST: the hand brush's 8 becomes 5 (about 2.5 s), a slow starter cat's 10 becomes 6, the Pro Brush's 6
-- becomes 4. The server counts the strokes, so it is the server that cuts them; the client is told in CatReady.
WashPace.QUICK_FLAG = "brushQuick"
WashPace.QUICK_SHARE = 0.6
WashPace.QUICK_LEAST = 2

-- (brushQuick) The brush strokes of a cat whose strokes were worked out as `strokes`, with the switch read by `isOn`.
function WashPace.quickStrokes(strokes: number, isOn: ((flag: string) -> boolean)?): number
	if isOn == nil or not isOn(WashPace.QUICK_FLAG) or strokes ~= strokes then
		return strokes
	end
	return math.max(
		math.min(strokes, WashPace.QUICK_LEAST),
		math.ceil(strokes * WashPace.QUICK_SHARE - 1e-9)
	)
end

-- The most strokes any cat's brushing can take; the client trusts no more than this from the server.
WashPace.MAX_STROKES =
	math.max(WashPace.ON.brushStrokes, WashPace.OFF.brushStrokes, WashPace.SLOW.brushStrokes)

function WashPace.pace(isOn: ((flag: string) -> boolean)?): Pace
	return if isOn ~= nil and isOn(WashPace.FLAG) then WashPace.ON else WashPace.OFF
end

-- A better brush's strokes (`fewer` of the old hand brush's 3) when the hand brush takes `base`: the same share,
-- rounded up, so the Pro Brush's 2 of 3 is 6 of 8.
function WashPace.toolStrokes(fewer: number, base: number): number
	return math.max(1, math.ceil(fewer * base / SpaRules.BRUSH_STROKES - 1e-9))
end

-- (starterSlow) Whether a cat's hand steps are the slower starter ones: both switches on and not an `eased` cat (the
-- kitten, or one of the tutorial's customers). The server decides it as the cat goes into the tub and tells the client.
function WashPace.slow(isOn: ((flag: string) -> boolean)?, eased: boolean): boolean
	return not eased and isOn ~= nil and isOn(WashPace.FLAG) and isOn(WashPace.SLOW_FLAG)
end

-- (starterSlow) The brush strokes of a cat whose strokes were worked out as `strokes` (ToolRules.brushStrokes): a
-- slow cat brushed with the hand brush takes SLOW's; a better brush keeps its own count. Safe to run twice.
function WashPace.slowStrokes(strokes: number, slow: boolean): number
	if slow and strokes == WashPace.ON.brushStrokes then
		return WashPace.SLOW.brushStrokes
	end
	return strokes
end

-- (starterSlow) The scrub's and the lather's amounts for a cat: SLOW's for a slow cat until Bubble Soap is owned,
-- else pace(isOn).
function WashPace.hand(isOn: ((flag: string) -> boolean)?, slow: boolean, ownsSoap: boolean): Pace
	if slow and not ownsSoap then
		return WashPace.SLOW
	end
	return WashPace.pace(isOn)
end

-- (starterSlow) How many times the cat turns in the scrub, the lather and the rinse: SLOW_TURNS for a slow cat until
-- Bubble Soap is owned, else 1.
function WashPace.turns(slow: boolean, ownsSoap: boolean): number
	return if slow and not ownsSoap then WashPace.SLOW_TURNS else 1
end

return table.freeze(WashPace)
