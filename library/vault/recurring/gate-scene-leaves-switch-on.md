---
name: gate-scene-leaves-switch-on
description: UI gate scene files turn switches on and never turn them off
tags: [vault, recurring, ui]
---
# UI gate scene files turn switches on and never turn them off

**Area:** ui

**Keeps happening:** Scene files run in order. A scene that turns a switch on without a `close` that turns it off leaves it on for every later scene file, so later scenes test a game that does not exist.

**Seen:** PRs 2521 (gamepadNav), 2523 (goalTapAll), 2570 (playGiftSteps, claimAll), 2584 (windowTabRow, looksClear).

**Check:** In every new or changed `tools/cloudcheck/uigate-scenes/<Name>.luau`: for each `h.flag("<key>", true)` there is a `close` with `h.flag("<key>", false)`, unless main already keeps that switch on. `grep -L "close" tools/cloudcheck/uigate-scenes/<Name>.luau` must print nothing for a scene that sets a flag.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** Order-dependent gate failures only show in the full nightly run and are slow to trace (store-and-live memory trap).

Back to [checks](../checks.md) · [vault home](../README.md)
