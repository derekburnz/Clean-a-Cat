---
name: daily-goal
description: Daily gift goal opens Daily, today claimable (dailyGoal, 4136); one prize pop up (cratePopOnce, 4137)
---
Derek 2026-12-23 5:50 PM ET: "the open daily gift should take you to daily gift page not the timed gifts page and it should let you claim the \"today\" one instead of saying come back tommorow when opened", then "after clicking claim it pops up twice its repetitive only needs 1". Also 5:47 PM: "remember to make issues for all issues i say" (one issue per bug he reports). PR 4155, both switches off by default.

- The goal he means is "Claim a check in gift" (step `checkin` in GuideRules.PATH); its window is called Daily.
- Cause 1: a new save's first Daily card waited 225 s of play (CheckinRules.FIRST_AT). A quick player reaches the goal sooner: Daily read "Day 1 waits for the next day you play", and the Rewards button opened the first tab with a reward ready, Play gifts.
- Fix `dailyGoal`: CheckinRules.firstAt is 0 with dailyGoal and checkinTap both on (server, CheckinService); RewardsOneRules.goalTab makes the Rewards button open the tab the current goal's Go leads to. Thread's pick, not Derek's word: ready from the start for every new save, so the Rewards "!" can show in the first minutes.
- Cause 2: one server notice ("Day 1: Royal Crate!"), but day 1's crate is a new player's first crate, so CrateController also raised "You got a crate! Open it in Pets", and any notice just after a Claim tap becomes a prize pop up (rewardBurst).
- Fix `cratePopOnce`: CrateController waits 0.5 s and drops that line when a claim's notice named a crate in the last 3 s (ToastRules.crateClaim, firstCrateDue).
- CrateController has ONE firstLine for both giftOnce (4145, a gift roll gave the crate) and cratePopOnce: a new reason to hide the first crate line goes into it, never a second function (Review-QA sent PR 4155 back for two).
- Traps: controllers do not run in the UI gate, so the pop up fix has only a spec; a scene's print is silent (ui-shim), put a log in error() to read it. prepush --screens took 30 minutes here (init.luau is a WIDE change).
- Not checked on dev yet when written: needs a fresh save (Settings, Reset my game).
