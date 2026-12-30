# Review-QA status (2026-12-30 17:10 UTC, December 30, 12:10 PM ET)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- **Tonight's live update** (issue 5345, 7 PM ET) is cut at 3:30 PM ET. Passed with auto-merge on: 5370, 5373, 5374. A follow-up for issue 5362 (white tip arrow, dryer in the dry step) is on its way.
- Merged on December 30, each with a look on dev owed by its own thread before its switch goes on in live: `calmTips` (5361), `decorRarity` (5350), `crateNoBuy` (5359), `questRoom` (5365), `passNoWear` (5366), `shampooGift` (5367), `recapDaily` (5371), and with their merges `starterTitle` (5373) and `fuseCalm` (5370).
- Merged with no switch of their own, so they reach players with the push and are looked at after it: 5348, 5349, 5357, 5358, 5368, and the missing white boxes of 5370.
- `dryPatches` and `washThorough` are off in live for their yellow dot. They go back on only with `calmTips` or after it.
- What else each older pull request still owes stands in its own verdict, under "Still owed after the merge".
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
