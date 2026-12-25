---
name: drop-clean
description: Build pieces drop in janky, counter (issue 4177, dropClean, PR 4208): cause, fix, measures
---
Derek 2026-12-23 about 9 PM ET: "certain build animations like the counter doesn't drop into place properly and looks a little janky". He wants pieces to fall into place cleanly on every build.

Cause (measured by finishcheck, not seen in Studio):
- frameOf cuts the fall height (dropH) to the room over the build. Under the counter window, the ceiling and the tub it is 0, so Counter1 to 4, Chandelier and RugSet popped in on their spot with only the 0.22 stud bounce.
- Pieces were sorted by height only, so every build landed scattered along its length.
- No snap at the end (copy against the server's model: 0.00 on every build).

Fix (switch dropClean, off, on dev by itself; picks by the thread):
- BuildScene.comesBefore: layer by layer (0.5 stud layers), inside a layer along the build's long side.
- BuildScene.comesFrom: with under 3 studs of room above, pieces come in from the camera's side over 5 studs.

Finish check now measures per build: travel (shortest way in, fault under 2.5), order, swap (fault over 0.1). 155 checks, about 3.5 min.

Traps:
- BuildScene.boxAround returns (middle, size), not (low, high).
- The check's order measure must take the long side from piece middles as the game does, and group pieces by arrival frame.
- Still owed: a look on dev (finish a Wood Counter); Derek may want the side entry changed.

Follow-up, Derek 2026-12-23 9:36 PM ET: "the finished building blue outline z fights with other models and looks buggy maybe just leage it out" (issue 4210, switch ghostGone, same PR 4208).
- It is the see-through blue ghost of a ready build (BuildScene.tint), standing on the same faces as nearby models. This replaces his 2026-12-16 call that a ready build shows as the whole build.
- ghostGone: the ghost is fully see-through but stays, because the finish scene frames with it. The pill, the Build window and the builder say a build is ready.
- finishcheck counts ghost parts in sight (157 checks); selftest turns ghostGone off too.
- A ghost made before the switch flips keeps its look until the plot is redrawn.
