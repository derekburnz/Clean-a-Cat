---
name: gate-scene-switch-leak
description: A UI gate scene file turns switches on and never puts them back
tags: [vault, recurring, ui]
areas: [ui, motion-fx]
match: ["uigate-scenes", "scene file", "h.flag"]
---
# A UI gate scene file turns switches on and never puts them back

**Area:** ui, motion-fx

**Keeps happening:** Scene files in `tools/cloudcheck/uigate-scenes/` run in name order after every scene in `uigate-scenes.luau`, and `Scenes.close` does not reset the switches a file turns on. A file that calls `h.flag(x, true)` with no `close` leaves `x` on for every later scene file, so those scenes stop gating what players see (a text size switch changes every later scene) and some pass or fail for the wrong reason.

**Seen:** PRs 2847 (BuildTabWidth, 22 switches), 2853 (TabRowStill), 3122 (RecapStripFit, textSizeFit and four more left on).

**Check:** Every scene file that turns a switch on records its value first and puts it back in its `close` (copy `TabRowStill.luau`: a `before` table, `turnOn`, a loop in `close`). Rerun the later scene files at a non-dev-state size (`--profile phone`) to see they match main.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** A leaked switch quietly changes what dozens of later gate scenes test.

Back to [checks](../checks.md) · [vault home](../README.md)
