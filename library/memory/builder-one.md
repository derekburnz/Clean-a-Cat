---
name: builder-one
description: Second builder standing beside the first (issue 4016, builderOne, PR 4048): cause, fix, builder check, pass finding
---
Derek 2026-12-22 5:25 PM ET, picture of two builders at one build site: "only 1 build going but i have 2 builders 1 is just bugged in corner". Vault line on world-and-town (builder entry).

What the game draws: the server draws ONE builder (StationService.drawKitten), only while a build runs (builderAway: no idle builder). The Second Builder pass is not a figure in the world. On the owner's device a copy of him works at the build (Effects/BuilderRounds) and the real one by the board (near the left wall and Jo's helper tub) is hidden.

Cause (code reading plus the new check, not seen in Studio): the real builder was hidden once per drawn builder. A redraw of the spa mid-build (StationService.refresh: a second build starts or ends, a build waits for its tap, hotel or expedition change) sends a new builder; if his Model reaches the device before his parts, `adopt` hid nothing and never looked again, so he stood by the board beside his working copy. Also: he was shown on purpose while a finish scene held the copy, a scene that never gave the copy back stopped rounds for good (`lent` stuck), and a build begun over 160 studs away never got its builder.

Fix (switch builderOne, off, on dev by itself; needs builderRounds and builderAway): the real builder stays hidden while ANY copy is out (working, lent to a scene, walking home), looked at every 0.2 s, late parts hidden as they arrive (`veil`). A walking copy is lent to a scene too, a scene's own clone counts as lent (`cover`), a copy kept over 20 s is taken back, a copy nobody owns is removed, a far build is tried again. BuildMoment clones the hidden builder through `BuilderRounds.bare`.

Builder check: tools/cloudcheck/buildercheck.mjs (+ .luau), about 90 s. Server's own PlotService and StationService draw the spa, the game's BuilderRounds and BuilderPuff run, 12 moments, counts figures named Builder with a visible part frame by frame. On: 34 checks pass. `--selftest` (builderOne off): two builders in all 61 frames after a late-parts redraw. Runs in the full set (job motion), prepush --full, and prepush --screens when builder files changed.

Second Builder pass finding: BuildRules.SLOTS = station, room. The pass allows one station build (tubs, counters, decor, signs, seats: 31) plus one room build (Spa Level, hotel: 10, most parked). Two station builds still say "Wait for the ... to finish", though the pass says "builds 2 at once". Follow-ups: issue 4049 (any two builds at once) and issue 4050 (a second builder figure), see second-builder.md.

Traps:
- The fake Roblox fires DescendantAdded only for the instance parented, not for what is inside a folder parented in; Roblox fires it for all. A check that depends on it must fire it itself (UIShim.fire(Workspace.DescendantAdded, model)).
- A check that starts client effects needs every remote made first (Remotes.event waits forever), as ringcheck.luau does.
- UIShim.run stops silently when the check's thread yields: OUT stays nil and 0 checks are counted. Log progress lines.
- CI's luau-lsp rejects `local ok, err = pcall(fn)` when fn returns nothing; analyze.mjs does not. Wrap it in a function returning any.
- docs/decisions.md conflicts on merge when main also appended: keep both lines, main's first.
- Review cannot be requested from derekburnz on a PR his token opened (422); assign only.
