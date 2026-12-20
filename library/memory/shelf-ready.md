---
name: shelf-ready
description: Crates window pictures popping in on open (issue 3584, shelfReady, PR 3609): cause, fix, limits
---
- Derek 2026-12-19 7:44 PM ET: "crates menu when opened you can see everything load in quickly but its weird seeing it all load in". Read as the Crates window (UI/CrateShelf, from the Pets window's crates row), not the Shop's Crates tab (another thread removed that tab the same evening).
- Cause (from code, not measured in Studio): CrateShelf builds every card on open; each crate picture, icon and pet portrait then fetched and showed one by one.
- Fix, switch shelfReady (client only): while Pets or Crates is open, the cards' picture ids are drawn at 1 px, 0.99 transparent, in a ScreenGui at DisplayOrder -1000 and PreloadAsync'd (Preload's warm method); dropped when both close to save texture memory. On open, any ImageLabel with IsLoaded false keeps a card-coloured cover (Motion.coverBody, the tabFade covers held) up to 0.6 s.
- PR 3609 merged 2026-12-19 8:43 PM ET. Not yet seen on dev.
- Gate trap: the UI gate shim has no IsLoaded, so code reads `(d :: any).IsLoaded == false`; nil means no cover. The gate proves layout only, not the look. Needs Derek's eye on dev.
