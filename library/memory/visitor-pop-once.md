---
name: visitor-pop-once
description: One pop up when a special cat leaves a crate (issue 4281, visitorPopOnce, PR 4302)
---
Derek 2026-12-24 9:46 AM ET: "no need to have 2 popups for the special cat (catname left you a crate then right after you got a crate) just make it one".

- Kept (coordinator's pick, not his word): the one with the cat's name and the crate picture. "You got a crate! Open it in Pets" stays away after it; the Pets button's red "!" still marks the crate.
- Cause, read from code: CrateController's first crate line (player with no pet) also fired for the visitor's crate. Same family as giftOnce (4145) and cratePopOnce (4137): any new way to give a crate with its own notice must be added to the one firstLine function.
- Client only. Merged 2026-12-24, live in version 117 with the switch on in dev and live. Not yet seen in the running game: needs a fresh save (Settings, Reset my game), then the first special visitor's wash before opening any crate.
