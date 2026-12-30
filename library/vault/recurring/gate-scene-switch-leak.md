---
name: gate-scene-switch-leak
description: A UI gate scene turns switches on and never puts them back (the harness now does it)
tags: [vault, recurring, ui]
areas: [ui, motion-fx]
match: ["uigate-scenes", "scene file", "h.flag"]
---
# A UI gate scene turns switches on and never puts them back

**Area:** ui, motion-fx

**Keeps happening:** Scene files in `tools/cloudcheck/uigate-scenes/` run in name order after every scene in `uigate-scenes.luau`. Before issue 2855, a file that called `h.flag(x, true)` with no `close` left `x` on for every later scene file. Since issue 2855, `uigate.mjs` saves every switch before a file's first scene and puts them back after its last scene; since issue 3822 it does the same around each scene of `uigate-scenes.luau` (six of those left a switch on for every later scene, `crateShop` and `settingsGrid` among them). Scenes inside one file still share their switches in order.

**Seen:** PRs 2847 (BuildTabWidth, 22 switches), 2853 (TabRowStill), 3122 (RecapStripFit; Review-QA's blocker there was wrong, since the harness already restored the switches). Nightly: PRs 3378 (2026-12-17). Sent back for a missing close with no harm done: 3749, 3799, 3817, 3821 (2026-12-21), which led to issue 3822. Nightly: PRs 3524, 3535, 3586, 3661, 3775, 3819, 3824, 3826 (2026-12-24). Nightly: PRs 4402, 4513 (2026-12-25). Nightly: PRs 4836 (2026-12-28). Nightly: PRs 5068 (2026-12-30).

**Check:** None for authors or Review-QA: a scene file needs no `close` for switches, and a PR is never sent back for one. `close` is only for other state (a setter of your own, a player attribute). `uigate-switch-test.mjs` runs on every PR and fails if the harness stops putting switches back.

**Who checks:** The script.

**Why it matters:** A leaked switch quietly changes what dozens of later gate scenes test.

Back to [checks](../checks.md) · [vault home](../README.md)
