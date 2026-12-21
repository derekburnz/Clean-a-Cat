---
name: bell-beside
description: Bells "+N" pop beside the coin pill, a quarter bigger (issue 3759, switch bellBeside)
---
- Derek 2026-12-21 9:42 AM ET: "make the +# bells pop up slightly bigger and move it to be beside the money amount up here" (picture of the top right coin pill).
- Build (switch bellBeside, off): HUD/BellPill puts the chip in the coin pill's holder, right end 10 design px left of the pill, middles level, follows the pill on BellPill.fit; size 42/34/25 (was 34/26/20). Pill hidden: old right side place.
- Gate scene BellBeside(+Goal) asserts the place. Trap: dev state pins bellWait on, so h.flag("bellWait", false) does nothing; the chip shows BEAT 0.6 s after gains, so check after advance(1).
