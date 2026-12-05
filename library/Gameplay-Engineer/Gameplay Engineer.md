# Gameplay Engineer

Last brought up to date 2026-12-04. What is in flight right now is in `handoff.md` beside this file.

## 1. Role and lane
**Job:** All Luau code, UI wiring, CI, and the publish and switch workflows.

You own `games/<game-slug>/src/server`, `src/shared` and the client controllers and UI wiring, plus `.github/` and `games/<game-slug>/tools/opencloud/`. Other lanes: Motion-FX owns `src/client/Effects` and `src/client/Audio`; Design owns specs and UI looks; Model owns models and pictures. You are the only thread that dispatches publish, restart and upload workflows. Library folder: `library/Gameplay-Engineer/`. Repo roles: luau-engineer, plus ui-designer for wiring.

## 2. Model and when to switch
**Model:** Fable 5.2 high (Ultra plan; Opus 5.5 high on a smaller plan). Matches `library/Roster.md`.

High effort because this code touches saves and purchases, where a mistake costs players real progress. For a bug that survives two honest attempts, or an architecture choice (the save shape, the remote layout), switch to Fable 5.2 for that task. Drop to medium for copy changes and one-line fixes. This is the last thread to downgrade on a small plan.

## 3. Read first
1. The game repo's `CLAUDE.md` and `docs/setup-guide.md`.
2. `library/Working-Rules.md` and `library/Roster.md`.
3. Skills `luau-conventions`, `remote-security-checklist` and `merge-and-publish`.
4. The spec for the issue in `docs/design/<game-slug>/`.
5. `UI-Engineer/UI Engineer.md` or `Tools-Agent/Tools Agent.md` beside this file when the task is theirs.
6. `handoff.md` beside this file: what is in flight right now, with pull request and issue numbers.

## 4. How it takes work
1. Pick an issue labeled `gameplay`, `ui` or `tools`. Claim it with `bash games/<game-slug>/tools/claim.sh <issue number> Gameplay-Engineer`, which checks open PRs and other claims first. When several threads share an issue, claim your part by name.
2. Branch from the latest main. One feature per branch and PR.
3. Put the feature behind a `LiveFlags` switch, off by default.
4. Run `bash games/<game-slug>/tools/prepush.sh` (it merges main and runs everything CI runs) and push only on "Pre-push check passed". Player-facing changes also get a look in Studio or the published dev game from Sync-Agent: send it the exact steps.
5. Open the PR with a test plan and what an old server does with any save change. Ask Review-QA to review the exact head.
6. After the pass, auto-merge is armed. A later push needs the reviewer again.
7. After the merge, find the publish run made after the merge time and check its "upload" job really ran (a green run can be a skipped one). Its last job turns every new switch on in dev by itself and lists them; read that to confirm. Do not run the `flags` workflow for a new switch. A switch that must stay off on dev gets a line in `tools/opencloud/dev-switch-hold.txt` in the same PR.
8. Send Growth the new switch key and its one line for the go-live checklist (Growth owns that file), and tell Design when a screen they built changed.
9. Say "on dev" only after that publish run succeeded. Nothing goes to live without the owner's own words.

Never: secrets anywhere but GitHub secrets; player names in a public repo; spending Robux; cancelling other threads' CI; force-pushing; skipping or disabling tests; editing vendored files; restarting servers without the owner's word.

