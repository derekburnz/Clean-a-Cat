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

**Seen:** Derek 2026-12-17 ("cat pass a little laggy on first open", issue 3520, switch passOpenSmooth), 2026-12-19 ("crates menu when opened you can see everything load in quickly but its weird seeing it all load in", issue 3584). Loading screen tips and pictures must be "there at once, never loading late" (2026-12-09, 2026-12-16).

**Check:** Open the window for the first time in a fresh join (or its gate scene with nothing cached): what shows on the first visible frame is the finished window. Ways that worked: build the body while the window is hidden and show it on the next frame; preload the window's picture ids (`ContentProvider:PreloadAsync`) when the player walks near or at join, not on open; fill rows in view at once and the rest off screen (the CatPass method, memory `pass-open-smooth`). A redraw on show never destroys and rebuilds every row.

**Who checks:** Author; Review-QA (fail).

**Tool wanted:** a UI gate check that counts a window's pieces on the frame it shows and again a moment later; a jump means it loaded in view. Filed as a tools issue (see checks.md line).

**Why it matters:** A window that assembles in front of the player looks broken and cheap, most of all on a phone.

Back to [checks](../checks.md) · [vault home](../README.md)
