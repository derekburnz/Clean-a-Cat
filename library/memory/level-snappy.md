---
name: level-snappy
description: Lag on a helper's Level up in Helpers (issue 4012, levelSnappy, PR 4036)
---
- Derek 2026-12-22 5:27 PM ET: "minor lag when clicking levelup on a helper".
- Causes, read from code, not timed in game: the row waited for the server, then one level up redrew the whole Helpers window up to 4 times (coins to setHelperTub, coins short, level, setPets), each with a new 3D copy of every helper (helperModelFaces).
- Fix: HelpersController.showAhead shows the level at the tap (pending 3 s, HelperViewRules.applyPending); HelpersWindow.freshen draws only the changed row and keeps the picture. Open, tabs and look changes still draw it all.
- Not behind the switch: RequestWorkerLevel limit 1 to 2 a second, because the button takes a tap every 0.6 s and taps were lost.
- Gate scene file LevelSnappy compares a kept row with one drawn anew: a good pattern for other "draw only what changed" work.
- If he still feels lag, look at the coin pill, sounds and coin effects, which still wait for the server.
