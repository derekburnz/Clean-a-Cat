---
name: shampoo-goal
description: Goal list asks of 2026-12-23 night: shampooGoal (4167), indexEarly (4182), boardsGoalGone (4185)
---
Derek 2026-12-23, from a bug run, three asks, one PR with one switch each (thread "Add early goal for bubble shampoo"):

- 8:50 PM ET: "make one of the early goals (maybe replace brush upgrade or whatever the like 6/7 upgrade was) make it instead buying like the bubble shampoo then using it so they know that part of the game".
  shampooGoal (shared/ShampooGoalRules): "Use Bubble Shampoo on a cat" stands in the place of "Upgrade the Brush" (place 14 on the variety list; PATH's wash5), one goal, pays 50 (brush paid 25). Counts only a hand wash where a use was really spent (SpaService fact `shampoo`, cat.shampooed). Go: Supplies tab, arrow on Buy, then Use, then the window closes and the floor arrow leads to the cat; with none held and too few coins Go leads to the cat. When the goal becomes current a save with no shampoo is topped up to the pack price (360 with supplyShop), once (GuideService.arrived). Needs spaSupplies. Thread's picks: which goal, one goal not two, words, pay, top up.
- 9:03 PM: "put index rewards to claim much earlier along track so people do them"; 9:09 PM: "their might not be any index reward to claim so make index rewards earlier easier".
  indexEarly: two easy first Index steps, fixed counts: Index.start 1 cat washed pays 50, Common.start 3 Common cats pay 100 (before: Common half = 5 of 9, Index third = 10 of 30 were the first). "Claim a Cat Index reward" and "Find your gift" trade places on the variety list (GuideRules.EARLY_SWAPS): Index goal 17 to 7, gift hunt 7 to 17. Later thresholds unchanged.
- 9:10 PM: "remove the visit leaderboards goal"; 9:21 PM: "remove the visit whats new goal from goals", "remove the fuse 3 goal also". One switch each in GuideRules.GONE: boardsGoalGone (visitBoards), newsGoalGone (visitBoard), fuseGoalGone (fuse1). GuideRules.available says no for the goal, so a save on it moves on at the next check, no pay.

Traps:
- Goals are swapped in place (stepOf) so no saved `at` moves; stepAt now has 10 positional args, GuideViewRules.line reads the new switches itself when left out.
- Funnel goals_v1 is kept: GoalFunnelRules.placeOf maps a swapped goal to its place's step, so with the switches on step upgrade_brush is the shampoo goal, find_your_gift the Index goal, claim_index_reward the gift hunt. Growth should read it that way.
- CI's luau-lsp wants string constants of a union type annotated (local BUY: Stage = "buy"); the cloudcheck analyze does not catch it.
- A new goal switch: leave it out of GuideRules.spec's allOn and paced.
- GoalVarietyService.check now reads the step with stepNow (it used stepAt with no switches).
- Not yet seen in Studio or on dev.
