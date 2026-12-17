---
name: build-scene
description: Ready build ghost, builder finish cutscene, Spa Level outside scene (3329, 3425, PR 3465)
---
- Derek 2026-12-16: ready build shows as the whole build (not cones), Complete locks walking and cuts to a builder scene with pieces falling in ("still not showing ... make sure this works"); Spa Level up gets an outside camera scene of the spa upgrading.
- Built in PR 3465 (switches buildScene, spaLevelScene, both off): client Effects/BuildScene. Ghosts come from the Builds remote's ready list (SpaLayout.STATIONS or CatalogueRules.placements); the scene plays on the BuildFinished remote from the ghost's own copy, never waits for the server's model. BuildService needPiece brings catalogue pieces out of catStash. EffectsController: old BuildMoment stands down via BuildScene.ownsModel.
- Root cause of "not showing": BuildMoment needed the server's model (none for spaTidy tubs, tier ups, looks), no builder under builderAway, pieces stashed under catStash.
- Left: VIP Room, Garden, hotel and tub looks have no ghost; customers not hidden in the Spa Level shot; no Studio look yet (needs Sync-Agent frames on dev). tools/cloudcheck/scenecheck does not exist despite issue 3425 naming it.
- Traps: luau-lsp refuses `pcall(fn, arg)` when fn returns nothing (wrap in a closure); compare `node ~= (plot :: Instance)`. Quick check: in tools/cloudcheck with the cached tools on PATH, `node analyze.mjs --tests` and `node run-tests.mjs` (about 2 min).
