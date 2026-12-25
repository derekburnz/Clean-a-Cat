# Review-QA status (2026-12-25 00:45 UTC, 7:45 PM ET on 2026-12-24)

The lasting thread keeps only this file current, overwritten each time, never a diary. A fresh thread reads it after `CONTEXT.md` and picks up from it. Git history keeps older states.

## In flight
- Nothing waits for review. No pull request is open in the game repo, `Cat-Cafe`, `Roblox-Asset-Library` or `gemini-connector`.
- Main is 4452a70e (PR 4344). Its push check is green and dev is published on it. The first publish run failed on a GitHub download error (HTTP 503 while installing Rokit) and passed on a re-run.
- Live is version 118 on 90546232, whose full check is green (run 51670200254). The only changes on main since then are ad pictures, their art scripts and documents, so dev and live run the same game code.
- Only issue 4338 (ad tests) is open. Its pull requests 4341 and 4344 have merged; the upload and the start of the ads are Derek's.

## Conditions set that a later PR must meet
- **Live freeze:** no live push and no live switch change until Derek's new word (`CLAUDE.md` rule 17). A pull request that needs one waits on dev.
- **firstSure** stays off in live until no live server runs a build from before PR 4253.
- **Coins for Robux:** the Market stall's rules hold because no coins are sold for Robux (2x and 3x Coins are multipliers). `coinOffer`, on the dev hold list, would change that: check the stall and the bells to coins rate again before it goes on.
- **eventGachaRobux** stays on the dev hold until Review-QA has passed its PolicyService gate and Derek has said yes.
- **Feedback reader (PR 2067):** player notes print in Actions only while the repo is private (`SHOW_NOTES`). Keep it that way; a filtered note can still hold a username.
- **Swing pieces (PR 2079):** the rest pivot is read once. If the server ever moves a Swing piece while the game runs, it must be read again.

Met and dropped on 2026-12-25: `christmasEvent` and `townRing` are off the dev hold list, and `ChristmasRules.buffs` has its caller in `PetService`.

## Waits on Derek
- Nothing from Review-QA.

## Next steps
1. List the open pull requests in all four repos and review the oldest first.
2. After each merge: main's check, the dev publish and any new switch. A publish that failed on a download error only needs its failed job run again.
