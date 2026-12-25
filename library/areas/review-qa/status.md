# Review-QA status (2026-12-25 10:10 UTC, 5:10 AM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- Derek's night call (2026-12-24, 9:57 PM ET): cloud checks in waves until the morning of 2026-12-25. Threads fix what they find, on dev only, and their pull requests come here.
- Nothing waits for a review but what comes in next. PR 4470 (the play check, tests only) has passed and merges by itself.
- Merged tonight after review, all on dev (version 1220, no server errors): 4347 to 4469, the save fixes for when Roblox is slow or down (4469) last. Phones there hold 24,624 parts they do not draw, down from 52,569 (`docs/playtests/speed-budget.md`).
- Newest full check that passed: a2d6c227 (4458 is its last merge). The one before failed on `PetsSlotsFillNone` alone, fixed by PR 4449.
- Learned from 4419: Roblox keeps `TextSize` in 32 bits, so code that compares a size it wrote with the one it reads back needs a little slack (0.001). The UI gate rounds it the same way since then.
- Live is version 118 on 90546232 and lacks all of it. In live, never turn `goalTouch` off while `questTapClaim` is on: Main Quests could not be claimed on touch. Dev has the fix (PR 4402).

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
