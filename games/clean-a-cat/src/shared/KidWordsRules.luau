--!strict
-- KidWordsRules (switch kidWords, issue 3146). Derek, 2026-12-15: "the fun part of the game is meant to be the most
-- polished frictionless experience", and 2026-12-09: "every UI must make sense from pictures alone ... use short clear
-- text with pictures". The Studio timing run (docs/playtests/2026-12-15-wash-loop-timing.md) found long step lines
-- ("Drag the bow to the yellow outline"), hints that waited 3 to 4 s, and no hint at all on the perfume for 9+ s.
--
-- With the switch on:
--   * each wash step's line is one short word beside its tool picture (WORD; the bath reads Foam! then Rinse!), with
--     no "Step 2 of 6" in front (the pips show the count), and the show-how finger's words stop repeating the line;
--   * the perfume step gets the show-how finger: a press and hold on the cat (motion "hold") with the perfume bottle
--     beside it;
--   * in a player's first EARLY_WASHES washes the hint shows after EARLY_WAIT on a step with no progress, then the
--     usual waits.
-- Pure, so tests/specs/KidWordsRules.spec.luau covers it; UI/HUD and UI/HUD/ShowHow draw it.
local KidWordsRules = {}

KidWordsRules.FLAG = "kidWords"

-- The line's word per step bar stage (UI/HUD's HUD.STEPS), and the bath's rinse half by the wash meter's step.
KidWordsRules.WORD = table.freeze({
	dirty = "Scrub!",
	clean = "Brush!",
	bath = "Foam!",
	claws = "Clip!",
	fluffed = "Bow!",
	perfume = "Spray!",
	styled = "Photo!",
}) :: { [string]: string }
KidWordsRules.RINSE = "Rinse!"
KidWordsRules.DRY = "Dry!"

KidWordsRules.EARLY_WASHES = 3 -- washes counted as a player's first ones
KidWordsRules.EARLY_WAIT = 1.5 -- seconds with no progress before the hint, in those washes

-- The perfume's show-how: a press and hold on the cat.
KidWordsRules.PERFUME = "perfume"
KidWordsRules.HOLD = "hold"
-- The save's id for the perfume step (ShowHowRules.STEP_ID's form: letters only).
KidWordsRules.PERFUME_ID = "perfume"

-- The line's words for `stage` (the step bar's) and `meterStep` (the wash meter's), or nil for a stage with none,
-- so the caller keeps its own words.
function KidWordsRules.say(stage: string?, meterStep: string?): string?
	if stage == nil then
		return nil
	end
	if stage == "bath" and meterStep == "rinse" then
		return KidWordsRules.RINSE
	end
	if meterStep == "dry" then
		return KidWordsRules.DRY -- (dryHold, issue 3327) before the bows show
	end
	return KidWordsRules.WORD[stage]
end

-- (switch dryIcon, issue 3706; live bug hunt 2026-12-20: the list row says "Dry!" but keeps the bow picture) while
-- the hand dry runs in the bow's stage, the step's picture is the dryer's, as its word is Dry!
KidWordsRules.DRY_ICON_FLAG = "dryIcon"
KidWordsRules.DRY_ICON = "ShopBuildDryer"

-- The step's picture for the wash meter's step `meterStep`: the dryer's while it dries, else `icon` as it is.
function KidWordsRules.icon(icon: string, meterStep: string?): string
	if meterStep == "dry" then
		return KidWordsRules.DRY_ICON
	end
	return icon
end

-- The minigame of the show-how hint with the switch on: the perfume step (by the step bar's stage or the meter's
-- step) is "perfume"; anything else is nil and the caller keeps ShowHowRules.game.
function KidWordsRules.game(stage: string?, meterStep: string?): string?
	if stage == KidWordsRules.PERFUME or meterStep == KidWordsRules.PERFUME then
		return KidWordsRules.PERFUME
	end
	return nil
end

-- Whether the player is still in their first washes: `washed` washes finished on this device this visit, and
-- `savedPhoto` whether their save had already taken a photo when they joined (ShowHowRules' MetSteps; nil when the
-- server does not keep it, then this visit's count alone decides).
function KidWordsRules.early(washed: number, savedPhoto: boolean?): boolean
	if savedPhoto == true then
		return false
	end
	return washed < KidWordsRules.EARLY_WASHES
end

-- The hint's wait: `usual` (the wait the hint has now), cut to EARLY_WAIT in a player's first washes.
function KidWordsRules.wait(usual: number, early: boolean): number
	return if early then math.min(usual, KidWordsRules.EARLY_WAIT) else usual
end

local HOLD_SECONDS = 1.6 -- one hold: come down, stay pressed, lift
-- Where the finger is `t` seconds into a hold, as an offset in target sizes and how pressed it is: it comes down onto
-- the spot, stays pressed most of the loop (the bottle sprays while held), then lifts.
function KidWordsRules.hold(t: number): (Vector2, number)
	local f = if t == t then (t % HOLD_SECONDS) / HOLD_SECONDS else 0
	if f < 0.15 then
		local k = f / 0.15
		return Vector2.new(0.25, 0.25) * (1 - k), k
	elseif f < 0.85 then
		return Vector2.zero, 1
	end
	local k = (f - 0.85) / 0.15
	return Vector2.new(0.25, 0.25) * k, 1 - k
end

return table.freeze(KidWordsRules)
