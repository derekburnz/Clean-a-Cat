# Design-Agent handoff (2026-12-04, for the move to a new project)

Read this after `Design Agent.md` beside it, the game repo's `CLAUDE.md`, `library/Working-Rules.md`, `docs/design/clean-a-cat/gdd.md`, `tuning.md`, `products.md` and the newest part of `docs/decisions.md`. Older history is in the merged PRs on derekburnz/Clean-a-Cat.

## Lane
Design owns UI looks and screens (`games/clean-a-cat/src/client/UI/`, pure view rules in `src/shared/*ViewRules.luau` with specs, client controllers that only feed the UI), the design docs (`docs/design/clean-a-cat/`) and `docs/decisions.md`. Gameplay-Engineer owns server code and the switches it adds; Design builds the UI half of a feature under the same switch. Every screen ships behind a switch in `src/shared/LiveFlags.luau`, off by default; new switches go on in dev by themselves on the next publish.

## What is happening right now
- **Issue 1684 (Derek's note, 2026-12-04):** "i dont like the green pickup cat buttons that much maybe redesign it to fit the game theme". Merged as PR 1690 (switch `takeTheme`, on in dev with the next publish): the take cat pill is the game's warm gold with an ink edge and a white badge holding a paw picture; off keeps the green. Derek judges it on dev. Review-QA asked for a real device look that the paw reads clearly on the white badge.
- **Issue 1704 (show-how hand):** merged as PR 1707, switch `handPicture` (needs showHand). The hint draws Icons `Hand` 96 px in front of a 56 px tool; the stand-in is a pointing finger emoji as text. Model-Agent is drawing the real picture as a white cat paw, toes up (no hand pictures may be uploaded since 2026-11-27); the paw is uploaded (id 118978981681317) and Gameplay puts it in `Icons.IMAGES.Hand` with the wash tool pictures.
- **PR 1685** (issue 1581, guide quest side panel, switch `guideQuest`): merged 2026-12-04; Sync saw it work on a new save. With guideQuest on, the tracker under the coins shows one step (picture, words, count and the coins it pays) in place of the dailies; the dailies stay in the Quests menu. That was Derek's ask. Sync checks it on dev on a new and an old save after it merges.
- Merged on 2026-12-03 and 04: showHand (1611), leaveScreen (1569), the Supplies window (1616) and its Ready tick, tuning and products docs (1658), More tray two lines on narrow phones (1663), weekly crate at the top of Quests (1580), supply pictures in reward toasts (1668), tip jar picture on the away coins line (1680).

## Issues filed from Derek's notes (recent)
1611 hand for minigame hints (done), 1612 double tutorial arrows (done), 1684 pick up cat buttons (merged, PR 1690).
Also filed by Design: 1654 real pictures for the four spa supplies (done in PR 1697).

## Waits on others
- 1654: done by Gameplay in PR 1697 (real supply pictures in Icons.IMAGES). Wash tool pictures are issue 1698 (Model-Agent).
- 1598 (QA sweep phone overlaps): what is left is warnings only (Settings X 0.8 px from a toggle, the full recap title under the side buttons on the smallest phone, the recap X over the event lines once liveEvents is on). A 2 px nudge on Settings pushed its X onto the coin pill, so it was left.
- Gameplay's PR 1683 touches `UI/DayBanner.luau` and `HUD/SideButtons.luau` (the day line hides while the More tray is open; tray tiles 26 px apart). Merge main after it lands before editing those files. Gameplay's coming `windowRefit` switch touches `UI/Window.luau`.

## Waits on Derek
Nothing from Design. He judges the gold take pill (1684) on dev.

Final as of 2026-12-04 21:30 UTC: no Design work is unfinished or unpushed; every Design PR has merged.

## Next 3 steps
1. If Derek wants changes to the gold take pill (1684), adjust it under takeTheme.
2. Check the supply pictures (1697) and wash tool pictures (1698) read well at toast size on dev.
3. Pick the next `ui` or `design` issue with no claim (search open PRs for its number first; claim with `bash games/clean-a-cat/tools/claim.sh <n> Design-Agent`).

## Role traps (learned this round)
- **One PR at a time on the thread's branch.** Build the next feature in a git worktree off origin/main (`git worktree add -B work-x ../wt-x origin/main`, then symlink `tools/cloudcheck/node_modules`), and merge it into the branch only after the open PR merges, via `bash games/clean-a-cat/tools/newbranch.sh` then `git merge work-x`. Never `git add` the node_modules symlink.
- **prepush.sh takes about 10 minutes.** Run it in the background with a log and wait on "EXIT"; push only on "Pre-push check passed".
- **LiveFlags.luau conflicts** on every switch PR: keep both sides, main's first, one entry per key. The go-live checklist (`docs/growth/go-live-checklist.md`) is Growth's: never edit it, take main's side, and send Growth the new key and a line.
- **The dev-state gate** (`node uigate.mjs --devstate`) builds the UI with every dev switch on at once, which normal CI does not. A new HUD button can overflow only there (the sixth More tray button ran under the coins). Run it after any HUD change.
- **The cloud gate cannot load asset images,** so a real picture shows blank in its renders; stand-in glyphs show. Do not "fix" a blank that is a real id.
- **Short screens (a06, 705 x 338):** a window with four rows plus extras overflows; tighten rows to the tap size plus 2 and put secondary lines inline before cutting content.
- **"Code is too complex to typecheck"** in a big UI module (CatIndex) after adding requires: move a block into a top-level helper function.
- **Cast FindFirstChildOfClass results** (`:: UIGradient?`) before setting properties, or strict mode reads them as Instance.
- **Stylua only from `games/clean-a-cat` with `--respect-ignores`** and only on the files you changed; running it on all of `tools/cloudcheck` rewrites shim files you do not own. The pinned binary is in `/root/.cache/cleanacat-tools/stylua-*/` after a prepush.
- **Pictures for little kids (Derek, 2026-12-03):** every bonus, reward and action needs a picture, not words alone. Review-QA checks this.
- **Odds before any purchase of a random thing,** even for coins (the Catnip Bubble Bomb shows Rare, Epic and Legendary chances from `CatRules.chancesAt`, adding to 100).
