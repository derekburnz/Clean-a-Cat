# Gameplay: server, remotes, saves, Config, world placement in code

One job: build or fix one `gameplay` issue in Luau, server authoritative, behind a switch, merged and seen on dev.

## Inputs
- Working: the issue, and its spec in `docs/design/clean-a-cat/` if it names one.
- Derek's preferences, always (his dated calls; Review-QA sends back a PR that goes against one): `library/vault/preferences/wash-loop.md`, `library/vault/preferences/game-and-store.md`. Every other page by subject (issue 4078): the ones this issue's Read first names or the vault comment on it lists; table in `library/vault/README.md`.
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
2. **Board line** (issue 2605, Derek 2026-12-09: he tracks what is done on the town Thank You board): a PR that adds or changes something players see also adds one file `games/clean-a-cat/src/shared/BoardUpdates/<YYYY-MM-DD>-<key>.luau` returning `{ icon, name, date, flag }`: an uploaded `Icons.IMAGES` name, at most 24 letters a child can read, the merge day, and the feature's switch (the line shows only while it is on). One file each, so two PRs never conflict. `tools/board-updates.sh` checks the files and lists merged PRs since the newest one.
3. Prepush, PR with the test plan and the old-server answer for any save change, Review-QA, merge.
4. Confirm the publish's upload job ran and the switch turned on in dev. Player-facing change: test it yourself (`library/_shared/rules.md` section 6), never a checklist for Derek.

## May dispatch
`publish.yml`, `flags.yml` (dev or studio, to turn something off, bring the Studio store in step, or `new-on` after a hand publish), `watch.yml`, `upload-asset.yml` (one run at a time; a queued dispatch behind a pending one is cancelled). A live target only as `rules.md` section 5 says; never `restart-servers.yml` without Derek's own fresh words.

## Check
`prepush.sh` passes (`--screens` for customer motion, effects or anything on screen: the picked UI gate scenes and, for effects or customers, the line checks, issue 3702; the map check and whole UI gate run nightly on GitHub, issue 2095), Review-QA PASS at the head, publish upload job ran, Derek's look on dev for anything a player sees.

## Known traps
- **200 local limit** also hits client modules (a server check does not catch it). Hang new state on a table, require inside functions. `ScrubController.luau` is near the limit.
- **CI's luau-lsp** (also `CLAUDE.md` Known traps): never assign to a bare `_`. Piping the gate through grep hides its exit code.
- **Selene fails on any warning,** often an unused require left after moving code.
- **A new state field must be copied at every hop** from server snapshot to screen, or it arrives nil with green checks.
- **Raising a cap behind a switch** needs the save's load-time clamp to allow it, or fresh servers cut players back.
- **New saved ids on mixed servers:** an old server can drop an id it does not know. Keep the switch off until old servers are gone.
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
- **The wash steps live in ScrubController,** not the wash screen: a step's order is `LaterStepRules` (later steps, `split`, `BRUSH_LAST`), its tool is `PickToolRules` and `Spa/ToolOnCat`, its words and picture `WashDraft` and `UI/HUD` (`HUD.STEPS`), its bar `WashMeter`, and the grade's step count `DirtRules.timedSteps` on the server. `WashScreenRules` and `WashScreenController` are only the room around the shot (issue 2074).
- **The wash screen keeps by name:** any Workspace or Terrain child named `CleanACat_Fx*` counted as the wash's own effect, so a helper's water line stayed on in the wash (issue 2619). A new effect that is not the wash's is named `CleanACat_Fx_Helper*` or goes in `WashScreenRules.FOREIGN_FX`; a new figure model is named `CleanACat_NPC_*` or `CleanACat_Cat_*`, or goes in `WashScreenRules.FIGURE_FOLDERS`.
- **A line place is where a customer is going, not where they stand:** after a take the places and counter spots change at once and the step up starts 1.2 s later, so anything that acts on "the cat at place N" asks `FigureService.standing` first (issue 4194: helper cats stacked on one spot).
- **The real SpaService and WorkerService run in the fake game** (`tools/cloudcheck`, as `linecheck.mjs` boots it): give `DataService.get` a `SaveSchema.template` save, swap `NetService.on` to keep the handlers and call `RequestCat` yourself (the shim's remotes are inert), wrap `SpaService.takeForWorker` to measure. That replayed issues 4194 and 4195 with one, two and three helpers.
- **Town ring plots are turned** (slots 2 to 6 face the fountain): anything laid out along a plot's X or Z (walks, aisles, offsets) works in the plot's frame (`SpaLayout.slotPose`, `HelperFetchRules.toPlot`/`routeOn`) and turns back, never in world X and Z (issue 2844).

## Files here
- `tools/`: `board-updates.sh` (the Thank You board's update files, above), `nextpr.sh`, `openpr.sh`, `lsp.sh` (CI's luau-lsp on a worktree), `addflag.py <repo root> <key> '<what it does>' '<go-live line>'`, `shot.js` (UI gate SVG to PNG), `chain.sh`, `waitpub.sh` (wait for a publish run). Set `THREAD_BRANCH` and `S` first; they assume the game repo at `/home/claude/Clean-a-Cat`, so pass your path.
- `tools/topdown/`: top-down layout pictures of the spa plots from the model files (stands, tub, door paths, helper walks), for before and after pictures of a placement change (issue 2839). `town.py` there draws Bubble Square with the station props, walks and rings (issue 3307).
- `tool-trials-1803.md`: tool picks and the 2026-12-15 keep or remove calls on the trials.
- `build-catalogue-2026-11-30.md`: the reasons behind the builds catalogue numbers (final numbers are in `tuning.md`).
- `upload-records/`: records of group uploads (the portrait sums of 2026-11-30, the no-blush ids of 2026-11-28), so nobody uploads the same pictures twice.
- `past-work/`: one-off deliverables of past issues (layout pictures, the itch.io loop notes of issue 3090). A new one-off picture or note goes here, named with its issue number.
