--!strict
-- goalEnd: the goal card ends with the guide's fixed goals (issue 3734; Derek 2026-12-21). The endless "Wash N cats"
-- step never counts or pays (GuideRules.count, server GuideService), the card gets no line for it (GuideViewRules.line
-- from GuideController, RecapController and StuckPointerController), so no Go arrow, recap Claim! arrow or stuck
-- pointer, and the card does not turn into the quest list in its place (UI/HUD/QuestTracker.isShown).
return { default = "off" }
