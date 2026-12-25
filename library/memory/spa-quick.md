---
name: spa-quick
description: Spa Level 2 builds in 30 seconds, was 5 minutes (issue 4289, spaQuick)
---
- Derek 2026-12-24: "make spa level 2 30 seconds".
- Built: switch spaQuick (needs spaTiers, buildLines). Base time in SpaTierRules stays 5 min. Price, needed pieces and Spa Level 3 (1 h) unchanged.
- One table of quick builds now in BuildRules (QUICK: item, switch, seconds), shared with hotelQuick. A build already running is cut by BuildRules.shortenQuick (was shortenHotel). The next "make X build faster" ask: add a line there, a switch, and the switch name in BuildWindowController's flags list.
- No Finish now price on it while buildProgress is on (none under 60 s).
- PR 4310 merged 2026-12-24, on dev in version 1193 with the switch on. No build timed in the running game yet; not on live yet.
- Trap: with many merges close together each one cancels main's check, so the automatic dev publish runs end green but skip the upload. Look at the "Build with Rojo and upload" job; if it keeps skipping, dispatch publish.yml by hand (dev, new_switches true).
