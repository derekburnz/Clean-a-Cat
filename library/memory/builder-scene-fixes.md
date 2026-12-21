---
name: builder-scene-fixes
description: Builder finish scene walk, ground, site fit, clear camera, move on (issue 3725, PR 3744)
---
Derek 2026-12-21 morning, five builder asks, one PR 3744, five off switches:
- sceneWalk: finish scene legs were fixed 0.35 s whatever the length, facing the build ("teleporting"). Now 8 studs/s, faces the walk, drops spots (BuildScene.route/routeAt).
- siteFit: Rinser (Hand Jug) is placed on every tub; spotOf boxed all copies, so site and round were room sized. Now the copy nearest the player.
- builderGround: he stood at the build box floor; a jug hangs over its tub, so he floated. Ground ray starts at most 1.5 studs over the spa floor (SpotDoorWay Y) so he never lands on a tub. Derek: "if he can't reach he can just hit the air".
- sceneClear: shot always from the player's side; wood sign and decor put a wall between. Now turns round the build until the ray is clear (pickView).
- builderMove: with 2 builders a round only ended when the builder stopped building, so after the tubs finished he kept working at them (hotel room still running). Round now remembers its item.
Not seen in Studio yet; needs a dev look with the switches on.
Traps: selene rejects Vector3.yAxis:Cross (use Vector3.new(0,1,0)); luau-lsp types CFrame:VectorToWorldSpace as a pack, use CFrame * v. Cloud stylua at /root/.cache/cleanacat-tools/stylua-2.1.0/stylua after prepush ran once.
