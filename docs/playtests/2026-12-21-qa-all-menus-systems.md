# QA of all menus and systems after the 2026-12-21 bug hunt (issue 3830)

Cloud-only pass on 2026-12-21, after today's bug hunt PRs merged. Range: everything after e6fcb188 (PR 3717) up to 2b1c9589 (PR 3824), about 50 pull requests, then the tablet crawl and the Largest text gate on 1c525b3e (with PR 3826, Spa decor tab). Method: project memory pages ui-qa-pass and deep-qa-pass. Logs and crawl maps: shared folder `work/3830-qa-all-menus/`.

## Result
Clean enough for the live push once the full check on the newest main is green. Four problems found: three gate faults and one real bug (bells "+N" chip over the coin pill on a TV), all fixed in PR 3843 (merged). One small Largest text bug filed as issue 3852. No navigation, server, save or model problems.

## Checks run
| Check | Result |
|---|---|
| Quick set (`prepush.sh`) on main | pass, 4,107 tests, ring check 31 stations |
| Full set on GitHub, `check.yml` on 2b1c9589 (run 50853877060) | red at four dev-state sizes and the console job cancelled at 35 min; fixed in PR 3843, below |
| Switch sweep: 73 new switch files | each off by default (`default = "off"`), each has its `docs/growth/go-live/<key>.md` and a reader in `src`; none held in dev |
| Models: 203 changed FBX and Rojo models (`pr_qa.sh` over the range) | `pr_qa: PASS`; 190 pass, the rest KNOWN (same loose counts as main before) |
| Code read: changed server services | no findings, notes below |
| Navigation crawler at 667 x 375, 705 x 338, 844 x 390, 1133 x 744 | clean: every HUD button opens its window, every window has an X, compared with the 2026-12-14 map |
| UI gate, consoledev (1920 x 1080, TV, dev state, local) | bells chip over the coin pill (fixed in PR 3843); rest same as the CI dev-state sizes |
| UI gate, comfortlargedev (844 x 390, Largest text, dev state, local) | one finding: issue 3852; the 9 findings of round 10 (issue 3623) are gone |

## Fixed in PR 3843
- Gate: FirstLoudGoal and GoalCardFillCount measured the drawn fill width. barRound (PR 3795) draws a fill from the round end's circle, so a quarter-full goal bar draws 44% wide on a 4:1 bar. The scenes now check the share that was set. No game change.
- Gate: Quests scenes with two or three dailies (QuestsContrast, QuestsContrast2, CrateTopQuestsTabs) and the Free cat card (GiftVerifyOwned, a 57 px gap on a 56 px floor) tripped the blank band check; allow lines, same reason as the existing questTight line.
- CI: the console machine was cancelled at its 35 minute limit twice today, which blocks a live publish. It now has 50 minutes like the two-size machines.
- Game (bellBeside): on a TV the bells "+N" chip sat 83 px right of its spot, over the coin pill. The HUD Root has 96 px side padding on a TV and the chip's position started inside it. The padding now comes off first.

## Filed
- 3852 (ui): at Largest text the Snow Globe shard shop's "Buy?" confirm spills out of its tile. Passing the tile width as room drops the word on normal phones too (the width rule reads "Buy?" wider than it draws), so it needs a measured room.

## Code read notes
- resetAnyone: with the switch on every player sees Reset save; the server checks `ResetRules.may` on each request, rate limited 0.2 a second, Robux buys kept (`ResetRules.keep`). Fine.
- globeGift: the welcome roll is marked in a top-level save field (`bellsGlobeGift`) that an old server keeps; given once.
- goalGiftOpen: the goal's gift pays through `TownGiftService.openFor` only when townGifts is on, and the goal is marked found before it pays, so it cannot pay twice.
- rollAnywhere: the Snow Globe, shard shop and Snow Crate buys work away from the booth; bells, event, arguments and rate limits still checked.
- adventToday: the server's door check uses the Eastern day when on.
- No new remotes and no change to `Remotes.luau` in the range.

## Not covered
- The Studio iPhone 14 size (749 x 388) was not run this round; phonedev and a06dev bracket it.
- Studio and device checks on the PC (Sync-Agent) were not part of this pass.

## Traps for the next round
- Today's dev-state console run took about 55 minutes locally on 4 cores; Largest text about 50.
- The crawler logs `UI.open: no window Invite` for the top bar's invite icon: the crawl runs no controllers, so nothing registers its tap. Not a game fault.
- `pr_qa.sh` copied to /tmp loses its `HERE` path; set `HERE` to the repo's tools folder in the copy.
