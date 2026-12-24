---
name: letter-holes-and-contrast
description: Outlined words show letter holes or low contrast
tags: [vault, recurring, ui]
areas: [ui]
match: ["letter hole", "contrast", "uistroke"]
---
# Outlined words show letter holes or low contrast

**Area:** ui

**Keeps happening:** White text on green or gold buttons with the outline on the button border, not the letters; thick outlines filling letter holes.

**Seen:** Issues 1520, 1599, 1859, 2313; PRs 213 (2.41:1 contrast), 937, 973, 1116, 2524. Nightly: PRs 3586 (2026-12-24).

**Check:** Text outline is a `UIStroke` on the TextLabel (Contextual), thickness inside the letter; contrast 4.5:1 or an outline. Look at 100% zoom on a phone size.

**Who checks:** Author; Review-QA (should).

**Why it matters:** Derek decided 2026-12-06: letter holes fixed everywhere.

Back to [checks](../checks.md) · [vault home](../README.md)
