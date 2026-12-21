---
name: helper-back
description: Helper tubs back along the back wall, helperRow off (issue 3730, PR 3738)
---
- Derek 2026-12-21 9:21 AM ET, picture of the back wall (round mirror, paw picture, notes board): "move the 3 helper tubs and everything associated with them to the back along the wall, it makes players tub feel too crowded now". Reverses his 2026-12-10 "in line with the tubs" call (issue 2839).
- Done as a switch change, no code: helperRow set false on dev 2026-12-21 (flags run), held in dev-switch-hold.txt; stands use SpaLayout.STAND_SPOTS (inside z 27.8: Jo -16, Lou -7, Sam 2). PR 3738 carries the hold line, go-live note, decision, vault line.
- Live: helperRow set false on live 2026-12-21 9:33 AM ET on Derek's "ok" (flags run). Dev and live both off.
- Small look note: Sam's stand top (5.7) overlaps the mirror's bottom (x 2.9, bottom 5.05) by 0.65 studs.
- Which wall the picture shows: camera facing -x along the back wall (mirror x 2.9, board x -13.9 from the plot model's Tier3 wall art).
