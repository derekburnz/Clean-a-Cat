--!strict
-- goalAutoClaim: (issue 3334; Derek 2026-12-16: "possibly make the goal milestone auto claim with a money animation
-- going into up into balance so that players don't need to keep clicking claim as its boring") a finished Next goal
-- pays by itself. The card shows the goal done for a second, the server (GuideService) claims it through the same
-- GuideRules.claim the Claim remote uses, and coins fly from the card into the coin balance (UI/CoinFly; Reduced
-- Motion: no flight). Several finished goals pay one after another. No new remote and no save field: GoalAutoRules,
-- GuideService, UI/HUD/QuestTracker. Needs guideClaim. Off: goals wait for a tap on Claim as before.
return { default = "off" }
