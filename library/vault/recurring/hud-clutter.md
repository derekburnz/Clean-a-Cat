---
name: hud-clutter
description: The HUD gains buttons and screens get a second way in
tags: [vault, recurring, ui]
areas: [ui]
match: ["hud button", "new button on the hud", "second way in", "one way into", "hud chip", "top row"]
---
# The HUD gains buttons and screens get a second way in

**Area:** ui

**Keeps happening:** Features add their own HUD button or chip. Derek keeps asking for fewer buttons, grouped menus and exactly one way into each screen.

**Seen:** Issues 1028, 1119, 1575, 2193, 2310, 2336, 2349, 2401; memory `hud-layout`. Nightly: PRs 3826 (2026-12-24).

**Check:** A PR that adds a HUD button, chip or bubble says in its body which existing menu could not hold it. List the ways into the screen (`grep -rn "<Window>.open\|openWindow(\"<name>\")" src/client`): one only.

**Who checks:** Author; Review-QA (should).

**Why it matters:** Kids find things by picture; a crowded HUD hides play on phones.

Back to [checks](../checks.md) · [vault home](../README.md)
