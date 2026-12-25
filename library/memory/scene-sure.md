---
name: scene-sure
description: Build finish and Spa Level camera in walls (issue 3944, sceneSure): causes, design, scene check, traps
---
Derek 2026-12-22 (picture: camera pressed on a wall under the ceiling): "finishing builds still puts your camera in walls do a qa check for every build and level and make sure this is perfect this is supposed to be the satisfying payoff after a long wait", then "start with the beginning builds especially". His call is on vault world-and-town; recurring page camera-in-walls.

Why sceneClear (3725) was not enough, measured by the new check (212 bad of 504 shots, phone):
- one ray from the build's middle to the camera: blind to a wall beside the camera (Waiting seats, Fourth Tub, Fish Tank)
- a ray never meets the part it starts in: a sign's box reaches into its wall, so the far side looked clear (Wood Sign 12 of 12 bad)
- rays skip CanQuery off parts, and CatalogueService places every catalogue build that way
- drop height (10 to 20 studs) lifted a ceiling lamp's focus over the roof (Chandelier)
- all sides blocked still took the "clearest" at 0.2 of the distance: in the wall
- a ghost stood where the server draws nothing (wallpaper under wallLooks; Rinser over tidy-hidden tubs)

Built (switch sceneSure, off; on dev by itself): Effects/SceneView.pick tests a spot before use: 1.5 studs of room (GetPartBoundsInRadius, each answer re-measured against the part's own box), 9 screen rays over the first 40% of the way, 15 rays from the camera to the box's grown surface (75%, or best over 60%, middle always). Spots: player's side, turned by 30 degrees, then higher, nearer, from below. No spot: no camera scene. Blocked way back: cut, no glide. BuildScene.viewOf, levelShot, BuildMoment.shotOf are what play and what the check calls.

Check: tools/cloudcheck/scenecheck.mjs (+ .luau). Every offered build, two spas (only its needs, everything), 12 sides (--quick 6), phone, desktop, tablet as 3 processes. Quick about 2.5 min, full about 5; --selftest (sceneSure and sceneClear off must report); --detail prints where each camera went; --only id,id. Result after the fix: 0 bad of 1,488 (PR 3977). Runs in CI job quick (--quick) and motion (full, self test) and in prepush.

Traps:
- The fake world's Raycast returns a hit at t=0 for a ray that starts inside a box; the engine returns none. Cast from the open toward the thing, never from inside it.
- Fake world had no LocalTransparencyModifier default and no GetPartBoundsInRadius (added). A ray there costs about 4 ms; world-shim now keeps its part list between rays (partsUnder, treeVersion).
- The check must call lua.gcRestart() after setup or wasm runs out of memory.
- PlotService in the shim needs ReplicatedStorage attribute LiveFlags.READ_ATTRIBUTE set before Start; catalogue pieces need AssetStashService.need (BuildService.needPiece).
- Luau print is silent in the shim: pass a JS log function in.

Follow-ups (tub scene on the real tub, scenes for builds with no model, the wash tub in the check): see scene-real.md. Still not done: the builder is not judged for sight; nothing seen in Studio yet.
