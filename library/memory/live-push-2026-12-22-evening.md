---
name: live-push-2026-12-22-evening
description: Live 105 to 110 (night of 2026-12-22): shas, switches, no more holds, traps
---
- Issue 3996. Times are ET.
- LIVE NOW (12:34 PM 12-23): live publish of main 473e8c9e, run 51395288727. The log again says "Published version 110": the build is the same as 30647b2a (only documents, CI and a test fixture changed since), so the number did not move. The fixture PR was skipped (its only change is the sha comment). Switch compare 11:50 AM: 1145 of 1148 the same.
- Before that: 110 = 30647b2a (1:50 AM 12-23). Same game files as dev. Compare: only starterAlways, ownerTest, figureWatch differ, dev only on purpose. Not tried on a real device yet by anyone.
- 105 = eed794a2 (5:14 PM), 32 switches. 106 = 2b58051e (6:43 PM), 19. 107 = f7be4454 (7:05 PM), 4 (crateGoal hotelEarly mudSure stampQuiet). 108 = 29958ac1 (9:05 PM), 20 (adventCalm brushTurn builderOne eventDing goalFunnel goalSnug hudReady indexNoGoals indexPlainBar joinFast levelSnappy openRoom petRows shortEvery teleportSpa toolSteep toolsMaxed turnSure viewSteady washMusic) plus hudStaged back on. 109 = a14dadc5 (12:04 AM), 7 (anyTwoBuilds builderTwo buildNow buildTick crateBeside freePetSign petStacks). 110: no new switch (PR 4089).
- crateShop, crateBuyTidy and codesTabFirst are ON in live since 5:55 PM (Derek's standing OK). They no longer wait for him.
- Trap (PR 4084): buildNow left a finished build's "Tap to finish" on a controller; the words-only path in BuildTracker.redrawPin skips finished pills.
- Trap (issue 4085, PR 4092): the hourly publish-watch started FULL checks while main's own check was only queued, and starved every runner. Now it waits and asks for the quick set (check.yml input `quick`). If publishes stall, look at the queue of check.yml runs first.
- Trap: a new switch is on in the gate's dev-state sizes only once merged, so it can turn an OLDER scene red there. It cost two rounds of about 90 min this night (AdventLook, PR 4060; DeviceWordsTouchThenPad, PR 4084). A PR that changes a look should run the older scenes of that window at dev sizes.
- Trap: the map check had standing spots of doors that no longer exist (PR 4015, list WALLED in mapcheck.luau).
- Full check time this night: 47 to 100 min, and the last one took 100 with nothing else running. Plan 90. GitHub runs about 40 jobs at once and one full check is 28, so a second one makes publishes and flags runs queue.
- The publish log prints "Saved version N" first and "Published version N" after it: look for the second line. A run cancelled in between leaves only a Saved version.
- Setting switches: about 10 keys a flags run, one run at a time.
