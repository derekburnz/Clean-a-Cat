---
name: save-wait
description: Loading screen covers the join until the save loads (issue 3547, saveWait, PR 3549)
---
- Derek 2026-12-17 8:15 PM ET: "fix no loading screen on join while save loads".
- Cause: loadingScreen only built after the Visits attribute (set by StarterService on DataService.onLoaded) was known, and gave up after SHOW_BY 6 s. Visits on the player is the client's "save is in" signal.
- Fix, off switch saveWait: build right after the switches are read; percent held at or under 90 until Visits is set (SAVE_MAX_SECONDS 30 cap); later join then ends as before, first join (Visits 1) goes to 100 at once. adHold still holds at 100. Look unchanged.
- Limit: the first player into a fresh server can still see a short gap while LiveFlags are read (waitForRead), since the switch must be known first.
- Gate trap: UI.init's start task can still be waiting in waitForRead during early scenes; a scene that sets Visits nil then starts the live screen over later dev-state scenes (math.max nil error, RequestQueueSize missing in the shim). Setup now sets Visits 1 and the loading scenes' close puts back 1.
