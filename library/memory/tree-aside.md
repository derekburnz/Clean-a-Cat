---
name: tree-aside
description: Spa Christmas tree look moved out of the aisle (issue 3900, treeAside, PR 3915)
---
- Derek 2026-12-22: "christmas tree feels a little too in the middle of spa" (the Lit tree spa look, theme LitTree).
- Cause: the model was built for the old counter (plot x -9, z -2); with the wall counter that is the aisle from the door to the tubs.
- Fix: switch treeAside moves it right of the door by the front window (x 6.4, z -13.9), between the plant and Suds's bed. Needs waitWindow. Offset is PassWearRules.TREE_ASIDE; model unchanged.
- Free floor in the walk-in lobby is only along the front wall right of the door: seats fill the left window, the aisle is about x -8.5. Lobby drawing: library/areas/gameplay/past-work/tree-aside-3900.png.
