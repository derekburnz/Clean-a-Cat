---
name: one-crate
description: Seated owners showed a second crate in the hand (issue 3934, oneCrate, PR 3946)
---
- Derek 2026-12-22: no crate in a seated customer's hand while theirs is on the floor.
- Cause (read from code, not reproduced in Studio): Spa/OwnerPickup hid the hand crate with LocalTransparencyModifier. The wash screen saves and restores that value for everything near the tub, so a crate set down during a wash showed again when it closed.
- Fix: hide with the part's own Transparency, saved and put back (WaitCarrierRules.hideHand, showHand).
- Trap: anything hidden during a wash must not rely on LocalTransparencyModifier.
- If still seen on dev: owners beside the seats (more owners than seats) keep the hand crate on purpose, with none on the floor.
