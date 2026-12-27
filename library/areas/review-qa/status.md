# Review-QA status (2026-12-27 22:30 UTC, 5:30 PM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- **Live is version 124 on f9578ae8** since 2026-12-26, 8:18 AM ET, no restart. Dev is on 71788d98, main's tip. Issue 4662 holds the steps of the next live push.
- **The full check is red on main's tip** (issue 4718): the next live push waits for its fix, so its pull request is reviewed before all others.
- On in dev and not in live: `clawParts`, `stashBack` and `clawNails` (off in both) are suspects for the phone crash (issue 4598); `firstSure` waits on its condition below and `soundTidy` until someone has listened on dev; `hireSpot` and `textFloorTrue` need the next push; `tripTeach` was turned off in live on 2026-12-27 until issue 4719's fix is there.
- Being built, each with its own pull request to come: issues 4718, 4719 (`tripTeach`), 4721 (expedition wins on rejoin), 4722 (main quests pay at once), 4723 (early funnel drop-offs).
- Looks still owed on dev or live: `firstTakeBig` with a fresh save, `trueBrown`, `questQuiet`, `headRuler`, `passPitch`, `shopRoomy`, `offerBeside`, `hireSpot`, `textFloorTrue`.
- The large text loop fix (PR 4668, issue 4659) can only be proven in live's error read.
- Only a real device or account can show these: how late Roblox reports a new group member's join (4516) and the join freeze on a slow phone (4518).
- The street held 7,904 parts of its budget of 8,000 on 2026-12-25.

## Conditions set that a later PR must meet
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
