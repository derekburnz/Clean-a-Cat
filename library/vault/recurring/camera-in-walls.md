---
name: camera-in-walls
description: A cutscene camera (build finish, Spa Level) ends up inside or pressed against a wall, ceiling or decor
tags: [vault, recurring, motion-fx, vfx, model]
areas: [motion-fx, model, gameplay]
match: ["camera in wall", "camera in walls", "camera in the wall", "puts your camera in", "camera inside"]
---
# A scene camera in a wall

**Area:** motion-fx, model, gameplay

**Keeps happening:** A scene's camera spot is worked out from the build's box and the side the player stands on, and nobody plays every build in a placed spa. One ray from the build's middle says nothing about a wall beside the camera; a ray never meets the part it starts in (a sign's box reaches into its wall); rays skip scenery with CanQuery off, and every catalogue build is placed that way; a drop height can lift the focus over the ceiling; a build in several places gets a room sized box.

**Seen:** Derek 2026-12-21 "certain build completions show your camera in wall instead of showing the animation like wood sign" (issue 3725, sceneClear). Derek 2026-12-22 "finishing builds still puts your camera in walls do a qa check for every build and level and make sure this is perfect this is supposed to be the satisfying payoff after a long wait" (issue 3944, sceneSure): the scene check found 212 bad shots of 504 with sceneClear on.

**Check:** A change to a build, its model or place, the spa's walls, ceiling or decor, or to a scene camera passes `node scenecheck.mjs` (tools/cloudcheck; in `prepush.sh` and on every PR). A new scene with a camera of its own picks its spot with `Effects/SceneView.pick` and gets a case in the scene check; a spot is never used untested, and no spot means no camera scene.

**Who checks:** Author; Review-QA (fail). Scripted: `tools/cloudcheck/scenecheck.mjs`.

**Why it matters:** The finish scene is the payoff after a long wait; a screen full of wall wastes it.

Back to [checks](../checks.md) · [vault home](../README.md)
