---
name: window-loads-in-view
description: A window shows before it is ready, so pictures, icons or rows pop in while the player watches
tags: [vault, recurring, ui]
areas: [ui]
match: ["load in", "loading in", "pop in", "popping in", "laggy on first open", "loading late", "loads late", "see everything load"]
---
# A window shows before it is ready

**Area:** ui

**Keeps happening:** A window is made visible first and then filled: rows are built over several frames, or picture ids load after the frame shows, so the player sees pieces arrive one by one or a hitch on the first open.

**Seen:** Derek 2026-12-17 ("cat pass a little laggy on first open", issue 3520, switch passOpenSmooth), 2026-12-19 ("crates menu when opened you can see everything load in quickly but its weird seeing it all load in", issue 3584). Loading screen tips and pictures must be "there at once, never loading late" (2026-12-09, 2026-12-16). 2026-12-19 again for the CatPass (issue 3601, passKeep). 2026-12-21, the Crates window empty for a second (issue 3722, shelfShow) and the CatPass shaking and loading in from the Shop (issue 3762, passSteady). 2026-12-22 ("little bit of lag on winter bells first menu open", issue 3897, switch boothKeep) and "crates can still be seen loading in when menu opens" (issue 3874, switch shelfWhole, third report on the Crates window).

**Check:** Open the window for the first time in a fresh join (or its gate scene with nothing cached): what shows on the first visible frame is the finished window. Ways that worked: build the body while the window is hidden and show it on the next frame; preload the window's picture ids (`ContentProvider:PreloadAsync`) when the player walks near or at join, not on open; fill rows in view at once and the rest off screen (the CatPass method, memory `pass-open-smooth`). A redraw on show never destroys and rebuilds every row.

**Who checks:** Author; Review-QA (fail).

**Tool:** UI gate check `loadsin` (issue 3594): counts each window on its first frame and 0.5 s on, and the pictures it shows that were not preloaded before it opened. Run the window's scene: `node uigate.mjs --profile phonedev --scene <Scene>`; findings print under "Window checks". Warnings until today's list is cleared (shared folder `work/3594-window-checks/offenders.md`), then it fails in dev's switch state; a known case or a window that grows in on purpose goes in `tools/cloudcheck/uigate-window-allow.txt` with its reason.

**Why it matters:** A window that assembles in front of the player looks broken and cheap, most of all on a phone.

Back to [checks](../checks.md) · [vault home](../README.md)
