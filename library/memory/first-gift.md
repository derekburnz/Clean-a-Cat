---
name: first-gift
description: First town gift is a crate or better (issue 3312, switch giftFirst, PR 3395): design, limits, traps
---

- Derek 2026-12-16 9:15 AM ET: "script a good reward in their first crate to be at least a crate or better". Read as the town gifts (gift boxes around the map, TownGiftRules), not paid crates.
- Design: a save with no `townGifts` field never picked up a gift, so that existing field is the saved mark (no new save field). First gift rolls `TownGiftRules.pickFirst`: only the table's crates and pets, by their shown chances scaled (18, 10, 6, 2 of 36). Players who already found a gift keep the normal table.
- Runs only with `giftFirst` and `pets` on. After Review-QA's CHANGES NEEDED (odds always shown): the server sends `first` as the fourth value of TownGiftOpened, and only that one pop-up's odds card shows "First gift: a crate or better" over the first gift's own chances (50%, 27.8%, 16.7%, 5.5%, `firstRows`). Later pop-ups show the normal table. Lesson: a roll with its own chances must show those chances, not only a line of words.
- Limits: town gifts run only in the Winter Bells dates with christmasEvent and townGifts on. The first gift pop-up itself does not say "first gift"; only the odds card does.
- Trap: `prepush.sh --full` UI gate did not finish in 75 minutes in a cloud thread on 2026-12-16 (stopped). A single scene runs in 15 s: `node uigate.mjs --profile phone --scene <Name> --out /tmp/look`.
