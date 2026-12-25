---
name: recap-clean-only
description: Result card shows only the clean picture, recapBeforeAfter held off (issue 4173, PR 4197)
---
- Derek 2026-12-23 8:54 PM ET, phone, no picture: "the showing dirty to clean on goal sign is not needed just show the clean picture after in top left without the loading from dirty to clean animation".
- Which element (thread's reading): the result card's before and after pair (UI/RecapBeforeAfter, switch recapBeforeAfter, issue 3093). It is the only cat picture in the game that plays dirty to clean, and the portrait sits at the card's top left. "Goal sign" taken as the result card (where goals are claimed). The goal card itself has no cat picture. Other candidate named: the face bubbles over counter cats (RarityTag, dirty face, no animation).
- Fix: no code. recapBeforeAfter on the dev hold list (dev-switch-hold.txt), set false on dev and studio 2026-12-23 (flags.yml), to go false on live with the next live push. With it off Recap.redraw draws the one clean portrait on card and strip. Switch and code stay for rollback.
- Kept off Recap.luau and RecapBeforeAfter.luau because issue 4165 (bow in pictures) works in them; its bow now matters on the single portrait, the pair's "after" picture no longer shows.
- Gate scenes that set recapBeforeAfter true themselves (RecapBeforeAfter, RecapCalm, RecapMiddle, RecapTidy, RecapEven, RecapStripFit) still test the pair layout; a later cleanup could move them to the single portrait or remove the pair code (rules.md section 9 on cleanup PRs).
- His call is in the vault: library/vault/preferences/window-parts.md.
- Not yet seen in the dev game by Derek.
