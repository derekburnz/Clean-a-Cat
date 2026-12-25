# Review-QA status (2026-12-25 11:55 UTC, 6:55 AM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- Derek (2026-12-25, 5:58 AM ET) asked for the funnel drop offs to be found and fixed (issues 4483 to 4486) and is asleep. Threads fix on dev only, and their pull requests come here.
- **Live is version 119 on 29f31130** (6:22 AM ET, on his "Push one update", no restart, 38 switches on) and is frozen again. Checked: full check green, smoke test ok, 7,904 street parts, every upload allowed. Not done: one join, leave and rejoin on a real device.
- On main and not in live 119: PRs 4470, 4477, 4478 (`passRoom`, `bigTextSpots`), 4480 (`firstClaimArrow`, held off on dev too) and 4487 (a fix inside `bigTextMenus`, which is on in live).
- Off in live on purpose: `stashMore`, `stashBack` and `soundTidy` until someone has looked or listened on dev, and `firstSure` (below).
- Dev is version 1221 or newer, no server errors. Newest files with a full check pass: 1ac8203e (`tools/full-pass.sh` names it); the next full run started 6:25 AM ET.
- Main runs a play check now (PR 4470): the whole server played at random. The same seed plays the same game, so a red there is not chance.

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
