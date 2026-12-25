---
name: starter-passes
description: Starter Pack card in the Passes top row (4138) and its price button buying at once (4139), PR 4156
---
- Derek 2026-12-23 5:51 PM ET: "add starter pack into passes top row until its no longer available", then "aswell as featured (how it is now)". Issue 4138, switch starterInPasses.
- Derek 2026-12-23 5:52 PM ET: "no need for a 2nd popup after clicking the 99 robux that should prompt to buy instead of showing the 2nd screen, the 2nd screen should only be if they click info". Issue 4139, switch starterBuyNow. Same call as the x2 coins button (issue 4135).
- Built in one PR (4156), two switches, both off by default. The thread has one branch, so two PRs were not possible at once; rule 5 allows one switch per feature in one PR.
- Picks (mine): the pack is first in the Passes top row and shares it with Every Pass, half each (StoreTabRules Entry.top, sharesTop); alone it takes the row. "On offer" is the test Featured uses (ShopController.starter: the server sets the end attribute only while the clock runs and no part is owned).
- Buy now: the price button sends the existing RequestStarter, so no server, remote or save change. The "i" (CrateOddsStrip.dot with its Says changed) opens the Starter window. On Featured's big card the "i" is on the picture's corner; with no picture it stands after the name (that path was not seen in a gate picture at any size I rendered).
- Trap: an "i" on the big card's top right corner crowds the window's X and the Save chip on phones. selene fails two if branches with the same body (if_same_then_else): join the conditions.
- The HUD Starter button and the phone quick menu tile still open the window; Derek's words were about the Shop card.
