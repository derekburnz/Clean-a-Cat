---
name: spa-side
description: Spa Level checklist as a bar on the Build window's left side (issue 4205, spaSide): design, traps
---
Derek 2026-12-23 9:30 PM ET, from his phone during a bug run, no picture: "issue - put spa level up checklist showing whats needed as a bar along the left side menu of build as its a little too cluttered right now". Issue 4205, switch spaSide (off, on in dev by itself; needs tierBar), client only. Vault line on menus-and-windows.

Design (the thread's picks; Derek has not seen it in the game yet):
- With the switch on the wide Spa Level card leaves the stack over the tabs (on a phone: the list's first place) and stands as a cream bar down the left side, under the top strip, as tall as the tabs and list together. Tabs and rows take the room to its right.
- In the bar: the level's picture with its number, "Spa Level" over "1 → 2", the "0/3 built" bar, then one line per needed build: picture, name, and a tick once built, the hammer while it is built, an empty ring before.
- Where the bar is short (a short phone with a build running in the top strip) the lines become one row of pictures with the mark on a corner.
- Once every piece stands the lines stay, all ticked, and the level's green Build button sits at the bar's foot; while the level is built it says Building, then Ready (buildOne's words).
- No "Next: X" line any more: the list itself shows what is left.
- PC: the window asks for 210 design px more width so the rows keep theirs. Not on short screens (a phone's window is already the room's width).
- A window too narrow (rows under 600 design px) or too short keeps the old card.
- Files: shared/BuildSideRules.luau (spec), UI/BuildSide.luau, UI/BuildWindow.luau (redraw's sideWide and take, drawSide, sideFoot), scenes uigate-scenes/SpaSide.luau, code map spa-side.md.
- Pictures: shared folder work/4205-spa-side/ (before and after, phone and PC; cloud renders draw asset pictures blank, so ticks and hammers look like empty boxes there).

Traps:
- The bar follows the list's Size signal, because Window trims or grows the list after a redraw.
- A window made wider at default switches on a short screen put its X over the coin pill (closecoins at smallphone, phonecomfort, notchphone). Hence no extra width when short.
- Rows narrower than about 600 design px fail coverpic and cut (the lock words cover the bonus pictures), so on a PC the window must grow, not the rows shrink.
- A name on one line was cut at notchdev ("Painted Counter"): a line is never under two lines of words tall (52 design px), else the picture row.
- Older scenes that read the card (BuildNowOne's "Building: X" line, RightWordsBuild's one-line name) were taught the bar. The quick screen check's cap of 20 left 150 Build scenes out: run `node uigate-pick.mjs --max 175` (about 55 min).
- A temporary dev size for PC pictures: add a line `{ name: 'pcdev', width: 1280, height: 720, touch: false, inset: 58, devState: true }` to DEVSTATE_PROFILES in uigate-checks.mjs, never commit it. For before pictures at dev sizes put the switch in dev-switch-hold.txt for the run.
