---
name: treats-snappy
description: Laggy claim at the 7 day board in the spa (issue 3871, treatsSnappy, PR 3903)
---
- Derek 2026-12-22 9:35 AM ET: "little lag when claiming 7 day reward from posted in spa" (the treats board on the spa wall).
- Causes, read from code, not measured in game: the board changed only after the server's answer, then rebuilt all seven cards, once per changed attribute (CheckinReady, CheckinDays).
- Fix (client only): TreatsBoardController keeps a pending day (gives up after 5 s), draws it taken at the tap, and redraws only cards whose key changed (one per claim). Taps while pending are ignored.
- Sound, toast and cheer still wait for the server (CelebrateController, on CheckinDays). If Derek still feels lag, look there next.
- No UI gate scene draws this board; only a dev look shows the feel.
