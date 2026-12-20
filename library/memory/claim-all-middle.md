---
name: claim-all-middle
description: Claim all centred in Quests and added to Index rewards (issue 3512, claimAllMiddle)
---
- Derek 2026-12-17 6:49 PM ET: Quests Claim all "looks cutoff and a little odd just being its own row and button in a corner maybe centre it"; same minute: "index rewards is missing a claim all button".
- Issue 3512, switch claimAllMiddle (needs claimAll). One look in UI/ClaimAllButton: green, gift picture, red count; centred row with 12 px room above so the count is not cut by the scroller. Quests Awards uses it; Index draws it over the banner whenever 2+ steps wait on any page (before, the Index's Claim all only showed as gold banner text when the current page's own step was ready), and the banner button is a plain Claim then.
- Kept its own row (Derek asked to centre it) though the vault says claim buttons sit on their card: Claim all has no card.
- Gate scene ClaimAllMiddle checks centred and the count inside every clipping parent.
