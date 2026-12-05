# Gameplay-Engineer handoff

Written 2026-12-04, final for the project move at 22:25 UTC, for a new session that starts with no memory. Read `Gameplay Engineer.md` beside this file first (role, rules, traps), then this page (what is in flight today). Times are UTC. No secrets, thread ids or player names are in here, and none may be added: the repos are public.

## 1. What I am doing right now

Derek's top priority (2026-12-03) is the customer rework, issue 1579, which this thread leads with Motion-FX and Model-Agent. His rule for it: earlier fixes were only tested in code and did not hold up, so judge every result in the published dev game, not in code or Studio alone. Priority 2 is cats bugging out on the counter, issue 1595 (Motion-FX's claim).

Today's work was fixing what Sync-Agent's Studio runs on dev found.

**Final state (22:25 UTC).** Derek asked both threads to finish so he can delete them. Nothing is running and no pull request of mine is open. Dev is current: place version 607, commit 60d701e, published by hand (run 47436178644, upload confirmed in the log), and the dev store has no unset switch.
- PR 1713 (day line below the wash step line, tray captions apart) merged at 21:31, on dev since 21:39 (version 606).
- PR 1730 (the four wash tool pictures and the paw hand, queue item 7, closes issue 1698) merged at 22:13, on dev since 22:15 (version 607). Not yet looked at in the dev game: that each of the five pictures loads (rule 18). All were "moderation: Reviewing" at upload.
- Not opened, saved as patches: queue items 8 to 10 (`tip-line-fixes/`, `switch-notes/`, `board-fade-follow-up/`). The tip line fixes had passed half of `prepush.sh` on main 60d701e when I stopped.

**Wind-down state (21:35 UTC, for the project move).** Nothing is running: the queue runner and the publish waiter were stopped, and no new pull request or issue was started after the wind-down note. One pull request of mine is open (1713, below). Four more are built, checked and saved as patches, not opened (queue items 7 to 10 below). The new project's Gameplay thread picks up from "Next 3 steps".

### Open pull request
- PR 1713 (part of issue 1598, no switch): the day event's line steps aside for the wash step line, and the More tray's tiles stand apart for their captions. Open since 21:11, passed Review-QA, auto-merge is armed, so it merges by itself when its check goes green (the check was still waiting in GitHub's queue at 21:35). It needs no more work. If its check goes red, fix it or leave it open; do not reset the branch while it is open. After it merges, confirm the dev publish really uploaded it (section 4), then send Sync-Agent the check: during a wash at desktop size the day pill sits below the wash step line, and in the More tray on a phone no two captions touch.
- PR 1711 (closes issue 1687): `boardFade`. Merged at 20:56 and on dev since 21:21 (publish run 47427606084, commit 6a42324, place version 605; the switch went on in both stores). Sync-Agent passed all five steps on a new save in a local build of 6a42324 at phone size (note on issue 1687).
- PR 1708 (part of issue 1604): `checkinTap`. Merged at 20:28 and on dev since 20:35 (publish run 47419815355, commit 95ed45d, place version 602; the switch went on in both stores). Sync-Agent has the check and has not answered yet: the Check in card never opens by itself, its side button shows a red "!" when a day is waiting, and a tap opens it.
- PR 1701 (the stronger scrub fade under `scrubWear`) merged at 19:51 and is on dev since 19:53 (publish run 47412769405, commit e47bbf5, place version 599). Sync-Agent's check passed: 0.43 see-through and 0.92 size after one slide, a pop at 2.4 studs, nothing sinks into the fur. The brush bar reading 13% after a held press ran on is one real brush stroke and stays as built (answered on issue 1691).
- PR 1697 (the four spa supply pictures) merged at 19:16 and is on dev since 19:35 (publish run 47409622275, commit cbd4d45, place version 595). Sync-Agent saw all four load in the Supplies window and the toast (rule 18 done for dev).
- PR 1696 (`scrubWear`, `turnWait`) merged at 18:40 and is on dev since 18:41 (publish run 47400203335, commit 448b0bc, place version 592). Sync-Agent's check: the cat stays on a lift (pass); the fade works but is too faint on dark fur (0.18 after one short slide). The stronger fade is built and queued (below). The rest of that check was my test plan being wrong, answered on issue 1691: a patch takes 2 studs of sponge (`washPace`), and the cat turning during a held press is `mudTurnNow` (issue 1265, Derek's ask). Still to confirm with Sync: the brush bar read 13% after a held press ran on through the shake; that should be one real brush stroke of 8, and must read 0% when the pointer is kept still through the shake.
- PR 1692 (`windowRefit`) merged at 18:00.
- PR 1686 (the scrub entry step and the Studio readout) is on dev since 17:24. Sync-Agent's check: the press beside the cat is taken and rubs (pass), but two slides showed nothing and the third cleared three patches at once, and the cat turned away on each lift. That is issue 1691, built and queued (below).
- PR 1683 (the day line and the More tray) is on dev since 17:04 and passed Sync-Agent's recheck, except that no day event was running.

