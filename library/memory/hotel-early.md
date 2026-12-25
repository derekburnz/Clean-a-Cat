---
name: hotel-early
description: Cat Hotel opens at Spa Level 2, no Third Tub first (issue 4000, hotelEarly, PR 4032)
---
- Derek 2026-12-22: "make cat hotel unlock able to be done at tier 2" (picture of the Build window at Spa Level 2, no Third Tub).
- Cause: the hotel was already tier 2, but BuildLineRules.ROOMS also made it wait for the Third Tub, so the goalPace goal "Open the Cat Hotel" right after Spa Level 2 could not be done.
- Built: switch hotelEarly (needs spaTiers, buildLines, catHotel, expansionDoor). Price and time unchanged. Thread's pick, not Derek's: the hotel row leads the Spa Level 2 section and the locked Hotel rooms row waits below it.
- Trap: do not add a switch to BuildRules.itemFlags for a redraw only; a spec walks every on/off mix of that list, so each one doubles its time. Add it to BuildWindowController's own flags list.
- Not seen on dev when written.
