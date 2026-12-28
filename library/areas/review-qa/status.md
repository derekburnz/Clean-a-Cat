# Review-QA status (2026-12-28 09:12 UTC, 4:12 AM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- **Live is version 125 on fead9b53**, no restart. The next live push takes 262222ca or newer: PRs 4856, 4907, 4923 and 4929, which it waited for, are in main. Issue 4662 holds the steps.
- Passed and merging by themselves: PRs 4930 (`dirtWhole`), 4892 (`builderGone`), 4904 (`questTen`), 4932 (three roof pictures).
- **PR 4926 (Cat Pass season 2):** read at fac578d0, nothing wrong found. Its thread sends one more fix, because the gate's clock stands before season 1. Then run the older pass, Looks and Index scenes at phonedev.
- **PR 4922** (`ownerSpectateWash`): changes asked at 1b116403, two small ones. Compare only the change.
- PRs 4746 and 4752 wait for 4892, and issue 4743 waits for 4926.
- Issue 4835 closes once the first live push that waits by itself has worked.
- Off in live and suspects for the phone crash (issue 4598): `clawParts`, `stashBack` and `clawNails`. `soundTidy` waits until someone has listened on dev.
- The large text loop fix (PR 4668, issue 4659) can only be proven in live's error read.
- Only a real device or account can show these: how late Roblox reports a new group member's join (4516) and the join freeze on a slow phone (4518).

## Conditions set that a later PR must meet
- **Cat Pass season 2** (PR 4926) is on live by Jan 3, 7 PM ET, and live is never taken back to a build from before it: an older server clears a season 2 save.
- **buildInstant** (PR 4784) stays off in live until issues 4735 and 4736 are live or in the same push: live would still sell the Second Builder pass and Finish now, which then do nothing.
- **homeGone** goes on in live one full day after `leaveWhere`: from 2026-12-29 04:06 UTC.
- **questTen** (issue 4758) goes on in live only when no server from before its build still runs.
- **Live is open again** (Derek, 2026-12-25; `CLAUDE.md` rule 17): checked work goes live with no ask, never with a restart.
- **The lighting lines (PR 4565)** have no switch: before they go to live, the spa and the street are looked at in the real Roblox player on dev next to live 121, day and night.
- **passPitch** (PR 4674) goes on in live only once its 10 pictures are uploaded and their ids are on main, and while Winter Bells runs only with a note near the cards that its prizes must be claimed by Jan 3.
- **crateGoalGone** (PR 4631) needs a live build that holds it; `goals_v2` stops as `goals_v3` starts.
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
