---
name: screen-check
description: Quick per-PR screen check prepush --screens (issues 3702, 4271): how it picks, timings, traps
---
- Derek 2026-12-20 OK'd a faster per-PR screen check (issue 3702, PR 3709). Derek 2026-12-24 asked why checks take so long and said "looks good" to: before a PR only the changed screens and a few key ones, the full check before live unchanged (issue 4271, PR 4328).
- tools/cloudcheck/uigate-pick.mjs since PR 4328: at most 16 scenes. Changed scene files plus the strongest picks, up to 8, at all 18 sizes; the rest and the smoke scenes (Shop, Pets, Settings, Quests) at 5 key sizes. It prints what it left out.
- `--screens` leaves the scene check and the leak check to GitHub, which runs both on every PR.
- Measured on 4 cores: 13.8 min in all on PR 4269's change (screens alone took 25.7 before), 11 min on a tools change. Replaying PR 4154's change still finds its real Shop card fault.
- Why it was slow: a scene file's `close` runs after EVERY scene, and four files (HudStaged, JoinFast, WashTidy, TabFill) wait about 30 s of game time in theirs. `uigate.mjs --short-close` skips those waits; only the picker uses it. Since issue 4337 (PR 4342, merged 2026-12-24 4:15 PM ET) the full check runs those waits in 1 s frames (`longFrames`): one dev part 53 min instead of 87 on a cloud box, 162 of 162 pictures identical, the nightly's order fault still caught. If a full check goes red only by scene order after that, look there first. The rest of a close is about 100 real resets: leave them.
- Trap: comparing two gate runs, give each its own --out folder; a later short run overwrites scenes and looks like a difference. One old-style part takes over 2 hours with four runs side by side, past the background limit.
- Trap: console.log then process.exit into a pipe cuts the text, so the picker saw 201 to 986 of 1,259 scenes. Fixed in PR 4328.
- Trap: loading only the picked scene files changes drawings; skipping closes between scenes of one file does too.
- Trap: all 18 sizes at once runs out of memory (about 1 GB each); the picker passes --jobs = cores.
- Trap: a picked subset is a new scene order, so order leaks show as false fails. The picker rebuilds each failing size and scene alone; gone alone = "order note", not a fail.
