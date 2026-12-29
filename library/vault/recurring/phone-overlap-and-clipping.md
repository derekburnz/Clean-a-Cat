---
name: phone-overlap-and-clipping
description: UI overlaps, clips or cuts off on phones
tags: [vault, recurring, ui]
areas: [ui]
match: ["overlap", "clips", "clipped", "clipping", "cut off", "cuts off", "iphone 7", "smallest phone", "thumbstick", "tap target"]
---
# UI overlaps, clips or cuts off on phones

**Area:** ui

**Keeps happening:** The most common bug Derek files: titles cut off on iPhone 7, badges over portraits, rows colliding, cards cut off, things under side buttons or the thumbstick.

**Seen:** Issues 1038, 1182, 1256, 1462, 1575, 1598, 1859, 1889, 2484, 2310, 2383; about 48 issue titles. Nightly: PRs 2701 (2026-12-11). Nightly: PRs 3104, 3524, 3533, 3535 (2026-12-24). Nightly: PRs 4333 (2026-12-24). Nightly: PRs 4666 (2026-12-27). Nightly: PRs 4789 (2026-12-28).

**Check:** Run the gate scene for the screen at all sizes (`node uigate.mjs --sizes $(node uigate.mjs --gated --list | paste -sd,) --scene <Name>`), then the `--screens` prepush. Look at the smallest phone with chat open and in landscape. Tap targets 44 real px or more. Longest text in each label.

**Who checks:** Author; Review-QA with the QoL checklist (item 1).

**Why it matters:** Derek plays and judges on his phone.

Back to [checks](../checks.md) · [vault home](../README.md)
