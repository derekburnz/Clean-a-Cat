---
name: helper-reach
description: Helper cats stacked on one spot, customers leaving early (helperReach, issues 4194, 4195, PR 4221)
---
- Derek 2026-12-23 9:18 PM ET, phone bug run: "helpers are picking up cats we cant see and they stack inside eachother and are invisible it should share the same pool of cats". 9:19 PM: "the customers that have their cats taken from helpers start walking to waiting area before helpers actually take them". He wants one issue per bug: 4194 and 4195, one PR (4221), one switch helperReach.
- Cause: helpers always used the player's line, but WorkerService took the customer out at the set-off and left a copy of the cat on its counter spot for the walk (up to 6 s). The line's places and counter spots change at once and the step up starts 1.2 s later, helpers took one a second: the next copy went on the front spot inside the first, its customer still seen 3.2 or 6.4 studs back. HelperOwner "take" also went at the set-off.
- Fix: the helper claims (SpaService.claimForWorker), the take is at the pick moment (takeClaimed). One helper on the way to the counter at a time; a claimed cat or one whose customer is still stepping up (FigureService.standing) is kept back. Claim runs out by itself. Player may take a claimed cat: helper walks back with nothing (FetchCat ""), picks again.
- Thread's picks, not Derek's: one helper at a time (cost: 3 helpers took 4 cats in 150 s where they took 5); player can still take a claimed cat.
- Method: the real SpaService and WorkerService run in tools/cloudcheck's fake game (steps in library/areas/gameplay/CONTEXT.md, Known traps). Permanent test: "helpers" case in linecheck.luau. prepush --screens did not run the line check for this diff: run `node tools/cloudcheck/linecheck.mjs` by hand.
- Known leftover: if the player takes a cat ahead of a claimed one during the walk, the claimed customer steps up and the cat is lifted one place from where the helper stops.
- Not seen in Studio or on dev when written.
