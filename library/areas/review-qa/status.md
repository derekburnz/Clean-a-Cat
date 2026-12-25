# Review-QA status (2026-12-25 19:26 UTC, 2:26 PM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- Derek (2026-12-25, 5:58 AM ET) asked for the funnel drop offs to be found and fixed, at 8:07 AM for the fixes on live and a watch on them, and at 9:01 AM for more group joins (issues 4507, 4511, both merged). Their pull requests come here.
- **Live is version 121 on 0072ed9f** (2:12 PM ET, no restart; issue 4531 has the undo). Checked in its run: smoke test ok, uploads allowed, full check green. On since 2:14 PM ET: `lookOnce`, `inkSpread`, `decorRoll`, `groupAsk` and `groupCrates`. The push thread watches it.
- On main and not in live 121: `settleLoop` (PR 4525), `decorAny` and `decorRow` (PR 4530), `visitFunnel`, `readyFirst`, `loadWhole` (PR 4566), the group tile fixes (PR 4570) and the lighting lines (PR 4565, passed and merging).
- **`loadWhole`** (Derek, 1:04 PM ET: the loading screen ended before the menus were in, "fix asap") is on in dev and belongs in the next live push.
- PR 4567 (`bigTextTrue`) is passed at c6f74a27; its thread turns on auto-merge once its full `phonecomfort` run is green.
- gemini-connector PR 4 has CHANGES NEEDED at ed0a02af; that repo has no CI, and its own thread merges it.
- Only a real device or account can show these: how late Roblox reports a new group member's join (4516) and the join freeze on a slow phone (4518).
- Off in live on purpose: `firstClaimArrow`, `stashMore`, `stashBack` and `soundTidy` until someone has looked or listened on dev, `joinBreath` and `firstSure` (below).
- Dev is version 1232 (9ec280f4): 0 boot errors, 2 warnings, street placed, 1,274 of 1,299 switches on.

## Conditions set that a later PR must meet
- **Live is open again** (Derek, 2026-12-25; `CLAUDE.md` rule 17): checked work goes live with no ask, never with a restart.
- **joinBreath** goes on in live only together with **readyFirst** (issue 4535).
- **The lighting lines (PR 4565)** have no switch: before they go to live, the spa and the street are looked at in the real Roblox player on dev next to live 121, day and night.
- **leaveKeep** goes on in live together with **saveSlow**, never alone: alone, a join can wait for a last save with no end (review of PR 4469).
- **firstSure** stays off in live until no live server runs a build from before PR 4253.
- **Coins for Robux:** 2x and 3x Coins are multipliers, not coin sales, and the Market stall leans on that. A pull request that adds a product selling coins must check the stall and the bells to coins rate again.
- **eventGachaRobux** stays on the dev hold until Review-QA has passed its PolicyService gate and Derek has said yes.
- **Feedback reader (PR 2067):** player notes print in Actions only while the repo is private (`SHOW_NOTES`). Keep it that way; a filtered note can still hold a username.
- **Swing pieces (PR 2079):** the rest pivot is read once. If the server ever moves a Swing piece while the game runs, it must be read again.

## Waits on Derek
- Nothing from Review-QA.

## Next steps
1. List the open pull requests in all four repos and review the oldest first.
2. After each merge: main's check, the dev publish and any new switch. A job that failed on a download error (HTTP 503) only needs its failed job run again.
