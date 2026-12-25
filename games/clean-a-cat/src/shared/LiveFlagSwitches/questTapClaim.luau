--!strict
-- questTapClaim: (issue 4297; Derek 2026-12-24: "make quests something that needs to be claimed not auto claim") a
-- finished Main Quest waits for a tap on its card's green Claim, then the coins fly and the next quest shows. Wins over
-- goalAutoClaim; keeps its quick look for finished goals and its coin flight. The save's guideWait keeps a waiting
-- quest claimable and counts washes for the next one (QuestClaimRules, GuideService, UI/HUD/QuestTracker,
-- UI/HUD/GoalCard). Needs guideClaim and goalTouch. Off: goalAutoClaim decides, as before.
return { default = "off" }
