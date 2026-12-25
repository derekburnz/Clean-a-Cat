---
name: shampoo-early
description: Main Quest asks of 2026-12-24: visitor and muddy goals gone, Go arrow, shampoo early
---
Derek 2026-12-24, one thread:
- 9:45 AM ET "remove the wash a special visitors cat goal": visitorGoalGone (issue 4280, PR 4307). Visitors stay. Needs crateGoal on too: "Open a crate" can now come with no crate held.
- 9:48 AM "remove wash 2 muddy cats goal not needed and it just points blanky to no cat": muddyGoalGone (4291) and goRealCat (4292), same PR. Cause of the arrow: Go used the counter's first mat whether or not a cat sat there, for every wash goal. The card's n / total now leaves out removed goals (GuideRules.counted), no switch.
- 9:49 AM "put the use bubble shampoo goal earlier too many reptitive builds first, and make them buy something from the supplies section first": shampooEarly (4293, second PR, dev only at first). Buy Bubble Shampoo, then Use it, right after the play gift. Only a buy in the Supplies tab counts. Thread's picks: the place, 30 coins pay, top up to 360 moves to the buy goal.

Traps:
- shampooEarly reorders places 4 to 14 of VARIETY (GuideRules.EARLY_LIST) and works only with visitorGoalGone on, whose room the buy goal takes. Read the list with GuideRules.listNow, not listAt, when order matters.
- With it on the goals funnel is goals_v2 (nine of Roblox's ten funnels used).
- Specs with an "every switch on" helper must leave out shampooEarly and a goal's own removal switch.
- The daily quest "Wash a special visitor's cat" and the weekly one still exist (QuestRules); Derek asked only for the goal.
