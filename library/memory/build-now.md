---
name: build-now
description: Builds in progress plain to see in the Build window (issue 4023, buildNow): design, tick redraw cause, gate traps
---
Derek 2026-12-22 5:27 PM ET, on a picture of the Build window with a small gray "Third Tub, 30s" pill over the Spa Level card: "make the in progress builds more obvious". Issue 4023, switch buildNow (off, on in dev by itself), client only. PR 4059.

Design (reading chosen by the thread, Derek has not seen it yet):
- Top strip (needs buildPin): each running build is a wide card that is itself a thick pink progress bar: picture with a hammer badge, name, big time left. Cards share the row's spare width. Not a button (a tap on the old pill only opened the window it was already in). Ready builds keep the green "Tap to finish" pill; Finish now and the bell keep their places.
- The build's own row: hammer, "Building" and the same bar where the button was; its small line drops "Ready in 30s".
- Spa Level card: the piece being built wears the hammer on a blush tile, "Next: X" reads "Building: X"; a level up shows the bar.
- Hammer is the existing Icons "Build" picture, so nothing to upload. One hammer rocks (first card), none under Reduced Motion.
- Files: shared/BuildNowRules.luau (pure, spec), client/UI/BuildNow.luau, own lines in UI/HUD/BuildTracker.luau and UI/BuildWindow.luau, gate scenes uigate-scenes/BuildNow.luau, code map library/_shared/code-map/build-now.md.

Finding: with tabs in the Build window, BuildWindow.retext returned false on the first row of another tab (no drawn words there), so the whole window was redrawn every second while a build ran. A press across a tick could be lost. Fixed only under buildNow (rows not drawn are skipped); with the switch off the old redraw stays. Worth knowing for any "Build button did not take" report.

Not seen in Studio. Next: a dev look on a phone and PC with a running Third Tub.

Traps:
- Dev-state gate sizes pin every dev switch on (attribute UIGatePin_<key> on ReplicatedStorage); h.flag(key, false) is ignored there. An "off" scene must return early when the switch is still on.
- A ready pill and a running card share the name Pill_<slot>; pick by class in scenes.
- smallphone closecoins (window X over the coin pill) shows for the Finish now strip with two builds at default switches, with buildNow off too: an old flag mix finding, not this change. The scene uses one build at default sizes.
- Largest text (phonecomfort): two cards on a phone cut the name; name and time now split a tight room by what each needs (BuildNowRules.split).
- luau-lsp (pinned, CI's judge) refuses `for _, p in row.pieces or {}`; type the list in a local first.
- The quick screen check caps at 20 picked scenes (162 picked for this diff), so the older strip scenes were run by hand: `node uigate.mjs --devstate --jobs 4 --scene A,B,... --out dir` (24 scenes, 7 sizes, 15 min).
- Local loop with the cached pinned tools (~/.cache/cleanacat-tools/ after prepush ran once): from games/clean-a-cat, rojo sourcemap, luau-lsp analyze, selene src, stylua --check --respect-ignores src; in tools/cloudcheck, node analyze.mjs --tests and node run-tests.mjs --filter <name>.
- Main moved 60+ commits in an evening; prepush merges it, so run prepush last and push at once.
- Pictures: shared folder work/4023-build-now/ (before and after, phone and PC; cloud renders draw asset pictures as blank discs).
