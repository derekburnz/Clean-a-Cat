---
name: pick-hold
description: Recap face pick only picks the cat up, no tub walk (issue 3503, pickHold, PR 3510)
---
- Derek 2026-12-17 6:44 PM ET: "When you choose one of the cats from "my pick" don't make it take it to tub instantly make it just pick it up".
- Switch pickHold (off, client only, needs recapPick, nextCatCarry, customerCarry). shared/PickHoldRules.walksToTub(fetched, picked, on); CarryController sets fetch.picked in fetchFront, update skips walkToTub for a face pick. Next cat's fetch still walks to the tub.
- Reading: "pick it up" still includes the walk to the picked cat; only the walk on to the tub is gone.
- Preference line added on library/vault/preferences/wash-loop.md. Not yet seen in Studio or on dev.
