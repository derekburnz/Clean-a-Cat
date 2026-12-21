---
name: save-creep
description: Loading screen stuck on 90% (issue 3718, saveCreep, PR 3728): cause, fix, how to test
---
- Derek 2026-12-21 9:12 AM ET: "issue 1 - loading screen stuck on 90%".
- Cause (from code, not seen live): saveWait holds the percent at NOT_LOADED_CAP 90 until Visits is set, up to SAVE_MAX_SECONDS 30. ProfileStore waits on another server's session lock (fast rejoin, crashed server, stopped Studio test) for 5 to 40 s (SESSION_STEAL 40), so the bar froze at 90.
- Fix, off switch saveCreep: held percent creeps 90 toward 98 (CREEP_SECONDS 10), never 100 before the save or the 30 s cap; one output line "LoadingScreen: save took N s" past 5 s; StarterService sets Visits first in onLoaded.
- Test on dev: loadingScreen, saveWait, saveCreep on; leave and rejoin at once. If the output line never shows and it still sticks, the cause is elsewhere (look at AdHold, which holds at 100, not 90).
- Same PR 3728, issue 3785, off switch skipSteady (Derek 2026-12-21 10:02 AM ET: "skip button keep stretching and teleporting across screen"): his picture was the Event Booth intro Skip (UI/BellIntroCard), not the loading screen. Cause: Track sized as a share of an AutomaticSize.X lip, so they grew each other every frame. Fix: fixed sizes from the word, card moved left of Skip or lifted above it. Trap: never size a child by scale inside an AutomaticSize parent on that axis.