### Built and waiting for their turn (one pull request at a time on a thread branch)
Items 8 to 10 are not opened. Each is saved as patch files in `wip-2026-12-04/`, with its pull request text in `pr-body.md`. Apply with `git am` on a branch from the newest main, run `prepush.sh`, then open the pull request. If a pull request with the same title is already open or merged, that patch is done and can be deleted. Open them in this order:

1. `window-refit/` merged as PR 1692. After its publish, ask Sync-Agent for the Studio device-emulator check: open a window, change the device size, the window should be centred and on screen. Review-QA's note: after a phone turns, the window keeps the width and short-screen shift it chose for the old screen; if the bottom is cut off, re-run that window's own fit on resize.
2. `scrub-wear-1691/` merged as PR 1696.
3. `supply-pictures-1654/` merged as PR 1697. The four spa supply pictures were uploaded under the group on 2026-12-04 (upload run 47395263966) and their ids go into `Icons.IMAGES`. After it publishes, check on dev that each picture loads (rule 18) and tell Design-Agent.
3b. `scrub-wear-look/` merged as PR 1701. The first touch of the sponge takes a patch to 0.3 see-through, it fades on to 0.8 and shrinks to 0.7 of its size, so one pass shows on dark fur. Next after the supply pictures. After it publishes, ask Sync-Agent to recheck the fade and to look for the show-how hand beside the sponge tile.
4. `checkin-tap-1604/` merged as PR 1708. New switch `checkinTap`: the Check in card never opens by itself; the red "!" on its button says a day is waiting and a tap opens it. Design-Agent's call, 2026-12-04: "no menu opens by itself is the rule".
5. `board-fade-1687/` merged as PR 1711. New switch `boardFade`: the Tools board or builder board turns see-through when it stands between the camera and the player, so a new player at the door can see the door cat.
6. `day-pill-over-wash-steps/` is open as PR 1713 (part of issue 1598, two commits). The day event's line also steps aside for the wash step line, which the Bow Day pill covered at desktop size during every wash. And the More tray's tiles stand far enough apart for their captions, measured: "Settings" and "Supplies" were 4 px apart on a phone. No new switch. New gate scene `HudWashDay`.
7. `tool-pictures-1698/` merged as PR 1730 (three commits). `Sponge`, `Brush`, `Smell` and `Claws` in `Icons.IMAGES`, uploaded under the group in runs 47410238186 and 47418513706 (ids on the issue). Also `Hand`, the paw pointing up for Design-Agent's `handPicture` hint (issue 1704, upload run 47425770134, id on that issue). Review-QA and Design-Agent know it is coming. After it publishes, ask Sync-Agent to see each picture load in the dev game (rule 18).
8. **`tip-line-fixes/`** (closes issues 1703 and 1705, part of 1598; three commits, one pull request because they are small fixes to the tutorial's tip line, each with its own switch). `toastUnderTip`: a notice drops below the tip line instead of sitting under it. `pickTipClear`: "Pick him up" leaves the tip line when the opening scene ends another way (the kitten goes to the tub by himself two minutes after the box opens). `tipTray`: the tip pill hides while the More tray is open, so it no longer covers Pets, Index and Settings. Growth already has the first two keys; send `tipTray` when it opens. The older folders `toast-under-tip-1703/`, `pick-tip-clear-1705/` and `tip-tray-1598/` hold the same three commits one by one and can be deleted once this merges.
9. **`switch-notes/`** (no issue; Review-QA's nit on PR 1696). Words only: the `scrubWear` and `turnWait` lines in `LiveFlags.luau` get "client only; off by default", and `openingReplay` gets a line with its reason in `tools/opencloud/dev-switch-hold.txt` so the UI gate's dev state matches dev.
10. **`board-fade-follow-up/`** (follow-up to issue 1687, no new switch, rides on `boardFade`). A faded board's root carries the `BoardFaded` attribute and `BuildBoardController` keeps its "come back" line off for that long (Sync-Agent's note on 1687); parts and titles added under a board later join the fade (Review-QA's nit on PR 1711).

When each opens: message Review-QA with what changed, and send Growth every new switch key with its one line for the go-live checklist (`windowRefit`, `scrubWear`, `turnWait`, `checkinTap`, `boardFade`). After each publishes, send Sync-Agent its check from the pull request's test plan.

`scrub-entry-and-readout/` merged as PR 1686 and can be deleted.

### My claims, by issue number
| Issue | What | My part | State |
|---|---|---|---|
| 1579 | Customers rebuilt so they stay in one piece | Lead; server and client wiring | On dev. Sync's Studio run passed. Still missing: FigureWatch totals from the published dev game (see section 2). |
| 1604 | First minute: Starter Pack ad over step 1, cards opening by themselves | All | Points 2 to 4 on dev (`calmStart`, PR 1676). Passed on a new save in a local build (Sync, 16:55). The same look in the published dev game is left. |
| 1583 | Pointer on the first meeting of every step | The save's memory of met steps | On dev (`firstPointer`). Door and tub passed on a new save in a local build. The tip jar pointer needs the published dev game: the jar fills only from time away, so hire Jo, leave for a few minutes, join again. |
| 1581 | Guide quest | The chain in the save, the counting, the skip for old saves | Merged (PR 1678, `guideQuest` on in dev) and passed on a new save in a local build. Design-Agent's side panel is PR 1685. |
| 1691 | Scrub: a patch shows nothing until it pops, and the cat turns away from mud being rubbed | All | On dev (PR 1696). The stronger fade (`scrub-wear-look/`) is waiting for its turn as a pull request. |
| 1687 | At the door the camera sits behind the Tools board | All | On dev (PR 1711, `boardFade`), passed by Sync-Agent. A small follow-up is queued. |
| 1703 | A notice sits under the tutorial tip line | All | Built behind `toastUnderTip`, waiting for its turn as a pull request. |
| 1705 | "Pick him up" stays on the tip line after the kitten goes to the tub by himself | All | Built behind `pickTipClear`, waiting for its turn as a pull request. |
| 1605 | Wash view | The grey wall panel (the Tools board's back) | On dev. Not yet seen on dev: the bow on a cat with a head piece, the fourth tub's wall. |

Not mine: 1595 and 1322 (Motion-FX), 1490 (Model), 1448 (Design and Growth), 1437 (held by Sync-Agent; I released it 2026-12-03). Issue 1598 (phone overlaps) has no claim; PR 1683 covers one part of it.

### Merged today and on dev
PR 1676 `calmStart` (on in dev 07:50), PR 1678 `guideQuest` (08:11), PR 1681 `crateRowFit` and the UI gate's true font widths (08:46, closed issue 1599).

### Not yet verified in the dev game
The More tray fix; the scrub entry step; `windowRefit`; the day pill during a wash; `boardFade`; the tip jar pointer; the bow on a head-piece cat; the fourth tub's wall; helpers' level 4 top; FigureWatch totals. `calmStart`, `firstPointer` (door and tub), `introFollow` and `guideQuest` passed on a new save in a local Rojo build of the same code, which is not the published dev game.

### Known and not done
- Review-QA's nit on PR 1711 and Sync-Agent's "come back" line note are built as `board-fade-follow-up/` (queue item 10).
- Review-QA's nit on PR 1696: the `scrubWear` and `turnWait` lines in `LiveFlags.luau` leave off "client only; off by default". Built as `switch-notes/` (queue item 10).
- Sync-Agent could not check the tray against a live day event: none was running and there is no Studio hook to start one.

## 2. What waits on Derek
1. **A few minutes in the published dev game standing near a spa door while customers come and go.** That fills the FigureWatch totals, which are the only evidence about customers from the real game rather than Studio. Asked 2026-12-04 08:47. Afterwards run the `watch` workflow (input `days`) and read the totals on issue 1579.
2. **His go-ahead, in his own words, for anything on live:** a live publish, a live switch, a live restart. Nothing of mine is waiting to go live today; the go-live list is Growth-Agent's `docs/growth/go-live-checklist.md`.
3. **Told, not asked: the opening replay is off in the dev game since 2026-12-04 19:50.** The test switch `openingReplay` was on in the dev store and the Studio store. For the group's owner in the published dev game, and for everyone in Studio, it sets Suds back to none on every join and runs the opening again on top of the save's open spa, a state no real player has (tips over menus; Sync-Agent saw a wash start by itself and the blur stay on). I turned it off in the dev store only (flags run 47411940165) on the standing rule to go with recommendations and not wait; the coordinator passed it to Derek. The Studio store keeps it on for Sync-Agent's opening tests. Derek sees the opening again with Settings, Reset my game (`resetSave` is on in dev), or says "turn the opening replay back on in dev" (workflow `flags`, target dev, action set, key `openingReplay`, value true). The line for `openingReplay` in `tools/opencloud/dev-switch-hold.txt` is built as `switch-notes/` (queue item 9), not yet opened.
4. Nothing else. His standing words cover the rest: go with recommendations, finish issues and PRs and post them to dev, reviewed PRs merge to dev without asking.

## 3. Next 3 steps
1. Start the branch from the newest main (`bash games/clean-a-cat/tools/newbranch.sh`), then ask Sync-Agent (or look yourself in the published dev game) that the sponge, brush, Bubble Bath, Pawdicure and paw hand pictures load, and that the day pill sits below the wash step line during a wash.
2. Open queue items 8 to 10 from section 1, one pull request at a time: `tip-line-fixes/` first, then `board-fade-follow-up/` and `switch-notes/` in either order. For each: `git am` the patches on the branch from the newest main, run `prepush.sh`, push, open the pull request with the text in `pr-body.md` (add the two attribution lines the new project gives you at the top), message Review-QA, send Growth the new key (`tipTray`; Growth already has `toastUnderTip` and `pickTipClear`), and after the publish send Sync-Agent the check from the test plan. All three passed strict types, their tests and their gate scenes here. Review-QA's handoff lists them too.
3. Read FigureWatch with the `watch` workflow once someone has stood at a spa door on dev, post the totals on 1579 and decide with Motion-FX and Model-Agent whether the customer rework is done. Also pass Sync's note to Motion-FX for 1595: one counter cat jumped 2.31 studs once as a customer arrived, which looks like a spawn snap.

## 4. Traps for this role today
These add to section 5 of `Gameplay Engineer.md`.

**Switches**
- A new switch turns itself on in dev when the pull request's publish lands (since PR 1458). Do not run `flags.yml` to turn a new switch on. Read the publish run's last job, "Turn new switches on in dev", for "Turned on" or "No new".
- The same job also turns the switch on in the Studio store (`CleanACat_Flags_dev`). Studio playtests read that store, not dev's (`CleanACat_Flags`). Compare the two before trusting a Studio result.
- A switch that must stay off on dev gets a line in `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt` in the same pull request.
- All A/B and split switches stay off (Derek, 2026-12-02). Never name a switch `split<Name>` or turn a split on without his word.
- Growth-Agent owns the go-live checklist. Send Growth each new switch key and its one line; do not edit the checklist.

**Publish**
- Merges to main publish to dev by themselves. A green publish run can be a skipped one: only trust a run whose "upload" job ran. Take the run created after the merge time.
- An open Studio window on the dev place blocks the publish (HTTP 409 "Server is busy"). Ask Sync-Agent to close Studio, then re-run.
- By hand, this thread alone runs `publish.yml`, `flags.yml`, `watch.yml`, `nightly.yml`, `restart-servers.yml` and the upload workflows, and only with dev or studio targets.
- Live: never, unless Derek says so in his own words. Then `publish.yml` with target `live`, `commit` set to the full sha he tested and `owner_go_ahead` set to his words. Do not start a live run to test the refusal or to read something.

**Restarts**
- Never restart servers unless Derek says so in his own words. A publish reaches new servers only, so on dev a tester rejoins to get the new build.

**Pull requests and review**
- One thread branch, so one open pull request at a time. Park the next change in a git worktree or as `git format-patch` files in this folder.
- Run `bash games/clean-a-cat/tools/prepush.sh` before every push and push only on "Pre-push check passed".
- Never reset or force-push the branch while its pull request is open. After a merge, start again from the newest main.
- GitHub from a cloud thread is `gh api` REST only (GraphQL is refused, so `gh pr` and `gh issue` fail). Auto-merge, ready-for-review and review threads are under `repos/<owner>/<repo>/pulls/<n>/ccr/`.
- Review-QA posts "Review-QA: PASS at <sha>" as a comment and arms auto-merge. A push after that needs the reviewer again.
- After a pull request opens: message Review-QA with what changed, Growth with any new switch, Design when a screen they built is touched.
- Never assign the pull request to, or request review from, GitHub login 2573351 (not a collaborator).

**Code**
- `ScrubController.luau` is close to Luau's 200 locals. Add state as fields on the module table or on the Visit, never a new top-level local.
- The UI gate measures text with each font's own widths since PR 1681. `pillfit` fails the gate in dev's switch state (`node uigate.mjs --devstate`) and is a warning at the default switches.
- A UI gate scene that needs a switch must turn it on in `tools/cloudcheck/uigate-scenes.luau`.

## 5. Files in this folder
- `Gameplay Engineer.md`: the role file. Start there.
- `handoff.md`: this page. It replaces `handoff-2026-11-28.md`, which can move to `archive/`.
- `wip-2026-12-04/`: the parked changes above.
- `tools/`: helper scripts this thread uses every day. Set `THREAD_BRANCH` to the thread's branch and `S` to a scratch folder first; they assume the game repo is at `/home/claude/Clean-a-Cat`.
  - `nextpr.sh WORKTREE`: moves the thread branch to the newest main, cherry-picks the worktree's commits (keeps both sides of a `LiveFlags.luau` conflict), runs `prepush.sh`. Only when no pull request of the thread is open.
  - `openpr.sh TITLE BODYFILE`: pushes, opens a draft pull request, marks it ready, prints the number.
  - `lsp.sh WORKTREE`: runs CI's luau-lsp and the test type check on a worktree.
  - `addflag.py <LiveFlags path> <key> '<description>'`: adds a switch in both lists.
  - `shot.js <svg>=<png>`: turns a UI gate SVG into a PNG to look at.
- `build-catalogue-2026-11-30.md`: the builds and upgrades catalogue as drafted for Derek, with why each number was chosen. Design-Agent's `tuning.md` holds the final numbers; keep this for the reasons.
- `portraits-2026-11-30-sha256.txt`, `uploads-2026-11-28/no-blush-8-ids.txt`: records of group uploads (asset ids and file hashes), kept so nobody uploads the same pictures twice.
- `wip-staffcarry-1138/`: old patches. That work merged as PR 1163 on 2026-11-28, so the folder can be dropped.
- `archive/`: older handoffs.
