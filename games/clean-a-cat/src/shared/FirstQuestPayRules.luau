--!strict
-- FirstQuestPayRules (switch firstQuestPays, issue 4575; Derek 2026-12-25: "for main quest make it auto claim after
-- getting your 2nd cat not make player claim"). The first Main Quest, "Wash 2 cats", pays by itself; every later one
-- still waits for a tap on Claim (questTapClaim, issue 4297).
--
-- The player's own device asks for it with the Claim remote a tap sends, not the server by itself: the 2nd cat ends
-- under the recap card, and coins paid there would land unseen. So the ask waits until the goal card has been in plain
-- view for HOLD seconds (long enough for the recap's own coins to land first), then the card's coins fly and the next
-- quest shows. The server checks and pays a tap and this ask alike, once. A save that already has the quest waiting is
-- paid the same way at its next join, and one that leaves before the ask keeps it waiting.
--
-- Pure, so tests/specs/FirstQuestPayRules.spec.luau covers it; UI/HUD/QuestTracker (no Claim button, nothing to tap)
-- and FirstQuestPayController (the ask) read it.
local ClaimPointRules = require(script.Parent:WaitForChild("ClaimPointRules"))
local QuestClaimRules = require(script.Parent:WaitForChild("QuestClaimRules"))

local FirstQuestPayRules = {}

FirstQuestPayRules.FLAG = "firstQuestPays"
FirstQuestPayRules.HOLD = 1.2 -- seconds the done card is in plain view before it pays

-- What the player's device sees now. Any true keeps the ask waiting.
export type Look = {
	covered: boolean, -- the done first quest's card is not on screen
	busy: boolean, -- a window, the recap card or the dim step is up
	washing: boolean, -- a wash is on screen, or its recap is still on the way
	loading: boolean, -- the join's loading screen is up
}

-- Whether the quest at `at` (GuideRules.AT_ATTRIBUTE) pays by itself once it is done. Without questTapClaim the server
-- pays every quest by itself (goalAutoClaim), so there is nothing to do.
function FirstQuestPayRules.pays(at: unknown, isOn: (flag: string) -> boolean): boolean
	return isOn(FirstQuestPayRules.FLAG) and QuestClaimRules.on(isOn) and ClaimPointRules.first(at)
end

-- Since when the card is in plain view, after a look at `now`: `since` kept while it is, nil when it is not.
function FirstQuestPayRules.track(since: number?, look: Look, now: number): number?
	if look.covered or look.busy or look.washing or look.loading then
		return nil
	end
	return since or now
end

-- Whether a card in plain view since `since` pays at `now`.
function FirstQuestPayRules.due(since: number?, now: number): boolean
	return since ~= nil and now - since >= FirstQuestPayRules.HOLD
end

return table.freeze(FirstQuestPayRules)
