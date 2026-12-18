--!strict
-- BellWaitRules (switch bellWait, issue 3507). Derek, 2026-12-17: "the bell currency pop ups happen right after
-- minigame finish but gets covered by wash recap menu make it wait until after recap menu is closed then show currency
-- changes". The gentle "+N" bells chip (UI/HUD/BellPill, switch hudDeclutter) showed the moment a wash paid, under the
-- recap card. With the switch on, a bells gain looks again after a short beat (the recap may be a moment behind the
-- payment, or wait out the photo print); while the recap is on its way or open the bells collect, and one chip with
-- every held bell shows a moment after it closes. Pure, so tests/specs/BellWaitRules.spec.luau covers it; UI/HUD/BellPill
-- and Controllers/RecapController read it.
local BellWaitRules = {}

BellWaitRules.FLAG = "bellWait"

-- Seconds a gain waits before it looks for a recap: the wash's recap reaches the client with or just after the payment.
BellWaitRules.BEAT = 0.6

-- Seconds after the recap closes before the chip shows, so it comes in as the card goes, not under its fade.
BellWaitRules.AFTER = 0.35

-- Seconds a recap counts as on its way after the wash hands it over, on top of the photo print's wait
-- (RecapController's PRINT_WAIT): a card that never shows must not hold the bells long.
BellWaitRules.DUE = 1

-- The most seconds the bells wait for a recap: a card left open that long is a player who walked away
-- (the same cap as RecapCalmRules.POP_WAIT_MAX).
BellWaitRules.WAIT_MAX = 45

-- Whether the bells chip waits now: the recap card or strip is open (`recapOpen`) or on its way (`recapDue`), and the
-- bells have waited `waited` seconds so far.
function BellWaitRules.waits(
	recapOpen: boolean,
	recapDue: boolean,
	waited: number,
	on: boolean
): boolean
	return on and (recapOpen or recapDue) and waited < BellWaitRules.WAIT_MAX
end

-- Whether a chip shows now, after a gain: `gains` gains since the last chip, `every` the usual gains per chip, and
-- `held` whether these bells waited for a recap (held bells always show, even one gain: the player sees what the wash
-- paid).
function BellWaitRules.shows(gains: number, every: number, held: boolean): boolean
	return gains > 0 and (held or gains >= every)
end

return BellWaitRules
