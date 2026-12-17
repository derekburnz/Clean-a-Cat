---
name: gate-scene-switch-leak
description: A UI gate scene file turns switches on and never puts them back
tags: [vault, recurring, ui]
areas: [ui, motion-fx]
match: ["uigate-scenes", "scene file", "h.flag"]
---
# A UI gate scene file turns switches on and never puts them back

**Area:** ui, motion-fx

**Keeps happening:** Scene files in `tools/cloudcheck/uigate-scenes/` run in name order after every scene in `uigate-scenes.luau`. Before issue 2855, a file that called `h.flag(x, true)` with no `close` left `x` on for every later scene file. Since issue 2855, `uigate.mjs` saves every switch before a file's first scene and puts them back after its last scene, so a missing `close` can no longer reach other files. Scenes inside one file still share their switches in order.

**Seen:** PRs 2847 (BuildTabWidth, 22 switches), 2853 (TabRowStill), 3122 (RecapStripFit; Review-QA's blocker there was wrong, since the harness already restored the switches). Nightly: PRs 3378 (2026-12-17).

**Check:** A scene file that turns switches on puts them back in its `close` as a second guard (copy `TabRowStill.luau`: a `before` table, `turnOn`, a loop in `close`). This is a should, not a fail: the harness already restores switches between files (issue 2855). Before asking for it, check the restore in `uigate.mjs` is still there.

**Who checks:** Author; Review-QA (should).

**Why it matters:** A leaked switch quietly changes what dozens of later gate scenes test.

Back to [checks](../checks.md) · [vault home](../README.md)
