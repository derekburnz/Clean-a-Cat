--!strict
-- ShowHowRules (switch washShowHow, issue 1232; Derek 2026-11-29: "show the hand movements as examples if a player
-- stops doing the action/hasn't started it for the first time so they can see what they need to do instead of sitting
-- there waiting"). When a wash step has gone a while with no progress, a see-through finger dot with the step's tool
-- plays the motion over the cat: small circles to scrub, long strokes down the fur to brush, a tap on the camera for
-- the photo. It goes on the first touch or the first bit of progress. Pure, so tests/specs/ShowHowRules.spec.luau
-- covers it; UI/HUD/ShowHow draws it.
local ShowHowRules = {}

ShowHowRules.FLAG = "washShowHow"
ShowHowRules.FIRST_WAIT = 4 -- seconds on a step with no stroke yet before the finger shows
ShowHowRules.AGAIN_WAIT = 6 -- seconds after the last bit of progress, once the step has begun
ShowHowRules.FADE = 0.25 -- seconds the finger takes to fade in or out
-- (issue 1375) With this switch on, the finger hides while any window is open and waits again once it closes. On an
-- iPhone 7 it sat over the Cat Index's Uncommon tab: its layer draws over the windows.
ShowHowRules.CLEAR_FLAG = "showHowClear"

-- The motion each step shows: "circles" over the cat, "strokes" down the cat, "tap" on the camera.
ShowHowRules.MOTION = table.freeze({
	dirty = "circles",
	clean = "strokes",
	styled = "tap",
}) :: { [string]: string }

-- Whether the finger shows now: a step with a motion, `since` (the step's start or its last progress) at least the
-- wait ago, and no finger on the screen.
function ShowHowRules.due(
	stage: string?,
	since: number,
	begun: boolean,
	touching: boolean,
	now: number
): boolean
	if stage == nil or ShowHowRules.MOTION[stage] == nil or touching then
		return false
	end
	local wait = if begun then ShowHowRules.AGAIN_WAIT else ShowHowRules.FIRST_WAIT
	return now - since >= wait
end

-- Whether an open window hides the finger: only with the showHowClear switch on (`clear`).
function ShowHowRules.covered(windowOpen: boolean, clear: boolean): boolean
	return clear and windowOpen
end

local CIRCLE_SECONDS = 1.1 -- one loop of the scrub
local CIRCLE_RADIUS = 0.35 -- in cat sizes
local STROKE_SECONDS = 1.0 -- one brush stroke, then the lift back up
local STROKE_LENGTH = 0.9 -- in cat sizes, from above the middle to below it
local TAP_SECONDS = 0.9 -- one tap: press, hold, lift

-- Where the finger is `t` seconds into `motion`, as an offset from the target in target sizes (x right, y down), and
-- how pressed it is (0 lifted, 1 down: the dot shrinks and darkens while pressed).
function ShowHowRules.at(motion: string, t: number): (Vector2, number)
	if motion == "circles" then
		local a = (t % CIRCLE_SECONDS) / CIRCLE_SECONDS * 2 * math.pi
		return Vector2.new(math.cos(a), math.sin(a)) * CIRCLE_RADIUS, 1
	elseif motion == "strokes" then
		local f = (t % STROKE_SECONDS) / STROKE_SECONDS
		if f < 0.7 then
			-- down the fur, pressed
			local k = f / 0.7
			return Vector2.new(0.1 * math.sin(k * math.pi), -STROKE_LENGTH / 2 + STROKE_LENGTH * k),
				1
		end
		-- lifted, back to the top
		local k = (f - 0.7) / 0.3
		return Vector2.new(0.2, STROKE_LENGTH / 2 - STROKE_LENGTH * k), 0
	end
	-- tap: down for the middle third of each tap
	local f = (t % TAP_SECONDS) / TAP_SECONDS
	local pressed = if f > 0.33 and f < 0.66 then 1 else 0
	return Vector2.new(0.25, 0.25) * (1 - pressed), pressed
end

return table.freeze(ShowHowRules)
