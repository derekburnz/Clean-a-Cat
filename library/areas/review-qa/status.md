# Review-QA status (2026-12-29 03:35 UTC, December 28, 10:35 PM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- **Live is version 127 on df91417d**, no restart. It holds every merge up to PR 5083. PRs 5084 (health report) and 5086 (a window that resized itself in a loop) came after it; 5086 goes with version 128, whose full check runs on ac64f01d.
- No pull request is open in the four repos.
- Merged, with a look or a read still owed by its own thread:
  - 5076 (issue 4673): the text size changed with a window open, on a real client on dev.
  - 5086 (issue 5085): the error read on live after version 128.
  - 5081 (issues 5075 and 5079): the times of the full checks since it merged.
  - 4970 and 5083 (issue 4861), and Hire Jo's pass mark (issue 4723).
- Issue 4835 stays open until a live push that waits by itself has gone all the way. Version 127's stopped safely and was published by hand.
- Issue 4769 (Cat Pass season 2) holds its own list of checks; the next is right after Jan 6, 7 PM ET.

## Conditions set that a later PR must meet
- **Off in live until their look in Studio passes:** `introWait`, `boxSure` and `boxGuideFind`.
- **Off in live for other reasons:** `clawParts`, `stashBack` and `clawNails` (suspects of the old phone crash, issue 4598), and `soundTidy` until someone has listened on dev.
- **firstSure** no longer waits for older servers to empty: it may go on in live (line in `docs/growth/go-live/firstSure.md`).
- **Cat Pass season 2:** live is never taken back to a build from before version 126: an older server clears a season 2 save.
- **Live is open** (Derek, 2026-12-25; `CLAUDE.md` rule 17): checked work goes live with no ask, never with a restart, and never waits for older servers to empty (Derek, 2026-12-28).
- **leaveKeep** and **saveSlow** are both on in live. Never turn off `saveSlow` alone: a join could then wait for a last save with no end (review of PR 4469).
- **Pairs:** `indexNoEvent` and `bellsGone` need `cosmeticCrates`, and `ownerSpectateWash` needs `ownerSpectateDirt`. All are on in live; turned off, they go together.
- **Coins for Robux:** 2x and 3x Coins are multipliers, not coin sales, and the Market stall leans on that. A pull request that adds a product selling coins must check the stall and the bells to coins rate again.
- **eventGachaRobux** stays on the dev hold until Review-QA has passed its PolicyService gate and Derek has said yes.
- **Feedback reader (PR 2067):** player notes print in Actions only while the repo is private (`SHOW_NOTES`). Keep it that way; a filtered note can still hold a username.
- **Swing pieces (PR 2079):** the rest pivot is read once. If the server ever moves a Swing piece while the game runs, it must be read again.

## Waits on Derek
- Nothing from Review-QA.

## Next steps
1. List the open pull requests in all four repos and review the oldest first.
2. After each merge: main's check, the dev publish and any new switch. A job that failed on a download error (HTTP 503) only needs its failed job run again.
