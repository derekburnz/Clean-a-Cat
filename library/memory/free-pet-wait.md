---
name: free-pet-wait
description: Free pet stand words by what is left: crate wait, crate ready, done (issue 4180, freePetWait, PR 4204)
---
- Derek 2026-12-23 9:04 PM ET (phone, bug run): "issue free pet text still shows when its just the 30 min crate left, change it to be something else while waiting and a red exclamation mark (when outside) when the 30 min reward is rdy and unclaimed".
- Cause: StationTitleController showed loud "FREE PET!" while GroupStandRules.left was true, and left is true at stage 2 (only the playtime crate).
- Picks (the thread's, not his words), behind freePetWait: pet left keeps "FREE PET!"; crate counting down is the calm pill "Crate in 12 min" (whole minutes, no mark); crate ready is big "FREE CRATE!" on the sign; nothing left is the plain name "Gifts". Rules in FreePetSignRules (state, waitName, name); StationTitleController.look picks them.
- The red "!" needed no new code: GroupStandRules.ready (freePetOpen) already marks a ready playtime crate and softMarks shows it only outside the spa. The spec ties words and mark together. Not seen in Studio from the cloud: if Derek sees no "!" on dev at 30 minutes, look at WalkUpController's Group entry and the GiftLit attribute (ready needs lit).
- The board on the stand's front already showed the crate, bar and clock in the wait state; untouched.
- PR 4204, opened 2026-12-23 9:33 PM ET, sent to Review-QA.
