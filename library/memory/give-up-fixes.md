---
name: give-up-fixes
description: Give up sometimes dead (giveUpSure, 4169) and waiting owner staying (giveUpClear, 4170), PR 4215
---
- Derek 2026-12-23 ~8:46 PM ET, phone bug run: "give up not working sometimes after used last cat" and "if someone gives up the waiting customer stays which fills up all waiting spots causing issues". He wants one issue per bug.
- giveUpSure (4169). Dead button NOT reproduced; no single cause proven. Gaps found in code and closed: the ask was sent once with no reply on a refusal or rate limit drop; a device showing a cat the server has not in the tub was never told; a new spa's first two customers (cat.tutorial) showed the button but were refused for good. Now RequestGiveUp(catId), resend 2.2 s twice, GiveUpRules.answer wash/clear/none. If Derek still sees it dead, look next at touch (something Active over the corner) and at a photo taken but not yet paid (still refused).
- giveUpClear (4170). Cause sure: OwnerPickup's seated copy of the owner was only removed on a put back from the arms, never on CatGaveUp, so it sat 300 s per Give up. Also the cat sent back stood in front of a refilled counter (one over its places). Now CatGaveUp(id, kind, home): owner leaves the seat at once.
- Thread's picks, not Derek's calls: cat goes back to the counter to be taken again when a place is free; when the counter is full the owner goes home with the cat and the next cat is handed out; a special visitor always goes back; nothing paid. No cat is drawn in the carrier of an owner who goes home.
- Not tried in Studio. Dev check: give up the same cat five times on a phone; four Give ups, look at the seats; one with a full counter.
- Trap: StyLua is run on `src` only; running it on `tests` reformats other threads' specs.
