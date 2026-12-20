--!strict
-- FussyRules: now and then a cat gets fussy mid-wash (switch fussyCat, issue 3095, from the itch.io loop pass, issue
-- 3090 idea 3). Right after the mud is gone the cat may squirm, with a heart bobbing over it, until the player taps
-- once; then it gives a happy wiggle and the heart pops. A care moment little kids get from the picture alone.
--
-- It can never fail and costs nothing: the wash never pauses (every step works while the cat squirms), there is no
-- timer, and nothing goes to the server, so pay and stars are exactly what they would be without it. Rare (about
-- one wash in CHANCE_IN), never two washes in a row, and never in the first session (the Visits attribute is 1 or not
-- known yet), so it never touches the tutorial. Client only: client/Controllers/FussyCatController. Pure, so
-- tests/specs/FussyRules.spec.luau covers it.
local FussyRules = {}

FussyRules.FLAG = "fussyCat"
FussyRules.VISITS_ATTRIBUTE = "Visits" -- StarterRules.VISITS_ATTRIBUTE: joins of this save, the first included
FussyRules.CHANCE_IN = 8 -- about one wash in 8
FussyRules.DELAY = 1.2 -- seconds after the mud is gone (the reveal's shake plays first)
FussyRules.SQUIRM_GAP = 0.9 -- seconds between two squirms (each is CatPose.SHAKE_SECONDS long)
FussyRules.HEART_UP = 2.6 -- studs over the cat's middle where the heart bobs

-- Switch fussyCalm (issue 3337; Derek on dev, 2026-12-16: "the cat has this heart bobbing and its shaking its head
-- constantly looks buggy fix that", "and tail shaking constantly"). The fussy cat squirmed every SQUIRM_GAP seconds
-- with the full shake-off (head roll and tail whip) and its heart bobbed without end, until a tap ON the cat. The
-- wash's own steps are drags, never a tap, so on most washes it went on to the end of the wash and read as a fault,
-- not as a moment. With the switch the moment is short and soft: CALM_SQUIRMS squirms, CALM_GAP seconds apart, each
-- CALM_SHARE of the shake-off; the heart holds still and gives one small pulse with each squirm; after the last
-- squirm the heart fades and the cat sits calm, tapped or not. A tap still calms it sooner, with the happy wiggle.
FussyRules.CALM_FLAG = "fussyCalm"
FussyRules.CALM_SQUIRMS = 3
FussyRules.CALM_GAP = 1.5 -- seconds between two squirms, and from the last one to the heart's fade
FussyRules.CALM_SHARE = 0.5 -- of the shake-off's head roll and tail whip
FussyRules.CALM_PULSE = 1.12 -- the heart's size at the top of its pulse
FussyRules.CALM_FADE = 0.3 -- seconds the heart takes to fade when the moment ends by itself

-- Switch heartGone (issue 3675; Derek on dev, 2026-12-20: "random heart on cats faces when washing"). Even short, the
-- heart over a fussy cat read as a stray heart on its face, so with the switch the fussy moment never starts.
FussyRules.GONE_FLAG = "heartGone"

-- The calming tap (Review-QA on PR 3096: a brush stroke must not calm him before anyone notices). A finger or the
-- mouse must tap ON the cat or its heart: pressed and lifted within TAP_SECONDS, moved no more than TAP_PIXELS. A
-- stroke that starts on the cat moves or is held, so it never counts. On a gamepad the A button calms him (the right
-- trigger is the scrub and brush, so it does not).
FussyRules.TAP_SECONDS = 0.35
FussyRules.TAP_PIXELS = 14
FussyRules.HEART_SLACK = 12 -- pixels round the heart that still count as a tap on it
FussyRules.POINTER_INPUTS =
	table.freeze({ Touch = true, MouseButton1 = true }) :: { [string]: boolean }
FussyRules.BUTTONS = table.freeze({ ButtonA = true }) :: { [string]: boolean }

-- The first session: Visits is 1, or not known yet (the save has not loaded).
function FussyRules.firstSession(visits: unknown): boolean
	return type(visits) ~= "number" or visits <= 1
end

-- Whether this wash's cat gets fussy: the switch is on, it is not the first session, the last wash's cat was not
-- fussy, and `roll` (0 up to 1, math.random()) lands in the one chance in CHANCE_IN.
function FussyRules.fussy(on: boolean, visits: unknown, lastFussy: boolean, roll: number): boolean
	if not on or lastFussy or FussyRules.firstSession(visits) then
		return false
	end
	return roll == roll and roll >= 0 and roll < 1 / FussyRules.CHANCE_IN
end

-- Whether the wash is still under way at `stage` (ScrubController.stage()): a cat in the tub, not yet done.
function FussyRules.underWay(stage: string?): boolean
	return stage ~= nil and stage ~= "waiting" and stage ~= "done"
end

-- (fussyCalm) Whether the moment ends by itself now: `squirms` have played and the switch is on (`calm`). Without the
-- switch it never does.
function FussyRules.spent(calm: boolean, squirms: number): boolean
	return calm and squirms == squirms and squirms >= FussyRules.CALM_SQUIRMS
end

-- (fussyCalm) Seconds from one squirm to the next.
function FussyRules.gap(calm: boolean): number
	return if calm then FussyRules.CALM_GAP else FussyRules.SQUIRM_GAP
end

-- (fussyCalm) A squirm's share of the full shake-off.
function FussyRules.share(calm: boolean): number
	return if calm then FussyRules.CALM_SHARE else 1
end

-- (fussyCalm) How long the fussy moment lasts at most when nobody taps, in seconds; nil without the switch (no end).
function FussyRules.longest(calm: boolean): number?
	return if calm then FussyRules.CALM_SQUIRMS * FussyRules.CALM_GAP else nil
end

-- Whether an input (its UserInputType's name) is a finger or the mouse, which must then make a tap on the cat.
function FussyRules.pointer(inputType: string): boolean
	return FussyRules.POINTER_INPUTS[inputType] == true
end

-- Whether a gamepad button (its KeyCode's name) calms the cat at once.
function FussyRules.button(keyCode: string): boolean
	return FussyRules.BUTTONS[keyCode] == true
end

-- Whether a press held `held` seconds that moved `moved` pixels is a tap, not a stroke.
function FussyRules.isTap(held: number, moved: number): boolean
	return held == held
		and moved == moved
		and held >= 0
		and held <= FussyRules.TAP_SECONDS
		and moved <= FussyRules.TAP_PIXELS
end

return table.freeze(FussyRules)
