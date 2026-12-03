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

-- (switch stepHint, issue 1521) Derek on dev, 2026-12-03: "show what to do for the firs time each minigame or if they
-- don't do anything for a couple seconds incase they stuck/lost". With the switch on the finger is the one hint every
-- wash minigame shares: it also covers the lather, the rinse, the claws and the bow drag, a few words go with it, it
-- shows almost at once in a minigame the player has not played yet this session (MEET_WAIT), and after IDLE_WAIT with
-- nothing done from then on. It only shows: the player still does every step.
ShowHowRules.HINT_FLAG = "stepHint"
ShowHowRules.MEET_WAIT = 0.8 -- seconds into a minigame not played yet this session
ShowHowRules.IDLE_WAIT = 3 -- seconds with nothing done, once it has been played

-- The motion and the words of each minigame, by ShowHowRules.game's key. "drag" goes from the bow to the cat's head.
ShowHowRules.HINT_MOTION = table.freeze({
	dirty = "circles",
	clean = "strokes",
	bath = "circles",
	lather = "circles",
	rinse = "strokes",
	claws = "tap",
	fluffed = "drag",
	styled = "tap",
}) :: { [string]: string }
ShowHowRules.SAY = table.freeze({
	dirty = "Rub the mud off",
	clean = "Brush the fur",
	lather = "Rub to make bubbles",
	rinse = "Rinse the bubbles off",
	claws = "Tap each claw",
	fluffed = "Drag the bow onto the cat",
	styled = "Tap the camera",
}) :: { [string]: string }
ShowHowRules.SAY_BOW_TAP = "Tap the bow" -- bows that are tapped, not dragged (bowDrag off)

-- The minigame under way, from the HUD's wash stage and the meter's step: the bath is two, the lather and the rinse.
-- nil when the stage has no hint (waiting, done).
function ShowHowRules.game(stage: string?, meterStep: string?): string?
	if stage == nil then
		return nil
	end
	if stage == "bath" and (meterStep == "lather" or meterStep == "rinse") then
		return meterStep
	end
	return if ShowHowRules.HINT_MOTION[stage] ~= nil then stage else nil
end

-- (stepHint) Is the hint due: `idle` seconds since the minigame began or the player last did something in it, `met`
-- whether they have played it this session, and never with a finger down.
function ShowHowRules.hintDue(game: string?, met: boolean, idle: number, touching: boolean): boolean
	if game == nil or ShowHowRules.HINT_MOTION[game] == nil or touching or idle ~= idle then
		return false
	end
	return idle >= (if met then ShowHowRules.IDLE_WAIT else ShowHowRules.MEET_WAIT)
end

local DRAG_SECONDS = 1.9 -- one drag: press on the bow, carry it to the cat, let go, lift back

-- (stepHint) Where the finger is `t` seconds into a drag, as a share of the way from the bow (0) to the cat (1), and
-- how pressed it is: it presses on the bow, carries it over, lets go on the cat, and starts again lifted.
function ShowHowRules.drag(t: number): (number, number)
	local f = if t == t then (t % DRAG_SECONDS) / DRAG_SECONDS else 0
	if f < 0.15 then
		return 0, f / 0.15 -- pressing down on the bow
	elseif f < 0.7 then
		local k = (f - 0.15) / 0.55
		return k * k * (3 - 2 * k), 1 -- carried, easing out of the bow and into the cat
	elseif f < 0.85 then
		return 1, 1 - (f - 0.7) / 0.15 -- letting go on the cat
	end
	return 1, 0
end

-- (stepHint) Where the words go: centred `drop` pixels under `spot`, or over it when that would leave the screen,
-- and never off a side. `size` is the words' pill, `viewport` the screen, `margin` the gap kept to its edges.
function ShowHowRules.wordsAt(
	spot: Vector2,
	drop: number,
	size: Vector2,
	viewport: Vector2,
	margin: number
): Vector2
	local y = spot.Y + drop
	if y + size.Y / 2 > viewport.Y - margin then
		y = spot.Y - drop
	end
	y = math.clamp(
		y,
		margin + size.Y / 2,
		math.max(margin + size.Y / 2, viewport.Y - margin - size.Y / 2)
	)
	local half = size.X / 2
	local x = math.clamp(spot.X, margin + half, math.max(margin + half, viewport.X - margin - half))
	return Vector2.new(x, y)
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
