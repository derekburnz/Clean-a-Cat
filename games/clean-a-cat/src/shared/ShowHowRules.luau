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
-- (switch hintAim, issue 2597) The minigames that work his whole coat: their hint plays on the middle of the cat's box
-- on the screen, with the words centred under him, not on a spot by his head.
ShowHowRules.AIM_FLAG = "hintAim"
ShowHowRules.CENTRED = table.freeze({
	clean = true,
	lather = true,
}) :: { [string]: boolean }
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

-- (switch firstPointer, issue 1583) Derek, 2026-12-03: "all first steps of each new task (spa washing minigame)
-- point/show with a pointer animation what they need to do until they start doing it". With the switch on, "first"
-- is the first time ever on this save and not only this session: the server keeps the steps a save has started in the
-- player attribute MET_ATTRIBUTE (ids joined by commas; Gameplay's half) and the client tells it of a new one with
-- the remote MET_REMOTE. A step the save has never started shows its pointer after MEET_WAIT and keeps it until the
-- player starts; a step it has started waits IDLE_WAIT, also the first time this session. The same finger taps on
-- the spa tasks around the wash that are not minigames (TASK_SAY). With no attribute on the player (that half is not
-- on this server) the per session rule above stays.
ShowHowRules.FIRST_FLAG = "firstPointer"
ShowHowRules.MET_ATTRIBUTE = "MetSteps"
ShowHowRules.MET_REMOTE = "RequestStepMet"

-- The save's id of each minigame, by ShowHowRules.game's key. Letters only, as the server asks.
ShowHowRules.STEP_ID = table.freeze({
	dirty = "scrub",
	clean = "brush",
	bath = "lather",
	lather = "lather",
	rinse = "rinse",
	claws = "claws",
	fluffed = "bow",
	styled = "photo",
}) :: { [string]: string }

-- The spa tasks that are not minigames, by their save id, and their words.
ShowHowRules.TASK_SAY = table.freeze({
	takeCat = "Take the cat",
	tubCat = "Put the cat in the tub",
	tip = "Collect the tip",
	pickUp = "Pick up the clean cat",
}) :: { [string]: string }

-- The steps a save has started, from the MET_ATTRIBUTE value. nil when the value is no string: the server does not
-- keep them (yet), so the caller keeps the per session rule.
function ShowHowRules.metList(value: any): { [string]: boolean }?
	if type(value) ~= "string" then
		return nil
	end
	local list: { [string]: boolean } = {}
	for id in string.gmatch(value, "[^,]+") do
		list[id] = true
	end
	return list
end

-- Has the player met step `id` before: on this save (`saved`, from metList) or this session. With `saved` nil only
-- the session counts.
function ShowHowRules.known(id: string?, saved: { [string]: boolean }?, session: boolean): boolean
	if session then
		return true
	end
	return saved ~= nil and id ~= nil and saved[id] == true
end

-- Should the client tell the server that step `id` was started: only a step the save does not have yet, once.
function ShowHowRules.tell(id: string?, saved: { [string]: boolean }?, told: boolean): boolean
	return id ~= nil and saved ~= nil and saved[id] ~= true and not told
end

-- Is a task's pointer due: a task with words that the save has never started, `waited` seconds after it came up.
function ShowHowRules.taskDue(id: string?, saved: { [string]: boolean }?, waited: number): boolean
	if id == nil or ShowHowRules.TASK_SAY[id] == nil or saved == nil or saved[id] == true then
		return false
	end
	return waited == waited and waited >= ShowHowRules.MEET_WAIT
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

-- (switch hintClearControls, issue 3005: on an iPhone 14 "Put the cat in the tub" sat on top of the jump button in
-- the first minute) the words never cover a phone's touch control: `zones` are the thumbstick's and the jump button's
-- boxes in the same space as `at`, the words' middle. A pill that crosses one moves the least way that clears it with
-- `gap` to spare (up, left or right) while it stays `margin` inside `viewport`; with no such way it stays.
ShowHowRules.CLEAR_CONTROLS_FLAG = "hintClearControls"
export type Zone = { min: Vector2, max: Vector2 }

local function crosses(at: Vector2, size: Vector2, zone: Zone, gap: number): boolean
	local half = size / 2
	return at.X + half.X + gap > zone.min.X
		and at.X - half.X - gap < zone.max.X
		and at.Y + half.Y + gap > zone.min.Y
		and at.Y - half.Y - gap < zone.max.Y
end

function ShowHowRules.clearOf(
	at: Vector2,
	size: Vector2,
	zones: { Zone },
	viewport: Vector2,
	margin: number,
	gap: number
): Vector2
	local half = size / 2
	local function inside(p: Vector2): boolean
		return p.X - half.X >= margin - 0.5
			and p.X + half.X <= viewport.X - margin + 0.5
			and p.Y - half.Y >= margin - 0.5
			and p.Y + half.Y <= viewport.Y - margin + 0.5
	end
	local function clear(p: Vector2): boolean
		for _, zone in zones do
			if crosses(p, size, zone, gap) then
				return false
			end
		end
		return true
	end
	if clear(at) then
		return at
	end
	local best: Vector2? = nil
	for _, zone in zones do
		if crosses(at, size, zone, gap) then
			for _, try in
				{
					Vector2.new(at.X, zone.min.Y - gap - half.Y),
					Vector2.new(zone.min.X - gap - half.X, at.Y),
					Vector2.new(zone.max.X + gap + half.X, at.Y),
				}
			do
				local current = best
				if
					inside(try)
					and clear(try)
					and (current == nil or (try - at).Magnitude < (current - at).Magnitude)
				then
					best = try
				end
			end
		end
	end
	return best or at
end

-- (switch hintClear, issue 3706; live bug hunt 2026-12-20: "Take the cat" sat on the jump button, the Helpers and Pets
-- buttons and the starter ad's price) as clearOf, with every HUD button a zone too: a pill that crosses any zone moves
-- to the nearest spot beside a zone (above, below, left or right of it, keeping its other axis) that crosses none and
-- stays `margin` inside `viewport`; with no such spot it stays.
ShowHowRules.HINT_CLEAR_FLAG = "hintClear"
function ShowHowRules.clearAll(
	at: Vector2,
	size: Vector2,
	zones: { Zone },
	viewport: Vector2,
	margin: number,
	gap: number
): Vector2
	local half = size / 2
	local function inside(p: Vector2): boolean
		return p.X - half.X >= margin - 0.5
			and p.X + half.X <= viewport.X - margin + 0.5
			and p.Y - half.Y >= margin - 0.5
			and p.Y + half.Y <= viewport.Y - margin + 0.5
	end
	local function clear(p: Vector2): boolean
		for _, zone in zones do
			if crosses(p, size, zone, gap) then
				return false
			end
		end
		return true
	end
	if clear(at) then
		return at
	end
	local best: Vector2? = nil
	for _, zone in zones do
		for _, try in
			{
				Vector2.new(at.X, zone.min.Y - gap - half.Y),
				Vector2.new(at.X, zone.max.Y + gap + half.Y),
				Vector2.new(zone.min.X - gap - half.X, at.Y),
				Vector2.new(zone.max.X + gap + half.X, at.Y),
			}
		do
			local current = best
			if
				inside(try)
				and clear(try)
				and (current == nil or (try - at).Magnitude < (current - at).Magnitude)
			then
				best = try
			end
		end
	end
	return best or at
end

-- (hintClearControls) Roblox's own touch controls in an area of `viewport` px (the screen under the top bar) when they
-- cannot be read: the
-- thumbstick at the bottom left and the jump button at the bottom right, 70 px on a small screen (short side 500 or
-- less) else 120 px, as PlayerModule places them (the UI gate's thumbs check uses the same boxes).
function ShowHowRules.touchZones(viewport: Vector2): { Zone }
	local w, h = viewport.X, viewport.Y
	if math.min(w, h) <= 500 then
		return {
			{ min = Vector2.new(0, h - 180), max = Vector2.new(200, h) },
			{ min = Vector2.new(w - 95, h - 90), max = Vector2.new(w - 25, h - 20) },
		}
	end
	return {
		{ min = Vector2.new(0, h - 230), max = Vector2.new(200, h) },
		{ min = Vector2.new(w - 170, h - 210), max = Vector2.new(w - 50, h - 90) },
	}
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

-- (switch hintOnCat, issue 2385, Derek 2026-12-08: "some of the motion tutorials still do not show on cat properly")
-- The motion was sized in design pixels and played around its spot wherever that was, so on a phone, where the wash
-- view shows the cat only about 110 by 150 pixels, a scrub circle round a mud patch on his edge, or a rinse stroke from
-- a puff low in the water, left him for half of each loop (the gate's WashHints scenes). Now the motion is fitted: it
-- shrinks to fit the cat's box on the screen, CAT_INNER in from each side, and its spot moves in the least it can so
-- every frame of it stays on him and inside the screen's safe area. A tap, a drag and a step with no box only keep
-- inside the safe area.
ShowHowRules.CAT_INNER = 0.1 -- of the cat's box on the screen, kept clear on each side (the box's corners are air)
ShowHowRules.FIT_LEAST = 0.4 -- of the motion's usual size: never shrunk past this, so it still reads as a motion

-- How far `motion` reaches from its target, in target sizes (as ShowHowRules.at plays it): its least and its most
-- offset on each axis.
function ShowHowRules.reach(motion: string): (Vector2, Vector2)
	if motion == "circles" then
		return Vector2.new(-CIRCLE_RADIUS, -CIRCLE_RADIUS),
			Vector2.new(CIRCLE_RADIUS, CIRCLE_RADIUS)
	elseif motion == "strokes" then
		return Vector2.new(0, -STROKE_LENGTH / 2), Vector2.new(0.2, STROKE_LENGTH / 2)
	elseif motion == "tap" then
		return Vector2.zero, Vector2.new(0.25, 0.25)
	end
	return Vector2.zero, Vector2.zero
end

-- The box the motion must stay in: the cat's box on the screen (`catMin` to `catMax`), CAT_INNER in from each side,
-- inside the safe area (`safeMin` to `safeMax`). The safe area alone when there is no box or the two do not meet.
function ShowHowRules.area(
	catMin: Vector2?,
	catMax: Vector2?,
	safeMin: Vector2,
	safeMax: Vector2
): (Vector2, Vector2)
	if catMin == nil or catMax == nil then
		return safeMin, safeMax
	end
	local trim = (catMax - catMin) * ShowHowRules.CAT_INNER
	local lo =
		Vector2.new(math.max(catMin.X + trim.X, safeMin.X), math.max(catMin.Y + trim.Y, safeMin.Y))
	local hi =
		Vector2.new(math.min(catMax.X - trim.X, safeMax.X), math.min(catMax.Y - trim.Y, safeMax.Y))
	if lo.X >= hi.X or lo.Y >= hi.Y then
		return safeMin, safeMax
	end
	return lo, hi
end

-- Where `motion`'s target goes and how big it plays (pixels), so all of it stays between `areaMin` and `areaMax`:
-- `size` shrinks to fit, never under FIT_LEAST of itself, then `spot` moves in the least it can. An area too small even
-- then gets the motion centred on it.
function ShowHowRules.fit(
	motion: string,
	spot: Vector2,
	size: number,
	areaMin: Vector2,
	areaMax: Vector2
): (Vector2, number)
	local lo, hi = ShowHowRules.reach(motion)
	local span = hi - lo
	local room = areaMax - areaMin
	local fitted = size
	if span.X > 0 then
		fitted = math.min(fitted, room.X / span.X)
	end
	if span.Y > 0 then
		fitted = math.min(fitted, room.Y / span.Y)
	end
	fitted = math.max(fitted, size * ShowHowRules.FIT_LEAST)
	local function axis(v: number, low: number, high: number, a: number, b: number): number
		local least, most = a - low * fitted, b - high * fitted
		if least > most then
			return (least + most) / 2
		end
		return math.clamp(v, least, most)
	end
	return Vector2.new(
		axis(spot.X, lo.X, hi.X, areaMin.X, areaMax.X),
		axis(spot.Y, lo.Y, hi.Y, areaMin.Y, areaMax.Y)
	),
		fitted
end

-- `point` moved into the box `areaMin` to `areaMax` (its middle when the box is empty).
function ShowHowRules.keepIn(point: Vector2, areaMin: Vector2, areaMax: Vector2): Vector2
	local function axis(v: number, a: number, b: number): number
		return if a > b then (a + b) / 2 else math.clamp(v, a, b)
	end
	return Vector2.new(axis(point.X, areaMin.X, areaMax.X), axis(point.Y, areaMin.Y, areaMax.Y))
end

return table.freeze(ShowHowRules)
