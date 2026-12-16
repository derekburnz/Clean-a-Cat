---
name: menus-not-filling-phone
description: A window sits low or small on a phone, or its frame jumps when a tab or toggle changes
tags: [vault, recurring, ui]
areas: [ui]
match: ["off centred", "off centered", "not using the entire screen", "fill more of a phone", "fill the screen", "towards the bottom", "resizing", "stretching", "flashes", "cut off on the sides"]
---
# A window sits low or small on a phone, or its frame jumps

**Area:** ui

**Keeps happening:** A new or changed window is laid out for a PC and shrunk for a phone, so it hangs low, leaves empty screen, cuts a row off or changes size when a tab or toggle changes. Derek sees it in his phone test and has to say it again.

**Seen:** Derek 2026-12-09 ("menus use more of the phone screen"), 2026-12-15 ("the menus are off centred and not using the entire screen still"), 2026-12-16 (resizing, flashing tabs, cut off rows). Issues 2852, 3223, 3239, 3242, 3243, 3278, 3280, 3322.

**Check:** In the window's UI gate scene at the phone sizes: the card is centred left to right and in the room under the top bar, uses most of the screen (the 2026-12-16 audit found 93 to 95% wide is normal), nothing is cut at a side, and the frame is the same size on every tab and with every toggle either way (scenes `TabFrame` and `RecapMiddle` show how to assert it). A phone layout may differ from the PC one. Use `Window` (`keepOnScreen`, the tab frame hold) instead of sizing by hand.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** Most players are on phones, and he tests there first.

Back to [checks](../checks.md) · [vault home](../README.md)
