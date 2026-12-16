--!strict
-- WashUiFixesRules (switch washUiFixes, issue 3166). Round 3 of the wash loop polish (Derek, 2026-12-15: "the fun part
-- of the game is meant to be the most polished frictionless experience"; Studio report
-- docs/playtests/2026-12-15-wash-loop-timing-r3.md) found three things. With the switch on:
--   * the recap card's X only closes it. Next cat still fetches the front cat to the tub (nextCatCarry); the X leaves
--     the tub empty so the player can take any cat on the counter themselves (`fetches`).
--   * a player's first EARLY_WASHES washes of a visit hint after KidWordsRules.EARLY_WAIT. kidWords skipped them for
--     any save whose step list had the photo, and joinQuiet fills that list for every save past its first 2:45 with a
--     star, so the quick hint never showed for a returning child (nor in the Studio run's seeded save) (`early`).
--   * the "hold to clean" hand (pressHand) stays hidden while the step's bar is moving: on a phone it showed 0.6 s
--     after every lift, so it flashed between Brush strokes (`handDue`).
-- Pure, so tests/specs/WashUiFixesRules.spec.luau covers it; UI/Recap, RecapController, UI/HUD/ShowHow and
-- UI/HUD/PressHint read it.
local WashUiFixesRules = {}

WashUiFixesRules.FLAG = "washUiFixes"

-- How the recap card was closed: its Next cat buttons (card and strip), or its X.
WashUiFixesRules.NEXT = "next"
WashUiFixesRules.CLOSE = "close"

-- Seconds after the step's bar last moved before the hold hand may show again.
WashUiFixesRules.MOVING = 2.5

-- Whether closing the card the way `how` says also fetches the next cat to the tub. `on` is the switch. A close with
-- no way named (the card replaced, or recapCard switched off while open) fetches, as before.
function WashUiFixesRules.fetches(how: string?, on: boolean): boolean
	if not on then
		return true
	end
	return how ~= WashUiFixesRules.CLOSE
end

-- Whether the player is in their first washes: `washed` washes finished this visit. `kidEarly` is kidWords' own
-- answer (KidWordsRules.early, which also reads the save), kept with the switch off.
function WashUiFixesRules.early(
	washed: number,
	earlyWashes: number,
	kidEarly: boolean,
	on: boolean
): boolean
	if not on then
		return kidEarly
	end
	return washed < earlyWashes
end

-- Whether the hold hand may show: `restDue` is PressHintRules.due's answer, `movedAt` when the step's bar last moved
-- (nil when it has not moved this step), `now` the clock.
function WashUiFixesRules.handDue(
	restDue: boolean,
	movedAt: number?,
	now: number,
	on: boolean
): boolean
	if not restDue then
		return false
	end
	if not on or movedAt == nil then
		return true
	end
	return now - movedAt >= WashUiFixesRules.MOVING
end

return table.freeze(WashUiFixesRules)
