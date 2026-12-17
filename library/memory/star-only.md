---
name: star-only
description: Special visitor star instead of pop ups (issue 3281, switch starOnly, PR 3380): design, limits
---

Derek 2026-12-16 8:43 AM: arrival pop ups ("this cat has arrived, only you can wash it") are too big and add bloat. Show a star above the special customer or cat instead, a gentle sign, maybe a red exclamation mark for a player's first one. No pop up.

Build (issue 3281, PR 3380, switch starOnly, needs specialVisitors):
- The gold star over a special visitor already existed (Effects/VisitorArrival, issue 528). With starOnly on the server sends no arrival notice and Suds's "A special visitor!" guide card is cut.
- First time mark: small red round "!" on the star's corner until the save washes its first visitor cat. Server sets Player attribute VisitorFirst; VisitorController puts FirstMark on the figure; VisitorArrival draws it. Drawn in code, no new picture.
- Kept on purpose (a thread's picks, not Derek's call): "Cat Bomb! A rare cat is on the way" (answer to the player's own press), "moved into your window", "works here now", and the Who's next window headline.
- Not done: no star on the special cat once it sits on the counter (its rarity ring shows Special there). The mark's size and place were not seen in Studio.

Trap: prepush --full on a cloud thread ran its UI gate 75 minutes on the first four of fourteen sizes (2026-12-16); stopped it and pushed on the quick set, noted on the PR.
