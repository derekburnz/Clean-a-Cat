---
name: window-empty-space
description: A window keeps a big empty band under its content on some tab or screen size
tags: [vault, recurring, ui]
areas: [ui]
match: ["empty space", "blank space", "dead space", "bunch of empty"]
---
# A window shows a big empty band

**Area:** ui

**Keeps happening:** A window takes a fixed height (often the tallest tab's, or "fill the phone") while one tab holds a single short row, so most of the card is blank.

**Seen:** Looks grid "cut off with blank space under it" (issue 3516, looksFill, 2026-12-17); Daily tab of the Rewards window "a bunch of empty space and it looks weird" (Derek 2026-12-19).

**Seen again:** Supplies rows stopped three quarters across, "white space on right side menu of supplies" (Derek 2026-12-24, issue 4283): the tab group made the card wider than the window asked for. Lay rows out from `card.Size.X.Offset` after `Window.fit`, never from the width asked for. The gate lists such strips as the warning `sidespace`.

**Check:** In the window's gate scene on every tab at phone, tablet and desktop: content covers most of the body (no empty band taller than a row). Filling a phone means the content grows into the room (bigger cards and pictures), never padding. If the frame must stay one size across tabs (menus-not-filling-phone), the short tab's cards grow or centre in it; the frame does not shrink and jump.

**Who checks:** Author; Review-QA (fail).

**Tool:** UI gate check `emptyspace` (issue 3594): a blank band across a window's body taller than 56 px and 18% of the body. Run the window's scene: `node uigate.mjs --profile phonedev --scene <Scene>`; findings print under "Window checks". Warnings until today's list is cleared (shared folder `work/3594-window-checks/offenders.md`), then it fails in dev's switch state; a known case goes in `tools/cloudcheck/uigate-window-allow.txt` with its reason.

**Why it matters:** Empty space reads as something missing or broken.

Back to [checks](../checks.md) · [vault home](../README.md)
