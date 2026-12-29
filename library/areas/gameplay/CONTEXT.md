# Gameplay: server, remotes, saves, Config, world placement in code

One job: build or fix one `gameplay` issue in Luau, server authoritative, behind a switch, merged and seen on dev.

## Inputs
- Working: the issue, and its spec in `docs/design/clean-a-cat/` if it names one.
- Derek's preferences, always: `library/vault/preferences/wash-loop.md`, `library/vault/preferences/game-and-store.md`. Also the pages this issue's Read first or its vault comment names (table: `library/vault/README.md`). A PR that goes against one is sent back.
- Reference, always: skills `luau-conventions`, `remote-security-checklist`, `merge-and-publish`.
- Reference, by kind of work:
  - a remote, purchase or world interaction: `remote-security-checklist` (already above), `monetization-policy` if it costs Robux or is random
  - save shape: `games/clean-a-cat/src/shared/SaveSchema.luau` and the "Claim work" rule for shared files
  - tests: `roblox-testing`
  - a client screen too: `library/areas/ui/CONTEXT.md` (and claim the UI part)
  - an engine API you have not used: `roblox-dev-skill`
  - a release or rollback: `roblox-release-operations`
  - controls, touch buttons, gamepad or cameras: `roblox-input`
  - lag, frame drops, memory or network cost: `roblox-performance`
  - a separate DataStore (not the profile): plugin skill `roblox-dev:roblox-datastores`; a strict type error you cannot read: `roblox-dev:luau-strict-typing` (both are account plugins, see `library/_shared/skills.md`)
  - analytics events in code: `roblox-analytics-liveops`

Do NOT load: other areas' folders, `docs/growth/`, studio reports.

## Owns
`games/clean-a-cat/src/server`, `src/shared` (except `*ViewRules.luau` UI rules), client controllers. Not: `src/client/Effects`, `src/client/Audio` (motion-fx), `src/client/UI` looks (ui), models (model).

## Process
1. Claim, build on your branch. Add the switch and its go-live line, each a new file (`tools/addflag.py` here writes both; `library/_shared/rules.md` section 5).
2. **Board line** (issue 2605; Derek follows what is done on the town Thank You board): a PR that adds or changes something players see adds one file `games/clean-a-cat/src/shared/BoardUpdates/<YYYY-MM-DD>-<key>.luau`.
   - It returns `{ icon, name, date, flag }`: an uploaded `Icons.IMAGES` name, at most 24 letters a child can read, the merge day, and the feature's switch. The line shows only while the switch is on.
   - Add `line`, one sentence of at most 60 letters: without it the headline stands alone on the board. A little fix also gets `small = true`, so it takes no headline's place (issue 5191).
   - News of a set moment (a season, an event) also gives `startsAt`, and `endsAt` when its words stop being true: it stays hidden outside them (issue 4928).
   - `tools/board-updates.sh` checks the files and lists merged PRs since the newest one.
3. Prepush, PR with the test plan and the old-server answer for any save change, Review-QA, merge.
4. Confirm the publish's upload job ran and the switch turned on in dev. Player-facing change: test it yourself (`library/_shared/rules.md` section 6), never a checklist for Derek.

## May dispatch
- `publish.yml`, `watch.yml`.
- `flags.yml` for dev or studio: to turn something off, bring the Studio store in step, or `new-on` after a hand publish.
- `upload-asset.yml`, one run at a time. A queued run behind a waiting one is cancelled.
- A live target only as `rules.md` section 5 says. Never `restart-servers.yml` without Derek's own fresh words.

## Check
- `prepush.sh` passes, with `--screens` for customer motion, effects or anything on screen (`library/_shared/rules.md` section 4).
- Review-QA PASS at the head, and the publish's upload job ran.
- You looked at it on dev when players can see it.