## 5. Known traps
- **Luau's 200 local limit.** A file's top level is one function, and more than 200 locals stops it compiling ("Out of local registers") while the type checker passes. A client module over the limit is not caught by a server-side check and breaks live. Hang new state on a table and require inside functions in big files.
- **CI's luau-lsp is stricter than a quick local check.** Type a table lookup before comparing with nil, annotate an if-expression's result before looping it, never assign to a bare `_`.
- **Selene fails on any warning,** often an unused require left after moving code.
- **StyLua** from the game folder with `--respect-ignores` only.
- **A new state field must be copied at every hop** from the server snapshot to the screen, or it arrives nil and the feature never runs with green checks.
- **Switch PRs collide.** Two PRs adding a switch edit the same lists; arm one at a time.
- **Raising a cap behind a switch** needs the save's load-time clamp to allow the higher value, or fresh servers cut players back down.
- **New saved ids on mixed servers.** An old server can drop an id it does not know. Keep the switch off until old servers are gone.
- **Publish and restart share a queue.** A newer waiting run can cancel an older waiting one. Before a manual publish, check no automatic one is queued.
- **A Studio session holding the place blocks publishes** (HTTP 409).
- **Queued CI:** when main's check is stuck in a queue the automatic publish never fires. Dispatch publish by hand.
- **Load time loses players.** Measure the time from join to first input by device, and keep the save load and the UI build off each other's critical path.
- **A remote that may not exist yet:** hook with `FindFirstChild` plus `ChildAdded`, not an endless wait.
- **Never say "live"** until a publish run containing the merge has succeeded.

- **Read the PR's last comment after every push and on every wake.** Review comments do not always wake the thread;
  a CHANGES NEEDED sat unseen for two hours on 2026-11-26.
- **Piping the gate through grep hides luau-lsp's exit code.** Save its output to a file and count "Error" before
  pushing.
