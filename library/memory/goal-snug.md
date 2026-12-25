---
name: goal-snug
description: Goal card still 50 px left of the coin pill with goalEdge on (issue 4004, goalSnug)
---
- Derek 2026-12-22 5:19 PM ET, PC picture: "put goals more to the right side looks weird slightly out of side". Measured gap 51 px at HUD scale 1.3; goalEdge off would only give about 8 px, so goalEdge was not the cause.
- Cause (from code and picture, not reproduced in Studio): QuestTracker's holder had AutomaticSize XY around StartedTap, a button sized by Scale (1, 1) of that holder. Roblox feeds such a child back into the box (same as issue 2836), the holder came out about 40 design px too wide and the card, at its left, moved left. The gate shim does not model it.
- Fix (switch goalSnug, client only, QuestTracker.snug): holder and tap button are the card's own size in px, no AutomaticSize. Works with goalEdge.
- Gate scene GoalSnug stretches any holder still built the old way by 40 design px; it fails with the switch off (52 px at 1920 x 1080).
- Method: for any "sits a bit off" picture, measure the px first; a gap that no code number explains points to an AutomaticSize box with a Scale child (gate warning `autoscale`).
- Pictures: shared folder work/4004-goal-snug/.
