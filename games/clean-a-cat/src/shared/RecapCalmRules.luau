--!strict
-- RecapCalmRules (switch recapCalm, issue 3182). Round 4 of the wash loop polish (Derek, 2026-12-15: "the fun part of
-- the game is meant to be the most polished frictionless experience"; Studio report
-- docs/playtests/2026-12-15-wash-loop-timing-r4.md) found four things around the recap and its cards. With the switch
-- on:
--   * the "hold to clean" hand (pressHand) stays hidden while the player keeps stroking the cat, whatever the bar does.
--     washUiFixes hid it only while the bar moved, so through a Brush stall it flashed between strokes (`handDue`).
--   * the big reward popup ("Jade left you a crate! Tap to close") waits for the recap card to close. It sat over a
--     special visitor's recap and took the tap meant for Next cat (`popWaits`).
--   * Next cat sits in one screen spot on every middle recap card. It stood after the total, so its place changed
--     with the coins' digits, and the card is centred, so it rose and fell with the rows (`nextSpot`, `cardShift`).
--   * Suds's "A ding when your build is done" ask comes only while a build is running (`building`, `reminderDue`).
-- Pure, so tests/specs/RecapCalmRules.spec.luau covers it; UI/HUD/PressHint, UI/init, UI/Recap and NotifyAskService
-- read it.
local RecapCalmRules = {}

RecapCalmRules.FLAG = "recapCalm"

-- Seconds after the player's last stroke on the cat before the hold hand may show again.
RecapCalmRules.STROKING = 2.5

-- Whether the hold hand may show: `due` is the answer so far (PressHintRules.due, then WashUiFixesRules.handDue),
-- `strokedAt` when a finger or the mouse button was last down on the wash (nil when not yet this step).
function RecapCalmRules.handDue(due: boolean, strokedAt: number?, now: number, on: boolean): boolean
	if not due then
		return false
	end
	if not on or strokedAt == nil then
		return true
	end
	return now - strokedAt >= RecapCalmRules.STROKING
end

-- The most seconds a reward popup waits for the recap card: a card left open that long is a player who walked away,
-- and the notices behind the popup must not wait for ever.
RecapCalmRules.POP_WAIT_MAX = 45

-- Whether a reward popup waits now: the recap card or strip is open (`recapOpen`) and the popup has waited `waited`
-- seconds for it so far.
function RecapCalmRules.popWaits(recapOpen: boolean, waited: number, on: boolean): boolean
	return on and recapOpen and waited < RecapCalmRules.POP_WAIT_MAX
end

-- The card whose Next cat sets the spot: this many coin rows. Four is the most a short screen shows one to a line
-- (UI/Recap's PAIR_ABOVE), so there a card with fewer grows up from the button and none has to come down for its top.
RecapCalmRules.REF_ROWS = 4

-- The height, in design px, of the middle card with REF_ROWS rows, from its layout's sizes (UI/Recap's SIZES): the
-- band, the body's padding, the stars, the rows and the foot.
function RecapCalmRules.refHeight(
	band: number,
	pad: number,
	star: number,
	row: number,
	button: number
): number
	local rows = RecapCalmRules.REF_ROWS
	return band + (pad - 4) + star + 8 + rows * row + (rows - 1) * 6 + 8 + (button + 6) + pad
end

-- Where Next cat's bottom right corner goes, in screen px: where it is on the REF_ROWS card centred on `middle`.
-- `width` and `pad` are the card's design width and body padding, `ref` its refHeight, `scale` the screen's scale.
-- Never lower than `bottom` allows a card to end (the card's padding stays under the button).
function RecapCalmRules.nextSpot(
	middle: Vector2,
	width: number,
	pad: number,
	ref: number,
	scale: number,
	bottom: number
): Vector2
	local under = (pad + 3) * scale -- the card's padding and the foot's outline room under the button
	return Vector2.new(
		middle.X + (width / 2 - pad) * scale,
		math.min(middle.Y + ref / 2 * scale - under, bottom - under)
	)
end

-- How far the card moves, in screen px, so `corner` (Next cat's bottom right corner now) lands on `spot`, with the
-- card (`cardMin` to `cardMax` now) kept inside `areaMin` to `areaMax`. A card bigger than the area is centred on it:
-- staying on screen comes before the spot.
function RecapCalmRules.cardShift(
	corner: Vector2,
	spot: Vector2,
	cardMin: Vector2,
	cardMax: Vector2,
	areaMin: Vector2,
	areaMax: Vector2
): Vector2
	local function axis(want: number, lo: number, hi: number, a: number, b: number): number
		local least, most = a - lo, b - hi
		if least > most then
			return (least + most) / 2
		end
		return math.clamp(want, least, most)
	end
	return Vector2.new(
		axis(spot.X - corner.X, cardMin.X, cardMax.X, areaMin.X, areaMax.X),
		axis(spot.Y - corner.Y, cardMin.Y, cardMax.Y, areaMin.Y, areaMax.Y)
	)
end

-- Whether a build is running at `now` (os.time): the save's `builds` holds one that has not ended. Anything else in
-- there (a build that ended and waits to be collected, a broken entry) is not running.
function RecapCalmRules.building(builds: unknown, now: number): boolean
	if type(builds) ~= "table" then
		return false
	end
	for _, build in builds :: { [unknown]: unknown } do
		if type(build) == "table" then
			local endsAt = (build :: { [string]: unknown }).endsAt
			if type(endsAt) == "number" and endsAt == endsAt and endsAt > now then
				return true
			end
		end
	end
	return false
end

-- Whether Suds's build reminder ask is due: `due` as NotifyAskRules says, and with the switch on only while a build
-- is running (`isBuilding`), so "your build" means something on the screen.
function RecapCalmRules.reminderDue(due: boolean, isBuilding: boolean, on: boolean): boolean
	return due and (not on or isBuilding)
end

return table.freeze(RecapCalmRules)
