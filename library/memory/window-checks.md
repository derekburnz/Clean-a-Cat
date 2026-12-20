---
name: window-checks
description: UI gate loadsin and emptyspace window checks (issue 3594): how they work, allow list, state, traps
---
- Issue 3594 (tools), from Derek 2026-12-19: Crates window "see everything load in" (issue 3584) and Daily tab "a bunch of empty space". PR 3632 merged 2026-12-20; vault pointer PR 3645.
- loadsin: ui-shim windowWatch counts each HUD/Root/<name>/Holder/Card on its first drawn frame and 0.5 s on (on-screen pieces, pictures, words). Also "cold" pictures: ids on the first frame not passed to ContentProvider:PreloadAsync before the open. The shim records PreloadAsync (was a no-op). Each scene resets the preloaded set to what the join preloaded (UI/Preload at setup), so one scene reads the same alone and in a full run.
- Key finding: the gate builds the Crates window whole on frame 1; Derek's pop-in is Roblox downloading pictures never preloaded (CrateShelf ~30 cold ids at phonedev). Join preload covers only HUD icons and portraits, so 18 windows trip loadsin.
- A window shown while the scene's own code ran after it (UIShim.advance inside a scene, sceneSteps counter) is `touched` and skipped.
- emptyspace: body top to card bottom, band with nothing drawn > max(56 px, 18% of that height). 15 windows trip it at dev sizes; some may be legit, look at pictures first.
- State: PR 3661 (issue 3646, room-fill.md) makes WINDOW_CHECKS_GATED a per-check map: emptyspace fails at *dev sizes like pillfit, loadsin still a warning until windows preload their pictures. Offender list: shared folder work/3594-window-checks/offenders.md. Allow file tools/cloudcheck/uigate-window-allow.txt: `check scene window # reason`, `*` wildcard.
- Gate log prints every window finding under "Window checks" (note/FAIL). CI report artifacts can't be downloaded from a cloud thread (blob host blocked), but job logs can (gh api actions/jobs/<id>/logs). Full set on a branch: dispatch check.yml with ref = the branch.
- Trap: never edit uigate*.mjs, ui-shim.luau or scenes while a gate run is going (children read them at spawn). A local full dev-state run takes about 2.5 h on 4 cores; use the dispatched CI run instead.
