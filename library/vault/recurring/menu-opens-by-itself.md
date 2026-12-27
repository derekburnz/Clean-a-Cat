---
name: menu-opens-by-itself
description: A card, window or pop-up opens by itself or covers play
tags: [vault, recurring, ui, gameplay]
areas: [ui, gameplay]
match: ["opens by itself", "auto-open", "auto open", "opens on its own", "covers play", "pops up by itself", "opens itself"]
---
# A card, window or pop-up opens by itself or covers play

**Area:** ui, gameplay

**Keeps happening:** Check-in cards opening mid-wash, gift pop-ups, notices in the middle of the screen, stalls auto-opening. Derek has asked many times: no menu opens by itself.

**Seen:** Issues 1210, 1280, 1385, 1513, 2320; verdicts on PRs 300, 568, 616, 792, 915, 1783. Nightly: PRs 3533 (2026-12-24). Nightly: PRs 4666 (2026-12-27).

**Check:** Search the diff for code that calls a window or card `open`/`show` from anything but a tap or a walk-up ring the player entered (`grep -n "open(\|show(" <changed UI files>`). A new pop-up type goes through the ask line, is gated and rate-limited, and never sits over a full-screen menu. Only exception: the notification opt-in after the tutorial and 3+ minutes.

**Who checks:** Author; Review-QA (fail; QoL item 3).

**Why it matters:** Project instructions: "No menu opens by itself."

Back to [checks](../checks.md) · [vault home](../README.md)
