---
name: hotel-quick
description: Cat Hotel builds in 10 seconds, was 20 minutes (issue 4188, hotelQuick, PR 4201)
---
- Derek 2026-12-23 (from his phone, bug run): "lower the cat hotel upgrade to 10 seconds it unlocks a fun part of the game that gets players to stay".
- Built: switch hotelQuick (needs catHotel, expansionDoor). BuildRules.item gives the Cat Hotel 10 s with it on; the base table stays 20 min, so old tests that pin 20 min still hold. Price 1,500 unchanged.
- A hotel build already running with the old time: BuildRules.shortenHotel (called in BuildService.finishFor) moves its end to at most now + 10 s, never later, and sends the new end time.
- Thread's picks, not Derek's: Hotel Room 3 (30 min) and Room 4 (1 h) left alone, since the hotel opens with rooms 1 and 2. Say so if he wants them cut too.
- Finish now price goes by time left and shows none under 15 s, so the 10 s build never shows one.
- Not seen on dev when written.
