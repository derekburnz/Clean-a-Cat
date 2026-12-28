--!strict
-- MainQuestPayRules (switch mainQuestPays, issue 4575; Derek 2026-12-25: "All the main quests were supposed to be
-- auto-claimed when finished, especially on mobile, instead of having to manually click."). Every Main Quest pays by
-- itself; this replaces the tap on Claim of the day before (questTapClaim, issue 4297), which stays underneath. The
-- daily and weekly quests already pay by themselves (QuestService).
--
-- The player's own device asks for it with the Claim remote a tap sends, not the server by itself: a quest often ends
-- under the recap card or inside a menu, and coins paid there would land unseen. So the ask waits until the goal card
-- has been in plain view for HOLD seconds, with the recap's own coins landed (LAND), then the card's coins fly and the
-- next quest shows. The server checks and pays a tap and this ask alike, once. A save that already has a quest waiting
-- is paid the same way at its next join, and one that leaves before the ask keeps it waiting.
--
-- Switch mainQuestNow (issue 4722; Derek 2026-12-27: "not making main quests autoclaim fast enough"): the pay waited for
-- the screen, so a quest done in a wash or a menu was not paid until that was over, and then 1 to 2 seconds more. With
-- the switch the server pays every finished quest by itself BEAT seconds after it is done, whatever the player looks at
-- (GoalAutoRules, GuideService), and the device asks for nothing. The card keeps the done quest up until it is in plain
-- view for SHOW seconds, then its coins fly and the next quest shows.
--
-- Pure, so tests/specs/MainQuestPayRules.spec.luau covers it; UI/HUD/QuestTracker (no Claim button, nothing to tap)
-- and MainQuestPayController (the ask) read it.
local QuestClaimRules = require(script.Parent:WaitForChild("QuestClaimRules"))

local MainQuestPayRules = {}

MainQuestPayRules.FLAG = "mainQuestPays"
MainQuestPayRules.HOLD = 0.5 -- seconds the done card is in plain view before it pays
MainQuestPayRules.LAND = 0.9 -- seconds after a recap closed in which its own coins still fly (ClaimCoinsRules.length)

MainQuestPayRules.NOW_FLAG = "mainQuestNow"
MainQuestPayRules.BEAT = 0.2 -- (mainQuestNow) seconds a finished quest shows as done before the server pays it
MainQuestPayRules.CHECK = 0.15 -- (mainQuestNow) seconds between the server's looks for a finished hire, build or pet
MainQuestPayRules.SHOW = 0.15 -- (mainQuestNow) seconds a paid quest's card is in plain view before its coins fly

-- What the player's device sees now. Any true keeps the ask waiting.
export type Look = {
	covered: boolean, -- the done quest's card is not on screen
	busy: boolean, -- a window, the recap card or the dim step is up
	landing: boolean, -- a recap closed less than LAND seconds ago
	washing: boolean, -- a wash is on screen, or its recap is still on the way
	loading: boolean, -- the join's loading screen is up
}

-- Whether a finished Main Quest pays by itself. Without questTapClaim the server does it (goalAutoClaim), so there is
-- nothing to do here.
function MainQuestPayRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(MainQuestPayRules.FLAG) and QuestClaimRules.on(isOn)
end

-- (mainQuestNow) Whether the server pays a finished quest by itself at once.
function MainQuestPayRules.now(isOn: (flag: string) -> boolean): boolean
	return isOn(MainQuestPayRules.NOW_FLAG) and MainQuestPayRules.on(isOn)
end

-- Since when the card is in plain view, after a look at `now`: `since` kept while it is, nil when it is not.
function MainQuestPayRules.track(since: number?, look: Look, now: number): number?
	if look.covered or look.busy or look.landing or look.washing or look.loading then
		return nil
	end
	return since or now
end

-- Whether a card in plain view since `since` pays at `now`; `paid`: (mainQuestNow) the server has paid it already and
-- only its coins are left to fly.
function MainQuestPayRules.due(since: number?, now: number, paid: boolean?): boolean
	local hold = if paid then MainQuestPayRules.SHOW else MainQuestPayRules.HOLD
	return since ~= nil and now - since >= hold
end

return table.freeze(MainQuestPayRules)