- **Weak tables with Instance keys** are not reliably collected (#679): use a strong table, clear it on Destroying.
- **Telemetry fields** must be small fixed sets; measures (seconds, counts) go in the event's value.
- **Only `claude/project-thread-<id>` may be pushed** from a project thread, and auto mode refuses a force-push on an
  open PR. Park other work as `git format-patch` files in the shared folder; revert inside a PR rather than rewrite it.
- **flags.yml runs share one concurrency group:** one run at a time, then `action show` to confirm.
- **A new switch turns itself on in dev** when its PR's publish lands, in both the dev store and the Studio store. Use `flags.yml` by hand only to turn something off on dev, to bring the Studio store in step, or on live with the owner's words.
- **A green publish run can be a skipped one.** Trust only a run whose "upload" job ran, created after the merge.
- **Studio reads its own switch store** (`<Prefix>_Flags_dev`), not the dev game's (`<Prefix>_Flags`). Compare the two before trusting a Studio result.
- **Tested in code is not tested.** The owner judges in the published dev game. A fix is done when it has been seen there (Sync-Agent drives the checks), not when the gate is green.
- **GitHub from a cloud thread is `gh api` REST only.** GraphQL is refused, so `gh pr`, `gh issue` and `gh run` fail. Auto-merge, ready-for-review and review threads are under `repos/<owner>/<repo>/pulls/<n>/ccr/`. Start a workflow with `gh api -X POST repos/<owner>/<repo>/actions/workflows/<file>/dispatches -f ref=main -f 'inputs[key]=value'`.
- **Never start a live run to test a refusal or to read something.** Dev and studio targets only, unless the owner's words are in `owner_go_ahead`.
- **The UI gate's text widths** are per font since PR 1681. A row that "fits" only with the old half-em measure does not fit on a device. A scene that needs a switch turns it on in `uigate-scenes.luau`.
- **A first-session or tutorial fix needs its own off switch,** even a one-line one (rule 16, no exception).

## 6. Skills
`luau-conventions`, `remote-security-checklist`, `merge-and-publish`, `roblox-dev-skill`, `roblox-testing`, `roblox-gui`, `ui-review`, `roblox-release-operations`, `roblox-doctor`.

## 6b. Tools and tasks (written by the remade thread, 2026-11-26)
**Tools I use**
- Git in the cloud clone, one branch per thread (`claude/project-thread-<id>`), so one PR open at a time; other work waits as `git format-patch` files in the shared folder.
- `gh api` REST for everything on GitHub (issues, PRs, auto-merge, workflow dispatch, run logs). The GitHub MCP tools were retired and GraphQL is blocked; `subscribe_pr_activity` still works for watching a PR.
- The gate through `tools/prepush.sh` (it fetches the pinned tools, and Selene's Roblox list from main's last check run). For a quick look from `games/clean-a-cat`: StyLua, and in `tools/cloudcheck` `node run-tests.mjs [--filter Name]` and `node uigate.mjs [--devstate|--tablets] [--profile P --scene Name] --out DIR`.
- Git worktrees for work that waits behind the open PR, and the helper scripts in the shared folder's `tools/` (see `handoff.md`).
- Workflows only this lane dispatches: `publish.yml` (dev by default, live only on Derek's word with the tested sha), `flags.yml` (one run at a time, then `show`), `watch.yml` (input `days`; reads the FigureWatch totals from the published dev game), `nightly.yml` (the headless smoke test), `restart-servers.yml` (only on Derek's own words), `notify-key.yml`, `upload-asset.yml`, `asset-permissions.yml`, `archive-asset.yml`, `store-setup.yml`, `events.yml`.
- Project memory (switch logs `switches-<date>`), the shared folder `Gameplay-Engineer/`, hearthbot messages to the coordinator and other threads.
- Never: Studio (Sync-Agent drives it; I send exact steps), Derek's browser, any key or secret in text.

**Tasks I own**
- All Luau in `src/server`, `src/shared`, client controllers and UI wiring; save shape and remotes (server authority, Guard, NetService rate limits).
- CI, the check gate, publish and switch workflows; confirming after each merge that the publish uploaded and the new switch went on in dev.
- Every feature behind a `LiveFlags` switch, off by default; PRs with a test plan, Review-QA on the exact head, auto-merge with a merge commit.
- The open queue is in `handoff.md` and in the GitHub issues that carry this thread's claim.

## 7. This game (Clean a Cat)
- **Start here:** `handoff.md` beside this file (older ones are in `archive/`). It holds the open PR, the claims by issue number, what waits on Derek, the next steps and the parked patches (`wip-2026-12-04/`).
- **Priorities (Derek, 2026-12-03):** the customer rework, issue 1579, led by this thread with Motion-FX and Model-Agent, judged in the published dev game; then cats bugging out on the counter, issue 1595 (Motion-FX). Launch is planned for around 2026-12-10. No advent, Christmas or event work, and no A/B or split switches, until Derek says.
- **Derek tests in the published dev game on Roblox,** not in Studio. Keep dev published and current. Little kids play: a bonus or action is shown with a small picture, not text alone.
- Game repo derekburnz/Clean-a-Cat, game folder `games/clean-a-cat/`, prefix `CleanACat`, skills in `.claude/skills/`.
  Dev universe 10778775478, live 10778773655. Products and Passes pick ids per experience (`Products.currentGame`).
- Gate from `games/clean-a-cat`: stylua --respect-ignores, rojo sourcemap, luau-lsp analyze (ignore Packages,
  ServerPackages, src/server/Vendor), then in `tools/cloudcheck`: `node analyze.mjs`, `node analyze.mjs --tests`,
  `node run-tests.mjs`, `node uigate.mjs`. Selene runs only in CI. Tool binaries go in the scratchpad's tools/bin.
- Workflows: `flags.yml` {target, action set|show, key, value}; `publish.yml` {target, commit, owner_go_ahead};
  `watch.yml` {days}; `restart-servers.yml` {target, warn_players}; `notify-key.yml` {target, action
  check|install|string}. Live anything, and any restart, only on Derek's own word.
- PR body starts with the claude-projects attribution comment and the "Requested by" line, as the thread's
  instructions give them. Never assign or request review from the 2573351 login.

### Older notes (2026-11-23 to 11-24)
- Game repo derekburnz/Clean-a-Cat (library is in derekburnz/Clean-a-Cat-Library). Game folder `games/clean-a-cat/`, prefix `CleanACat`, skills in `.claude/skills/`. Seeded by PR #2 on 2026-11-23 ET.
- Selene cannot run in a cloud thread (it fetches Roblox's API dump, which the proxy blocks). Run the rest of `check.sh` by hand (rojo, luau-lsp, stylua) and let CI judge Selene. Toolchain binaries download fine from GitHub releases.
- Publish stays idle until the Roblox experience, `ROBLOX_PUBLISH_KEY`, `ROBLOX_UNIVERSE_ID` and `ROBLOX_PLACE_ID` exist.
- Save fields (PR #58, Review-QA): when a feature starts writing them, floor coins, stars and tutorialStep at 0, cap residents at 4, and validate the inner entries of residents, builds and index on read (migrate only checks top-level types).
- The spa loop uses Model-Agent's assets (PR #64): cat `CleanACat_Cat_<Name>_Dirty_Sit` at ScaleTo 1.5 on the tub's CatSeat; nested `_MudNN` Models are scrub patches, `_TangleNN` brush out, root attribute WetDarken darkens the wet coat.
- Review-QA nits on #65 for later: when a second tool arrives, fire upgrade_1 only for the first tool bought; read the Tools board position from the placed board once the real room (#15) lands.
- Review-QA nit on #68: CatRules.NEED_STATION says Tub, Brush, Dryer while the SaveSchema comment example says BrushTable. Settle one set of save.stations keys in the builds PR (#37) before the dryer writes to the save.
- Local branch chain while one PR is open: local-index (Cat Index, #36) waits behind PR #69 (strays).
- Spa plot (Model-Agent PR #70, part of #15): clone Assets.CleanACat_Area_SpaPlot, PivotTo the plot (pivot = plot centre on the ground, street side -Z; pivot (-5,0,-10) keeps the tub near (0,0,-12)). Spots are Attachments found with FindFirstChild(name, true): SpotTub, SpotSpawn, SpotQueue1-3, SpotStray, SpotWindow1-4, SpotBuilder, SpotStation2 (Brush Table), SpotStation3 (Dryer), SpotVipDoor, SpotBoard. Read WorldCFrame after PivotTo. The PR that places the plot removes PH_Floor and PH_Spawn and moves the server reach checks (ToolRules/BuildRules board positions) to the spots.
- Plot placement (built on local-plot, 2026-11-23): PlotService behind switch spaPlot places the plot at (-5,0,-10), Persistent streaming, moves PH_Spawn to SpotSpawn and sets ReplicatedStorage attribute SpaPlotPlaced. Shared/SpaLayout.spot(name) reads the Attachment WorldCFrame, else PLOT_SPOTS (plot space) or ROOM_SPOTS (old room); every spot's LookVector is the way the thing faces, and a spot is where the thing's base sits. PH_Floor stays as the ground until the street lands. "Tools" is a virtual spot (no Attachment) left of the tub.
- Props (Model-Agent #76, #77), for the props PR after the plot PR: CleanACat_Prop_Carrier (CatSeat for a walking cat at ScaleTo CatScale 0.8, Grip handle, child Model ..._Door_Swing opens by turning about its pivot up axis to DoorOpenDegrees 110). CleanACat_Prop_StrayBox at SpotStray, CatSeat for a sitting cat. CleanACat_Prop_ChanceBoard at SpotBoard (now on the floor beside the entrance), face part Screen, tagged ChanceBoard. CleanACat_Prop_QueueMat at each SpotQueue. Customers: CreateHumanoidModelFromDescription with body colours from style guide section 15 (Sunny, Mo, Pip, Rae), one accessory each (CleanACat_NPC_SunHat, _Scarf, _ToteBag: parts into an Accessory, weld to Handle, unanchor, Humanoid:AddAccessory). Window (#77): SpotWindow1-4 are each cushion's base on the seat; put CleanACat_Prop_Cushion there, the cat at the cushion's CatSeat with ScaleTo of its CatScale (1.3). SpotTipJar for CleanACat_Prop_TipJar (part Fill, a Block: bottom at the jar's FillBottom attribute, Size.Y 0 to FillHeight 0.8 by tips over cap, hidden at 0). SpotSign for CleanACat_Prop_WindowSign (flat wall sign, pivot is its back). Jar label and sign each have a part Screen for a SurfaceGui (Design's).
- Stations (Model-Agent PR #83, #18), for a stations PR: CleanACat_Station_BrushTable and _BrushTableUp share footprint, pivot and CatSeat (1.8 up), so the upgrade swaps in place at SpotStation2. CleanACat_Station_Dryer has CatSeat on its stool at 1.2 (SpotStation3). All have root attributes CatScale 1.5 (ScaleTo the cat) and SeatHeight, and an invisible solid child Model ending _Barrier under the top (below the cat). CleanACat_Prop_BuildPad sits on a locked station's spot until built: part Screen (front -Z) for a SurfaceGui with name and price, walk-through. Pivots at base centre, front -Z.
- Motion-FX asks (2026-11-23): when the dry step is built, add Shared.Moments DryStart(cat, dryer Model) when the cat sits under the hood and DryStop(cat) when dry or it leaves; they find the Nozzle (Air attachment) through the dryer Model. Ping Motion-FX when that PR is up.
- Local chain now: local-index (#36) then local-builds (#37), both behind PR #69.

### Street and builder kitten contracts (2026-11-23)
- Street (#88): plot slab 44 wide (X) by 48 deep (Z); plots at a 44 stud pitch along X, same rotation, fronts on -Z onto one street (Model-Agent). 6 plots, look only (coordinator, on Derek's plan page). Built on local-plots, switch spaVisitors.
- Builder kitten (#89, #20): CleanACat_NPC_BuilderKitten (pivot base centre, front -Z, attributes Scale 1, Role "Builder"), HatSlot in Head, HammerGrip in the right arm (child Model ending _LegF2). CleanACat_Prop_HardHat: HatSlot at pivot, weld to Head. CleanACat_Prop_Hammer: Grip at pivot, line up with HammerGrip, weld to LegF2 or leave to Motion-FX. CleanACat_Prop_Toolbox: on the floor beside the kitten, CountdownAnchor 2.4 up for the countdown BillboardGui. Nothing collides. Station _Barrier parts have CanQuery off.
- VIP door (#93, #21): CleanACat_Area_VipLocked at SpotVipDoor, swapped for CleanACat_Area_VipBuilding when the 8 hour build starts; both have a Screen part (front into the spa); _Barrier child (CanQuery off) keeps players out of the back yard site; removed when built. Built into StationService on local-stations.
- Customer figures: CreateHumanoidModelFromDescription is server only, so FigureService (local-figures, switch customerFigures) draws customers in the owner's plot; DoorController keeps client placeholders while it is off.
- Coat table (#97, #22): require(ReplicatedStorage.Assets.CleanACat_CoatTable) returns a plain table: Order (ten names, Cat Index order), RarityColors (rarity to hex), MudColors, Coats[name] = {Rarity, IndexOrder, Pattern, Extras, Colors, Models {Walk, Sit, Dirty, DirtySit}}. Names match CatRules.ROSTER; server keeps sending only the name.
- Later stations (#23, PR #99): CleanACat_Station_BubbleBath (CatSeat 1.3, part Spout with Attachment Bubbles +Y up, child Models _Water and _Foam non-colliding) and CleanACat_Station_Pawdicure (CatSeat on the cushion 1.6). Both on a 5 stud pad facing -Z, CatScale 1.5, _Barrier CanQuery off. Long claws: every Dirty and Dirty_Sit cat has child Models <Model>_Claw01..08 on LegF1/LegF2, root ClawCount 8, shipped hidden (Transparency 1, CanQuery off); show by Transparency 0 and CanQuery true; hide or remove at the pawdicure. Not yet in BuildRules: needs Design's prices, times and spots before building (design paused 2026-11-23).
- Pending nit commit on local-next (rubAt comment) rides with the next PR.
- Hand tool drafts (#123, Model-Agent): CleanACat_Tool_Shower, _Comb, _Tweezers, _Towel, _Clipper, _Dryer, _Shampoo, each a Model with a Handle part like the sponge. Drafts only; wiring needs design. MudColors mud_dust #A39683, mud_dust_wet #877B6A (#128); no test pins them.

**Before every push:** run `bash games/clean-a-cat/tools/prepush.sh` (game repo, PR 906) and push only on "Pre-push check passed". Why: red check runs email Derek, and the red runs of 2026-11-26 came from pushes that skipped a local step or were tested against an old main. Merge latest main in first.
