# Review-QA status (2026-12-25 23:45 UTC, 6:45 PM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- **Live is version 122 on 738d088a1** since 5:25 PM ET, no restart; its switches are on since 5:36 PM ET. The live push thread watches it.
- **The second live update (issue 4662)** was held back: the full check of 76d31b2a (run 51855830795) went red in dev's switch state. Three faults are fixed on the live push thread's branch `claude/project-thread-wa08rx` (issue 4673), whose pull request comes here. The fourth is `ShopTrueTag` at `ipadminidev` (issue 4677): an empty band under the Shop's list on an iPad mini, only after a scene that opened the Shop with other cards. It gets an allow line and does not hold the update.
- PR 4666 (`offerBeside`, `boostPriceBelow`) is passed at 6f98977a; its thread merges main in once more, and no new review is needed for that alone.
- Off in live until their Studio checks pass: `mainQuestPays`, `arrowGate`, `washNear`, `clawParts`. Off for good: `clawNails`, `rareShout`.
- `boxPoint` and `onboardingV4` stay on in live. Off there on purpose: `firstClaimArrow`, `stashMore`, `stashBack` and `soundTidy` until someone has looked or listened on dev, `joinBreath` and `firstSure` (below).
- Looks still owed on dev: `firstTakeBig` with a fresh save, `trueBrown`, `questQuiet`, `headRuler`, `passPitch`, `shopRoomy`, and `offerBeside` once merged.
- The large text loop fix (PR 4668, issue 4659) can only be proven in live's error read after the next push.
- gemini-connector PR 4 has CHANGES NEEDED at ed0a02af; that repo has no CI, and its own thread merges it.
- Only a real device or account can show these: how late Roblox reports a new group member's join (4516) and the join freeze on a slow phone (4518).
- Dev is version 1244 (be63aa98): 0 boot errors, 2 warnings, street placed, 1,306 of 1,334 switches on. The street holds 7,904 parts of its budget of 8,000.

## Conditions set that a later PR must meet
- **Live is open again** (Derek, 2026-12-25; `CLAUDE.md` rule 17): checked work goes live with no ask, never with a restart.
- **joinBreath** goes on in live only together with **readyFirst** (issue 4535).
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
