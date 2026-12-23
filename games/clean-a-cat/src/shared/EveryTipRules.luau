--!strict
-- EveryTipRules (switch everyTip, issue 3502). Derek, 2026-12-17: "lots of tasks are missing the mini tips like
-- pointing to the cameras red button for first time and if players don't do it within 2 seconds of the minigame
-- section starting". The show-how finger (UI/HUD/ShowHow, ShowHowRules, KidWordsRules) already covered most wash
-- steps; the audit found these gaps, which the switch closes:
--   * the idle wait was 3 s (ShowHowRules.IDLE_WAIT): now IDLE_WAIT, 2 s, for every step;
--   * the photo's tap on the camera button never showed while photoTap keeps the camera from snapping by itself:
--     the washNoWait hide still ran (photoHidden);
--   * the hand dry (dryHold) had no tip at all: the bath's meter step "dry" runs in the bow's stage, so the hint
--     waited for a bow that was not out yet. Now it is its own minigame, a press and hold on the cat (game, motion);
--   * the perfume's press and hold showed only with kidWords on;
--   * Take the cat and Put the cat in the tub pointed only the first time ever: now they point again once the player
--     has stood still IDLE_WAIT with the task waiting (taskDue).
-- Pure, so tests/specs/EveryTipRules.spec.luau covers it.
local EveryTipRules = {}

EveryTipRules.FLAG = "everyTip"
EveryTipRules.IDLE_WAIT = 2 -- seconds from a step's start, or the player's last act in it, before the tip shows
EveryTipRules.DRY = "dry" -- the wash meter's step for the hand dry, and its minigame key here
EveryTipRules.PERFUME = "perfume"
EveryTipRules.HOLD = "hold" -- KidWordsRules.HOLD's motion: down on the cat, held, up
-- The words with each new tip, for when kidWords (which drops the finger's words) is off.
EveryTipRules.SAY = table.freeze({
	dry = "Hold on the cat to dry",
	perfume = "Hold on the cat to spray",
}) :: { [string]: string }
-- The save's id of each new minigame (ShowHowRules.STEP_ID's form: letters only, as MetRules asks).
EveryTipRules.STEP_ID = table.freeze({
	dry = "dry",
	perfume = "perfume",
}) :: { [string]: string }
-- The spa tasks that point again after IDLE_WAIT standing still (ShowHowRules.TASK_SAY ids).
EveryTipRules.REPEAT = table.freeze({
	takeCat = true,
	tubCat = true,
}) :: { [string]: boolean }

-- The minigame under way with the switch on: "dry" while the meter is on the dry, "perfume" on the perfume (by the
-- step bar's stage or the meter's step), else `usual` (ShowHowRules.game's answer).
function EveryTipRules.game(stage: string?, meterStep: string?, usual: string?): string?
	if stage == nil then
		return nil
	end
	if meterStep == EveryTipRules.DRY then
		return EveryTipRules.DRY
	end
	if stage == EveryTipRules.PERFUME or meterStep == EveryTipRules.PERFUME then
		return EveryTipRules.PERFUME
	end
	return usual
end

-- The motion of minigame `game`: a hold for the dry and the perfume, else `usual` (ShowHowRules.HINT_MOTION's).
function EveryTipRules.motion(game: string?, usual: string?): string?
	if game == EveryTipRules.DRY or game == EveryTipRules.PERFUME then
		return EveryTipRules.HOLD
	end
	return usual
end

-- The wait before the tip: `meet` (the first meeting's) when the player has not met it, else IDLE_WAIT; `early` cuts
-- either to `earlyWait` at most (a player's first washes, kidWords).
function EveryTipRules.wait(known: boolean, meet: number, early: boolean, earlyWait: number): number
	local wait = if known then EveryTipRules.IDLE_WAIT else meet
	return if early then math.min(wait, earlyWait) else wait
end

-- Is the tip due: a minigame with a motion, `waited` seconds since it began or was last played, and no finger down.
function EveryTipRules.due(
	motion: string?,
	known: boolean,
	waited: number,
	touching: boolean,
	meet: number,
	early: boolean,
	earlyWait: number
): boolean
	if motion == nil or touching or waited ~= waited then
		return false
	end
	return waited >= EveryTipRules.wait(known, meet, early, earlyWait)
end

-- Does washNoWait's self snap hide the photo's tip: only when the camera really snaps by itself, which photoTap
-- (the player taps it) stops. Off the photo it hides nothing.
function EveryTipRules.photoHidden(stage: string?, noWait: boolean, photoTap: boolean): boolean
	return stage == "styled" and noWait and not photoTap
end

-- (switch photoOneArrow, issue 4129; Derek, 2026-12-23: "no need 2 arrows for the camera tutorial step") The photo
-- camera has its own arrow over it the whole time it waits for the tap (Spa/PhotoTap). While that arrow is up
-- (`arrowUp`) the show-how finger stays off the photo, so one arrow points at the camera, not one above and one below.
EveryTipRules.ONE_FLAG = "photoOneArrow"
function EveryTipRules.photoOne(stage: string?, arrowUp: boolean, on: boolean): boolean
	return on and stage == "styled" and arrowUp
end

-- Is a spa task's tip due: the first meeting (`firstDue`, ShowHowRules.taskDue's answer), or a REPEAT task that has
-- waited IDLE_WAIT (`waited`: seconds since it came up) with the player standing still that long (`still`).
function EveryTipRules.taskDue(
	id: string?,
	firstDue: boolean,
	waited: number,
	still: number
): boolean
	if firstDue then
		return true
	end
	if id == nil or EveryTipRules.REPEAT[id] ~= true or waited ~= waited or still ~= still then
		return false
	end
	return math.min(waited, still) >= EveryTipRules.IDLE_WAIT
end

return table.freeze(EveryTipRules)
