---
name: build-one
description: One bar and one finish control per build in the Build window (issue 4141, buildOne, PR 4158): design, traps
---
Derek 2026-12-23 5:54 PM ET, on two pictures of the Build window (a running Second Tub with a bar at the top AND on its row; a done one with a short green pill at the top AND a green Finish on its row): "the having 2 build lines and finish liunes seems a bit weird just onl;y use the top one and and make the finish bar the full thing (like how the building in progress bar shows)". Issue 4141, switch buildOne (off, on in dev by itself; needs buildNow and buildPin), client only, PR 4158.

This replaces, while on, two earlier calls: the row's own bar of buildNow (4023) and the row's Finish button of rowFinish (3355, 2026-12-16 "put the tap to finish on the right"). Vault pages menus-and-windows and window-parts say so.

Design (the thread's picks; Derek has not seen it yet):
- Running row: hammer and "Building" where the button was, no bar, no time. Spa Level card while the level builds: says "Building", no bar.
- Ready row: tick and "Ready", no button; its small line drops "Tap/Click to finish". The guide arrow (readyArrow) finds no row button, so only the strip's own bobbing arrow shows in the window; the HUD Build button arrow still works (BuildWindow.readyRow unchanged).
- Strip: the ready build is a full width green button bar laid out like the running card (picture with tick, name, finish words and arrow at the far end). It shares spare width with running cards. When one line has no room the name goes over the words; if still tight the arrow gives up its room.
- Files: shared/BuildOneRules.luau (spec), UI/BuildNow.luau (one, state, ready), own lines in HUD/BuildTracker.luau and BuildWindow.luau, scenes uigate-scenes/BuildOne.luau.

Not seen in Studio or on dev. Next: a dev look on a phone and PC with a Second Tub running, then done.

Traps:
- A new switch is pinned on at every dev-state gate size, so older scenes that assert the old pieces (BuildNow.luau's row bar, RowFinishBigBuild's Finish button) must accept the new look when the switch reads on.
- Pill names are already cut at 14 letters upstream (BuildTrackRules.NAME_MAX, "Painted…"): not a layout bug.
- At phonedev the strip is about 38 px tall (window scale under dev switches); the old pill was the same. Not changed.
- BuildWindow.luau is near the 200 locals limit: reach new rules through BuildNow (BuildNow.readySay, BuildNow.WORD) instead of a new require.
- Dev-state gate sizes take about 7 minutes each for 13 scenes run one by one; let prepush --screens do them (26 min for 20 scenes at 18 sizes). pkill on the node child does not stop a shell loop around it.
- Pictures: shared folder work/4141-build-one/.
