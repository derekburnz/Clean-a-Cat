# Review-QA status (2026-12-25 16:20 UTC, 11:20 AM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- Derek (2026-12-25, 5:58 AM ET) asked for the funnel drop offs to be found and fixed, at 8:07 AM for the fixes on live and a watch on them, and at 9:01 AM for more group joins (issues 4507, 4511, both merged). Threads fix on dev only, and their pull requests come here.
- **Live is version 120 on 85c97257** (10:58 AM ET, on his "push fixes to live", no restart) and is frozen again. Checked in its runs: full check green, smoke test ok, uploads allowed, and `passRoom`, `bigTextSpots`, `bowRoom`, `shopOneBar`, `introDoorCat`, `claimWait`, `adWord`, `openLook` and `cardAfterClaim` on. Tested in Studio before the push on a local place (issue 4501), not on a real device and not against Roblox's own saves. The push thread watches it.
- On main and not in live 120: PRs 4513 (`decorRoll`), 4516 (`groupAsk`), 4518 (`lookOnce`, `inkSpread`, `joinBreath`, `songSkip`) and 4521 (`groupCrates`), all on in dev. 4525 (`settleLoop`) is passed and merging.
- Only a real device or account can show these: the join prompt and how late Roblox reports a join (4516), the join freeze on a slow phone (4518), and the loop errors gone from the error report (4525).
- Off in live on purpose: `firstClaimArrow`, `stashMore`, `stashBack` and `soundTidy` until someone has looked or listened on dev, and `firstSure` (below).
- Dev is version 1228 (0072ed9f): 0 boot errors, 2 warnings, street placed.
- The laptop size in dev's switches (`laptopdev`) had its first full check on 85c97257: green. A commit from before PR 4500 can no longer pass a full check.

## Conditions set that a later PR must meet
- **Live freeze:** no live push and no live switch change until Derek's new word (`CLAUDE.md` rule 17). A pull request that needs one waits on dev.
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
