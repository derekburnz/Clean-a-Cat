---
name: first-two
description: First goal Wash 2 cats, not 4 (issue 4134, switch firstTwo, PR 4152)
---
- Derek 2026-12-23 5:48 PM ET: "make the goal 1 wash 2 cats total (tutorial and 1 after) instead of 4 it seems a little too repetitive for start".
- firstTwo: PATH's and VARIETY's first goal (id wash1) is "Wash 2 cats", Suds' wash the first, card opens 1 / 2. Works with or without firstLoud (which made it 4). Pay kept at 25 (thread's pick: never cut a reward; the opening gift tops up to Jo's price anyway). Goal id unchanged, so goals_v1 funnel steps hold.
- Code: FirstLoudRules (TWO_FLAG, TWO_GOAL, counted), GuideRules.TWO_FIRST, stepAt's last arg `two`. GuideViewRules.line reads the switch itself when `two` is left out, so no controller passes it.
- Follows: Hire Jo two washes sooner; takeQuiet's tip repeat ends after one customer.
- Traps: at the gate's dev sizes every switch is pinned on, so a new switch that changes a goal breaks older scenes that expect the old words (FirstLoudGoal now branches on pinned("firstTwo")). GuideRules.spec's "pays Wash a cat" must leave out TWO_FLAG too. prepush --screens took 28 min here (16 min screen check).
- Not yet seen in Studio or on dev.
