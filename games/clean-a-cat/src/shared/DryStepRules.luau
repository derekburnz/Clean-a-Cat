--!strict
-- DryStepRules (switch handDryer, issue 3177, Derek 2026-12-15: bring the Blow Dryer back): the wash's dry step with
-- no Blow Dryer station. With tubBuilds and dirtLevels on (the dev state) the station is out of the game by design
-- (BuildRules, OLD_STATION: hidden and refunded), so no wash had a dry and the recap said "Washed" (recapDryWord).
-- With the switch on, after the brush the hand Blow Dryer (Model's CleanACat_Tool_Dryer) comes up beside the cat in
-- the tub and blows him dry for the dry's seconds (WashWaitRules.dry: 1 s with washNoWait), with the dryer's hum and
-- air (Moments.DryStart and DryStop), and the recap says "Washed and dried" again. Every step is in from the start
-- in that state, so the dryer is too: no build, no price, no pay. Looks only, on the player's device: nothing is
-- sent or saved, and the server pays as before. A built Blow Dryer station (the older state) dries as it always did.
-- Pure numbers and points, so tests/specs/DryStepRules.spec.luau covers them; Spa/HandDryer draws it.
--
--   DryStepRules.hand(station, on, mascot) -> boolean      does this wash's dry use the hand dryer?
--   DryStepRules.mouth(middle, half, right, toCamera, t, still) -> Vector3
--                                                          where the dryer's nozzle is, `t` seconds into the dry
local DryStepRules = {}

DryStepRules.FLAG = "handDryer"
DryStepRules.TOOL = "CleanACat_Tool_Dryer" -- its Attachment "Air" is the nozzle's mouth, +Y along the air
DryStepRules.AIR = "Air"
-- The tool is drawn for a hand (about 1.3 studs long): this size reads beside the 1.5 scale cat in the wash view.
DryStepRules.SCALE = 1.5

-- The nozzle's place from the cat's middle, as shares of the cat's half size: to the right of the screen, over him
-- and a little toward the camera, so the dryer never stands between the camera and his face and blows down at him.
DryStepRules.SIDE = 0.9
DryStepRules.RISE = 0.8
DryStepRules.FRONT = 0.4
DryStepRules.MIN_HALF = 1 -- a cat measured smaller than this (a model not loaded yet) is held at this half size
-- The dryer waves up and down as a hand would: SWAY of the rise each way, once every SWAY_SECONDS.
DryStepRules.SWAY = 0.25
DryStepRules.SWAY_SECONDS = 0.5

-- Does the dry use the hand dryer? Never with a built station (`station`: it dries on its stool as before), with the
-- switch off, or for the opening's kitten (`mascot`: the first wash stays as it is).
function DryStepRules.hand(station: boolean, on: boolean, mascot: boolean): boolean
	return on and not station and not mascot
end

local function number(n: number, fallback: number): number
	return if n == n and math.abs(n) ~= math.huge then n else fallback
end

-- How far over its rise the dryer is `t` seconds in: 1 at rest, waving between 1 - SWAY and 1 + SWAY. `still`
-- (Reduced Motion) holds it at rest.
function DryStepRules.wave(t: number, still: boolean): number
	if still then
		return 1
	end
	local turn = number(t, 0) / DryStepRules.SWAY_SECONDS
	return 1 + DryStepRules.SWAY * math.sin(turn * 2 * math.pi)
end

-- Where the nozzle's mouth is. `middle` is the cat's middle and `half` half his longest side; `right` is the
-- camera's right and `toCamera` the way from the cat to the camera, both unit.
function DryStepRules.mouth(
	middle: Vector3,
	half: number,
	right: Vector3,
	toCamera: Vector3,
	t: number,
	still: boolean
): Vector3
	local reach = math.max(number(half, DryStepRules.MIN_HALF), DryStepRules.MIN_HALF)
	return middle
		+ right * (reach * DryStepRules.SIDE)
		+ Vector3.yAxis * (reach * DryStepRules.RISE * DryStepRules.wave(t, still))
		+ toCamera * (reach * DryStepRules.FRONT)
end

-- (switch dryHold, issue 3327; Derek, 2026-12-16: "the blow drying should be a step the player does") With handDryer
-- and this switch the dry is the player's: the dryer waits beside the cat and a press held on him, or within NEAR of
-- his biggest size from his middle, blows him dry in HOLD_SECONDS. With no press at all for HELP_AFTER seconds the
-- dryer dries him by itself, so a wash never waits on a player who did not see the step. A look on the player's
-- device like the claws and the perfume: the server's order, its timing checks and its pay do not change.
DryStepRules.HOLD_FLAG = "dryHold"
DryStepRules.STEP = "dry" -- the step's name for ScrubController and the wash meter's bar
DryStepRules.HOLD_SECONDS = 1.5
DryStepRules.HELP_AFTER = 3
DryStepRules.NEAR = 0.7
-- While it blows the nozzle is held this far from the press, as shares of the cat's half size: right, up, to the camera.
DryStepRules.BLOW_SIDE = 0.45
DryStepRules.BLOW_RISE = 0.4
DryStepRules.BLOW_FRONT = 0.45

-- Is the dry the player's own step: the hand dryer's dry (DryStepRules.hand) with the dryHold switch on.
function DryStepRules.held(hand: boolean, on: boolean): boolean
	return hand and on
end

-- The seconds blown after `dt` more: never back, never past HOLD_SECONDS, a frame counts a tenth of a second at most.
function DryStepRules.blow(blown: number, dt: number): number
	local had = math.clamp(number(blown, 0), 0, DryStepRules.HOLD_SECONDS)
	if dt ~= dt or dt <= 0 then
		return had
	end
	return math.min(had + math.min(dt, 0.1), DryStepRules.HOLD_SECONDS)
end

function DryStepRules.fill(blown: number): number
	return math.clamp(number(blown, 0) / DryStepRules.HOLD_SECONDS, 0, 1)
end

function DryStepRules.done(blown: number): boolean
	return number(blown, 0) >= DryStepRules.HOLD_SECONDS - 1e-6
end

-- Does a press blow: on the cat, or its ray `miss` studs from the middle of a cat `biggest` studs long.
function DryStepRules.blows(onCat: boolean, miss: number, biggest: number): boolean
	if onCat then
		return true
	end
	if miss ~= miss or biggest ~= biggest or biggest <= 0 then
		return false
	end
	return miss <= biggest * DryStepRules.NEAR
end

-- Does the dryer help: `waited` seconds since the step began or the last press let go, with no press.
function DryStepRules.helps(waited: number): boolean
	return waited == waited and waited >= DryStepRules.HELP_AFTER
end

-- (switch drySlow, issue 3495; Derek, 2026-12-17: "the blow dryer mini game is too fast") With dryHold, the dry
-- takes longer and shows itself: the brush leaves the coat DAMP of the way wet (not dry), the dryer lifts the rest as
-- its bar fills, a soft puff every PUFF_EVERY seconds blown, and the wait before the dryer helps is longer. All the
-- functions below take `slow` (the switch) and give the dryHold numbers with it off.
DryStepRules.SLOW_FLAG = "drySlow"
DryStepRules.SLOW_HOLD_SECONDS = 3.5
DryStepRules.SLOW_HELP_AFTER = 6
DryStepRules.DAMP = 0.5
DryStepRules.PUFF_EVERY = 0.5
-- While it blows the dryer wobbles round the press like a hand moving it: WOBBLE of the cat's half size, one turn
-- every WOBBLE_SECONDS. Reduced Motion holds it still.
DryStepRules.WOBBLE = 0.12
DryStepRules.WOBBLE_SECONDS = 0.6

function DryStepRules.holdSeconds(slow: boolean): number
	return if slow then DryStepRules.SLOW_HOLD_SECONDS else DryStepRules.HOLD_SECONDS
end

function DryStepRules.helpAfter(slow: boolean): number
	return if slow then DryStepRules.SLOW_HELP_AFTER else DryStepRules.HELP_AFTER
end

-- The seconds blown after `dt` more, up to the hold for `slow`. `times` (switch dryerLevels, issue 4729) is how many
-- times as quick the player's Blow Dryer level blows (ToolRules.times "dryTimes"), 1 or nil without one: the bar, the
-- drying coat and the puffs all run off the seconds blown, so they keep step with it.
function DryStepRules.blowFor(blown: number, dt: number, slow: boolean, times: number?): number
	local hold = DryStepRules.holdSeconds(slow)
	local had = math.clamp(number(blown, 0), 0, hold)
	if dt ~= dt or dt <= 0 then
		return had
	end
	return math.min(had + math.min(dt, 0.1) * math.max(number(times or 1, 1), 1), hold)
end

function DryStepRules.fillFor(blown: number, slow: boolean): number
	return math.clamp(number(blown, 0) / DryStepRules.holdSeconds(slow), 0, 1)
end

function DryStepRules.doneFor(blown: number, slow: boolean): boolean
	return number(blown, 0) >= DryStepRules.holdSeconds(slow) - 1e-6
end

function DryStepRules.helpsFor(waited: number, slow: boolean): boolean
	return waited == waited and waited >= DryStepRules.helpAfter(slow)
end

-- (switch dryOwn, issue 4284; Derek, 2026-12-24: "blow drying does it for you if you wait too long this shouldnt
-- happen") The dry is only ever the player's: with the switch on the dryer never helps, however long the wait. The
-- show-how finger (everyTip) points at the cat again after 2 s idle, which is the help a stuck player gets.
DryStepRules.OWN_FLAG = "dryOwn"

-- Does the dryer blow this frame: a press on him (`pressed`) always does; with none, only the help does, never with
-- `own` (dryOwn). `waited` is the seconds with no press, nil while the help is already under way.
function DryStepRules.blowing(
	pressed: boolean,
	waited: number?,
	slow: boolean,
	own: boolean
): boolean
	if pressed then
		return true
	end
	return not own and (waited == nil or DryStepRules.helpsFor(waited, slow))
end

-- How wet the coat looks after `strokes` of `total` brush strokes: 1 to 0 as before, or 1 to DAMP when the
-- player's slow dry follows (`damp`), so the dryer has something to dry.
function DryStepRules.brushWet(strokes: number, total: number, damp: boolean): number
	local left = math.clamp(1 - number(strokes, 0) / math.max(number(total, 1), 1), 0, 1)
	return if damp then DryStepRules.DAMP + (1 - DryStepRules.DAMP) * left else left
end

-- How wet the coat looks `blown` seconds into the slow dry: DAMP down to 0 as the bar fills.
function DryStepRules.dryWet(blown: number): number
	return DryStepRules.DAMP * (1 - DryStepRules.fillFor(blown, true))
end

-- Does a puff show: the blown seconds went from `had` past a PUFF_EVERY mark to `now`.
function DryStepRules.puffDue(had: number, now: number): boolean
	local every = DryStepRules.PUFF_EVERY
	return math.floor(number(now, 0) / every) > math.floor(number(had, 0) / every)
end

-- The hand's wobble round the press `t` seconds in, as a share of the cat's half size along the camera's right
-- (first) and up (second). Still (Reduced Motion, or the switch off) gives none.
function DryStepRules.wobble(t: number, still: boolean): (number, number)
	if still then
		return 0, 0
	end
	local turn = number(t, 0) / DryStepRules.WOBBLE_SECONDS * 2 * math.pi
	return DryStepRules.WOBBLE * math.cos(turn), DryStepRules.WOBBLE * math.sin(turn)
end

-- Where the nozzle's mouth is while it blows at `spot` (the press on or beside the cat).
function DryStepRules.blowMouth(
	spot: Vector3,
	half: number,
	right: Vector3,
	toCamera: Vector3
): Vector3
	local reach = math.max(number(half, DryStepRules.MIN_HALF), DryStepRules.MIN_HALF)
	return spot
		+ right * (reach * DryStepRules.BLOW_SIDE)
		+ Vector3.yAxis * (reach * DryStepRules.BLOW_RISE)
		+ toCamera * (reach * DryStepRules.BLOW_FRONT)
end

return DryStepRules
