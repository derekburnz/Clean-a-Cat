---
name: looks-swap
description: Looks tab lag (issue 3723, looksSwap, PR 3799) and Spa decor in Upgrades (3724, spaDecorTab)
---
- Derek 2026-12-21: "little lag spikje when switching between these tabs" (Looks tabs), then "switching between looks/pets tab is slightly laggy".
- Cause: a Looks tab tap rebuilt the whole window (~950 pieces) twice: RoomFill spare flips (69/12, 9/67) because windowBig grows an overflowing grid, which redrew again. Pets to Looks rebuilt it every visit (539, then 1062, then 1572 pieces).
- Fix (switch looksSwap, PR 3799, merged 2026-12-21): tab or chip tap redraws only the tab row, status line and tiles inside the placed grid (swap); gridH uses the fullest tab; a reopen keeps the drawing when base key, state, tab, filter and spare match (spare ignored when overflowing). Gate scenes LooksSwap, LooksKeep (close must set looksSwap off again, Review-QA ask).
- Spa decor (switch spaDecorTab, Derek: "should be moved to its own tab in upgrades"): CosmeticsWindow now has two views (Looks, SpaDecor); SpaDecor is a tab in the Build group, grouped tabs walls/counter/lights/roof/holiday/sign (CosmeticsViewRules.DECOR_GROUPS), no status line, chips in the tab row. Looks drops the theme tab when on.
- Trap: removing the status line in Looks opened a 120 px emptyspace band at ipadminidev (rows over gridH drop the spare); kept the trim to SpaDecor only. One-row Spa decor groups are allow-listed for emptyspace.
- Issue 3768 server part (one look per slot): see wear-slots.md (wearSlots, PR 3827).
- Issue 3809 (Looks too high over Roblox buttons): not reproduced in the gate (1859x969 frame by frame too) nor in Studio on the PC (Sync, 94 switches). Derek's card ~930 px in a 911 px room. Guard switch underBar (PR 3841): measured card/tabs/badge top moved under the room top, X tucked; gate scene LooksUnderBar (Forced moves card up by hand). Limit: a too-tall card spills at the bottom. Trap: the gate's topbar check counts the badge and tabs above the card (a06dev).
