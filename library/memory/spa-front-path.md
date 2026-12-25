---
name: spa-front-path
description: Brown strip in front of the spas gone, beige meets the circle path (issue 4279)
---
- Derek 2026-12-24 9:44 AM ET: "in front of spa there is this extra light brown part that sticks out after the beige (same color as path circle) no need for this part just have the beige part only and let the brown circle path that goes around entire map do the rest".
- Cause: the forecourt slab in town.py `_ground` was the promenade's sand (issue 3608). Now it is the plot's paving_light at Z_FORE 0.37, under the promenade (0.40), so the circle keeps its round rim. No switch (model file).
- Rebuild: `build_all.py --only TownRing,TownWinter` (~2.5 min); the gate signs and their snow stand on Z_FORE, so both models change.
- The town map picture (CleanACat_UI_Town_Map.png) was not drawn again; the strip is about 10 px there.
- Render: shared folder work/4279-spa-front-path/.
