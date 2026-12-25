---
name: index-done-gone
description: Finished "all done" goal boxes gone from the Index top row (issue 3931, indexDoneGone)
---
- Derek 2026-12-22 10:02 AM ET: "no need to show like rare 24/24 all done since it shows on side progress". Vault line added (menu-screens, Index).
- Switch indexDoneGone (needs indexLegend): goalGone in UI/IndexTabs drawGoals. A thread's picks: the "Index 96/96" box goes too; a goal left alone keeps its half at the right.
- Gate trap: in a scene, unclaimed milestone rows with every cat washed are all ready to claim, so indexClaimSeen (pinned on at dev sizes) swaps the goal shown; set reached = false on them.
