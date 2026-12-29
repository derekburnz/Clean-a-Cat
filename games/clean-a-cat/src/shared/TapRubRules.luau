--!strict
-- TapRubRules (switch tapRub, issue 5169; Derek 2026-12-29: "worry more about fully fixing funnel drop offs"). New
-- players leave in the middle of a wash, most in the scrub, then the foam, then the brush: the three steps where only
-- a drag did anything. Timed with the real ScrubController, 90 seconds of taps on the mud never moved the bar, and the
-- "hold to clean" hand that comes after a tap showed a press held in place, which does nothing there either. The
-- rinse, where a press alone works, loses far fewer. With the switch on:
--   * a tap on the cat in those steps counts as a short rub of TRAVEL studs at that spot. A press that rubbed already
--     counts nothing more, so a player who rubs washes exactly as before
--   * two taps count at most every GAP seconds, so the fastest tapping is slower than an easy rub (Derek 2026-12-09:
--     mud takes real scrubbing)
--   * the hand rubs in those steps, in the way the step is worked, and stays a press and hold in the rinse
-- A press held still goes on doing nothing by itself: no step is ever a wait. Pure; ScrubController.tapped counts the
-- taps and UI/HUD/PressHint draws the hand.
--
--   TapRubRules.counts(on, moved, since) -> boolean       did this press count as a tap?
--   TapRubRules.rubs(step) -> boolean                     is `step` (WashMeter's name) worked by rubbing?
--   TapRubRules.hand(step, t) -> (x, y)                   the rubbing hand's offset, in hand sizes
local TapRubRules = {}

TapRubRules.FLAG = "tapRub"
TapRubRules.TRAVEL = 0.6 -- studs of rubbing a tap is worth: about three taps a mud patch, two a brush stroke
TapRubRules.STILL = 0.3 -- studs: a press that ends this near where it began, and rubbed no further, was a tap
TapRubRules.GAP = 0.2 -- seconds from one tap that counts to the next
TapRubRules.LOOP = 1.1 -- seconds a loop of the hand takes
TapRubRules.REACH = 0.45 -- of the hand's size: how far it rubs from its spot

local RUBBED = table.freeze({ scrub = true, lather = true, brush = true }) :: { [string]: boolean }

-- `moved` is the studs the press rubbed on the cat, `since` the seconds since the last tap that counted.
function TapRubRules.counts(on: boolean, moved: number, since: number): boolean
	return on and moved <= TapRubRules.STILL and since >= TapRubRules.GAP
end

function TapRubRules.rubs(step: string?): boolean
	return step ~= nil and RUBBED[step] == true
end

-- Circles for the scrub and the foam, up and down the fur for the brush; still for any other step.
function TapRubRules.hand(step: string?, t: number): (number, number)
	if not TapRubRules.rubs(step) or t ~= t then
		return 0, 0
	end
	local a = (t % TapRubRules.LOOP) / TapRubRules.LOOP * 2 * math.pi
	if step == "brush" then
		return 0, -math.cos(a) * TapRubRules.REACH
	end
	return math.cos(a) * TapRubRules.REACH, math.sin(a) * TapRubRules.REACH
end

return table.freeze(TapRubRules)
