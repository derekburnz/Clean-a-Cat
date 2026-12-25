---
name: take-sat
description: No "Take the cat" arrow until the cat is on the counter (issue 4277, takeSat, PR 4306)
---
- Derek 2026-12-24 9:42 AM ET: "issue during tutorial don't show the take the cat arrow while its in crate wait until on counter".
- Cause: the carry attribute is "door" from when the customer sets off, so CarryController.takePoint and leadToTake pointed at the walking customer.
- Fix (switch takeSat, client only): both wait for the local CounterCatOut mark (Effects/CounterCrate), as the heart bars do. 20 s limit, then they point anyway. Rules: shared/TakeSatRules.
- Check method: load the real CarryController alone in the joincheck stand-in with a fake plot and CounterCat, switch off then on (about a minute).
- Not yet seen in Studio or on a phone; Derek tests by hand.
