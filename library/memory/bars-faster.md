---
name: bars-faster
description: Heart (patience) bars 30% faster and bars that stood full (issue 4183, barsFaster, barsMove, PR 4191)
---
- Derek 2026-12-23 9:06 PM ET (bug run, phone): "make the patient bars like 30% faster and the lower tier cats don't seem to move at all so fix that". Issue 4183, PR 4191, switches barsFaster and barsMove.
- Cause of the frozen bars (found by reading, not seen in Studio): HeartRules.spreadSince (barSpread) keeps two customers from leaving together by moving a new bar's START later; a start in the future shows a full bar that stands still. Same-length bars collide most: Commons (most of a line) and every bar in a save's first 10 minutes (all 240 s). On join (saved line restored in one second) or after a wash the 2nd, 3rd... Commons stood full 15, 30, up to 75 s more, on top of the 60 s join hold; a lone Epic or Legendary drained at once.
- barsMove: HeartRules.spreadLasts: start now, bar that much longer, same end moment. Order.span keeps the bar's own length. Drawing was never the bug (counter card reads the figure's HeartFill, 2% steps).
- barsFaster: HeartRules.FAST_TIMES 1.3, length divided by it. Common 90 to 69, Uncommon 85 to 65, Rare 75 to 58, Epic 65 to 50, Legendary 60 to 46, first 10 minutes 240 to 185. PR 4191 merged 2026-12-23 9:37 PM ET with specials kept; asked, Derek said 9:26 PM ET "rush a special its fine", so issue 4200, PR 4217 (same switch): special 240 to 185, first special 600 to 462 (HeartRules.faster).
- Kept on purpose: no cat leaves before 10 minutes of play, tutorial hold, wash hold and the 45 s pauses between washes (vault: bar stops when the wash starts). So in active play bars still stand still most of the time: that is his own earlier call, not this bug. Patience pets and builds still lengthen bars (up to about 2.1 times).
- Not checked in the game; Derek's look on dev is the real test. Watch the cat_lost event after go-live.
- Trap: prepush vault check wants a code-map file naming each new switch (library/_shared/code-map/heart-bars.md).
