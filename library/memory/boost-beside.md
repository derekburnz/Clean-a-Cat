---
name: boost-beside
description: x2 coins offer beside the money counter, then 3x once 2x is bought (4298, 4304)
---
- Derek 2026-12-24 9:56 AM ET, with pictures of the x2 coin ("5 Robux") and the coin pill: "issue honestly move this pass on screen to be next to the money up here". Issue 4298, switch boostBeside (off).
- Derek 2026-12-24 10:00 AM ET: "issue if someone buys 2x replace this same area with 3x". Issue 4304. The ladder already did this at once (CoinBoostViewRules, 2358); only a check was added. After 3x the spot shows 4x while quadCoins is on, then nothing.
- Build: HUD/BoostSpot places the button left of the coin pill on every screen; still while coins count up (BoostBesideRules.inset). The Starter Pack tile did not move. Bells "+N" steps left of it, or under it at 705 x 338.
- Trap: dev state gate sizes pin a new switch on, so older scenes that assert a button's old place (PhoneMenu, ThumbClear) must follow the switch.
- Trap: advance(200) in a gate scene costs minutes at every size; with boostBack a scene needs no 3 minute wait.
- Pictures: shared folder work/4298-boost-beside/.
