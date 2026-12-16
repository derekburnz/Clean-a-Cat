--!strict
-- goalCardFill: (issue 3335; Derek 2026-12-16: "make the goal card better its a little ugly right now and certain
-- goals don't take up enough of the box and hard to tell what to do") the Next goal card under the coins is redrawn:
-- the goal's picture big in a tile, its words large beside it, a progress bar on every goal with the count, and a
-- small Go at the foot's end, so no goal leaves an empty corner. Same width and place as before. Client only:
-- GoalCardRules, UI/HUD/GoalCard, UI/HUD/QuestTracker. Needs goalTapAll (the whole card is the tap). Off: the old card.
return { default = "off" }