## Known traps
- **200 local limit** also hits client modules (a server check does not catch it). Hang new state on a table, require inside functions. `ScrubController.luau` is near the limit.
- **CI's luau-lsp** (also `CLAUDE.md` Known traps): never assign to a bare `_`. Piping the gate through grep hides its exit code.
- **Selene fails on any warning,** often an unused require left after moving code.
- **A new state field must be copied at every hop** from server snapshot to screen, or it arrives nil with green checks.
- **Raising a cap behind a switch** needs the save's load-time clamp to allow it, or fresh servers cut players back.
- **New saved ids on mixed servers:** an old server can drop an id it does not know. Save it where old code leaves it alone (a new top-level key) and test that before the merge. Never wait for old servers to empty.
- **Publish and restart share a queue:** a newer waiting run cancels an older one. Check none is queued before a hand publish.
- **A green publish can be a skipped one.** Take the run created after the merge and check its upload job.
- **Load time loses players.** Keep the save load and the UI build off each other's critical path.
- **A remote that may not exist yet:** `FindFirstChild` plus `ChildAdded`, never an endless wait.
- **Weak tables with Instance keys** are not reliably collected: a strong table cleared on `Destroying`.
- **Telemetry fields** are small fixed sets; measures go in the event's value.
- **`flags.yml` runs one at a time;** follow with `action show` to confirm.
- **A UI gate scene that needs a switch** turns it on in its own scene file in `tools/cloudcheck/uigate-scenes/` (`h.flag`; issue 2246). Text widths are per font (PR 1681).
- **Read the PR's last comment after every push;** review comments do not always wake the thread.
- **Products and Passes pick ids per experience** (`Products.currentGame`).
- **A posed cat is not a cat at rest:** copy, measure or attach to a cat with `CatMotion.atRest` (hovering eyes 1516, floating bow 1605).
- **The wash steps live in ScrubController,** not the wash screen (issue 2074):
  - a step's order: `LaterStepRules` (later steps, `split`, `BRUSH_LAST`)
  - its tool: `PickToolRules` and `Spa/ToolOnCat`
  - its words and picture: `WashDraft` and `UI/HUD` (`HUD.STEPS`); its bar: `WashMeter`
  - the grade's step count: `DirtRules.timedSteps` on the server
  - `WashScreenRules` and `WashScreenController` are only the room around the shot.
- **The wash screen keeps things by name** (issue 2619): any Workspace or Terrain child named `CleanACat_Fx*` counts as the wash's own effect.
  - Name another effect `CleanACat_Fx_Helper*` or add it to `WashScreenRules.FOREIGN_FX`.
  - Name a figure model `CleanACat_NPC_*` or `CleanACat_Cat_*`, or add it to `WashScreenRules.FIGURE_FOLDERS`.
  - The wash room is turned with the plot (issue 4687): a check of what stands in it goes through `toRoom`, never along world X and Z. A helper's cat is `WorkerCat_<id>`, hidden with its stand.
- **A line place is where a customer is going, not where they stand** (issue 4194). After a take the places change at once and the step up starts 1.2 s later. Anything that acts on "the cat at place N" asks `FigureService.standing` first.
- **To test helpers, run the real SpaService and WorkerService in the fake game** (`tools/cloudcheck`, booted as `linecheck.mjs` does; issues 4194, 4195):
  - give `DataService.get` a `SaveSchema.template` save
  - swap `NetService.on` to keep the handlers and call `RequestCat` yourself, because the shim's remotes do nothing
  - wrap `SpaService.takeForWorker` to measure.
- **To test the wash by hand, run the real ScrubController in a gate scene** (`tools/cloudcheck/uigate-scenes/BrushHold.luau`, issue 4728): it fires presses at UserInputService on a real cat model.
  - Run the body in its own thread and fail when it did not finish: a scene that waits for ever reads as a pass.
- **A wash visit outlives its cats** (issue 4695): `Visit` in ScrubController stays while the player is at the tub, so a field about one cat must be reset in `startCat`. The turn count was not, and a cat given up while turned left the next one at an angle to the photo.
- **Time a wash with more than one kind of hand** (issue 5169): sweeps and careful aim both passed while plain taps did nothing in the scrub, the foam and the brush. `uigate-scenes/TapRub.luau` has a tapping and a rubbing hand to copy; its `washed` gives the seconds of each step.
- **Town ring plots are turned** (slots 2 to 6 face the fountain, issue 2844). Work out walks, aisles and offsets in the plot's frame (`SpaLayout.slotPose`, `HelperFetchRules.toPlot`/`routeOn`) and turn back, never in world X and Z.

## Files here
- `tools/`: set `THREAD_BRANCH` and `S` first, and pass your repo path (they assume `/home/claude/Clean-a-Cat`).
  - `board-updates.sh` (above), `nextpr.sh`, `openpr.sh`, `chain.sh`
  - `lsp.sh`: CI's luau-lsp on a worktree. `waitpub.sh`: wait for a publish run. `shot.js`: UI gate SVG to PNG.
  - `addflag.py <repo root> <key> '<what it does>' '<go-live line>'`
- `tools/topdown/`: top-down layout pictures of the spa plots from the model files (stands, tub, door paths, helper walks), for before and after pictures of a placement change (issue 2839). `town.py` there draws Bubble Square with the station props, walks and rings (issue 3307).
- `tool-trials-1803.md`: tool picks and the 2026-12-15 keep or remove calls on the trials.
- `build-catalogue-2026-11-30.md`: the reasons behind the builds catalogue numbers (final numbers are in `tuning.md`).
- `upload-records/`: records of group uploads (the portrait sums of 2026-11-30, the no-blush ids of 2026-11-28), so nobody uploads the same pictures twice.
- `past-work/`: one-off deliverables of past issues (layout pictures, the itch.io loop notes of issue 3090). A new one-off picture or note goes here, named with its issue number.
