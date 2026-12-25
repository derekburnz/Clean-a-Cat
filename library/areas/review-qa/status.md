# Review-QA status (2026-12-25 05:55 UTC, 12:55 AM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- Derek's night call (2026-12-24, 9:57 PM ET): cloud checks in waves until the morning of 2026-12-25. Threads fix what they find, on dev only, and their pull requests come here.
- PR 4419 (four menu switches) is sent back at 1cb59f3d: `UI/TextRoom.luau` takes its own `TextSize` write for the window's, because Roblox keeps that number in 32 bits, and shrinks words again and again. The fix and a gate check for it are in the review comment. Look only at what changed since.
- PR 4415 (closed spa) and 4420 (a page) have passed and merge by themselves.
- Next to come: the controller fixes, issues 4416, 4417, 4418, 4421 and 4422.
- Merged tonight after review, all on dev: 4347 to 4414. Phones there hold 24,624 parts they do not draw, down from 52,569 (`docs/playtests/speed-budget.md`).
- Live is version 118 on 90546232 and lacks all of it. In live, never turn `goalTouch` off while `questTapClaim` is on: Main Quests could not be claimed on touch. Dev has the fix (PR 4402).

## Conditions set that a later PR must meet
- **Live freeze:** no live push and no live switch change until Derek's new word (`CLAUDE.md` rule 17). A pull request that needs one waits on dev.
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
