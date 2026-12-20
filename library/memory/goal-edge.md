---
name: goal-edge
description: Goal card right edge lined up with the coin pill (issue 3531, switch goalEdge): cause, method
---
- Derek 2026-12-17 7:02 PM ET, with a PC screenshot: "the goals seems to be a little bit pulled off the right side it should be further right slightly".
- Cause: HUD/init puts the coin pill EDGE = 22 real px from the right (not scaled); QuestTracker put the card at EDGE x Kit.screenScale() (14 x scale on a short screen with hudCompact). So the card sat about 8 px in on a 1920 screen and about 5 px out past the pill on a phone.
- Fix (switch goalEdge, client only, QuestTracker.redraw): right = EDGE + card rim 3 x card scale - pill rim 4 x scale (pill rim only with hudTidy), so the outer ink rims end together.
- Gate scene GoalEdge fails when the rims differ by more than 2 px; it passes at all 19 gated sizes and failed before the fix (console 8 px, phone 5 px).
- Not moved: other right column pieces under the card (Starter Pack ad, coin offer) still use their own scaled edge.
- Method trap: a gate scene's error message is cut to a few lines in the report; put probe numbers on one line joined by " ; ".
