---
name: shelf-whole
description: Crates window still loading in on open, third report (issue 3874, shelfWhole)
---
- Derek 2026-12-22 9:36 AM ET: "crates can still be seen loading in when menu opens", with shelfReady and shelfShow both on.
- Real causes: shelfShow's kept cards were never kept (the controller calls set() right before each open and each set counted as a change), so every open rebuilt and faded every picture; Decor Crate pieces were not in the warm list; pictures were dropped while the odds window was open; a tap before ready opened anyway.
- Fix, switch shelfWhole (client only): cards compared by content (CrateShelfRules.cardsKey), drawn while Pets is open, warm pictures kept 60 s after close, no fade for a ready picture, a tap waits 0.5 s at most.
- Lesson: test a "kept between opens" fix through the real open path (UI.setCrateShelf(cards, true) with a fresh equal list), not only refresh.
- The gate has no real pictures: needs a look on dev. The gate scene can set label.IsLoaded by hand to act out a late picture.
