---
name: gift-clear
description: Ideas Board stop also opened the town gift card (issue 3628, giftClear, PR 3634)
---
- Sync's Studio check 2026-12-20 (PR 3627): one stop at the Ideas Board opened What's new and a "Bubble Crate!" gift card.
- Cause: not a stand ring. A random Christmas town gift (TownGiftService.findSpot, ring radius 28 to 108) spawned 5 studs from the board's Look spot; pickup REACH 6 took it in the same stop.
- Fix behind giftClear (needs townGifts): no spawn within STAND_CLEAR 20 studs past any stand body in Town.Stations (bounding box circle). 20 = ring reach about 13 past a body + REACH 6.
- Ring check (PR 3614, not merged then) ran locally from that PR's files: npm ci in tools/cloudcheck first, then node ringcheck.mjs --on <switch>.
