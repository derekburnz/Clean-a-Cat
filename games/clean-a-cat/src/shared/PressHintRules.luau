--!strict
-- PressHintRules (switch pressHand, issue 2597; Derek 2026-12-09: "if the player is on top of the cat with the proper
-- tool but not clicking show them a click down hand"). While a wash hand step is under way and the pointer rests on
-- the cat with the step's tool but no button or finger is down, a small hand presses down there to say "hold to clean".
-- On a mouse the rest is the hover; on a phone, which has no hover, it is the spot where a finger lifted off the cat.
-- The hand goes the moment the player presses. Pure, so tests/specs/PressHintRules.spec.luau covers it; UI/HUD/PressHint
-- draws it and ScrubController says where the pointer rests (ScrubController.restingOnCat).
local PressHintRules = {}

PressHintRules.FLAG = "pressHand"
PressHintRules.WAIT = 0.6 -- seconds resting on the cat before the hand shows (a pointer passing over shows nothing)
PressHintRules.FADE = 0.2 -- seconds the hand takes to fade in
PressHintRules.LOOP = 1.2 -- seconds per press: down, hold, up
PressHintRules.DIP = 0.18 -- of the hand's size: how far it pushes in at the bottom of a press

-- Whether the hand shows: resting on the cat (`restSince` the moment the rest began, nil when not resting) for at least
-- WAIT, with nothing pressed and no window open.
function PressHintRules.due(
	restSince: number?,
	now: number,
	pressing: boolean,
	covered: boolean
): boolean
	if restSince == nil or pressing or covered then
		return false
	end
	return now - restSince >= PressHintRules.WAIT
end

-- How pressed the hand is `t` seconds into its showing, 0 (lifted) to 1 (pushed in): it eases down over the first
-- third of each loop, holds through the middle, and lifts over the last third, so it reads as press and hold, not a tap.
function PressHintRules.pressed(t: number): number
	local f = (t % PressHintRules.LOOP) / PressHintRules.LOOP
	if f < 1 / 3 then
		local k = f * 3
		return k * k * (3 - 2 * k)
	elseif f < 2 / 3 then
		return 1
	end
	local k = (f - 2 / 3) * 3
	return 1 - k * k * (3 - 2 * k)
end

-- How see-through the hand is (0 solid, 1 gone) `t` seconds into its showing: it fades in over FADE to `strongest`.
function PressHintRules.seeThrough(t: number, strongest: number): number
	local fade = math.clamp(t / PressHintRules.FADE, 0, 1)
	return 1 - (1 - strongest) * fade
end

return table.freeze(PressHintRules)
