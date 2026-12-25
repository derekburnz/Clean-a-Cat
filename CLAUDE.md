# Clean a Cat studio rules

Game **Clean a Cat**, slug `clean-a-cat`, code and asset names start with `CleanACat`. This repo (`derekburnz/Clean-a-Cat`) is the source of truth. Work on a branch, open a PR and let CI run the gate. Once Review-QA has passed a PR, any thread may turn on auto-merge (merge commit; owner's standing OK, 2026-12-03). Merges to main publish to the dev copy; live is frozen on the release build, version 120 (`85c97257`), until the owner's word (rule 17, skill `merge-and-publish`).

These rules load in every Claude session here. Each has its reason, so use judgment where a case is not covered.

## Read first
`AGENTS.md` (repo root) is the entry guide: it routes each issue by its label to one area folder under `library/`, with the rules every thread follows in `library/_shared/rules.md`. Then, as your area's `CONTEXT.md` says:
1. The vault, `library/vault/`: the lines of `checks.md` for your kind of work (run before a PR; Review-QA runs them on every PR, a **fail** miss is CHANGES NEEDED) and the owner's preferences page for your work.
2. `docs/design/clean-a-cat/gdd.md` (the one-page design).
3. `docs/decisions.md` (what was decided and why; append, never rewrite).
4. The skill for your task in `.claude/skills/<name>/SKILL.md`.
5. `docs/setup-guide.md` when a tool is missing on the PC.

## Where things live
| What | Path | Owner area |
|---|---|---|
| Luau code (Rojo synced) | `games/clean-a-cat/src/{server,client,shared}` | gameplay (UI modules in `src/client/UI/`: ui) |
| Rojo project, tool configs, check gate | `games/clean-a-cat/` | tools |
| CI, Open Cloud publish, live switches | `.github/`, `games/clean-a-cat/tools/opencloud/` | tools |
| Tool versions | `rokit.toml` | tools |
| Design docs, decisions | `docs/design/clean-a-cat/`, `docs/decisions.md` | design |
| Style guide, concepts | `docs/art/style-guide.md`, `docs/concepts/clean-a-cat/` | model |
| UI mockups | `assets/clean-a-cat/ui/` | design, ui |
| 3D sources, exports, Rojo model files | `assets/clean-a-cat/{blender,exports,rbx}/` (`rbx` becomes `ReplicatedStorage.Assets`) | model |
| Effects and audio code (client only) | `src/client/Effects/`, `src/client/Audio/` | motion-fx |
| Animation, VFX and audio sources, license log | `assets/clean-a-cat/{anim,vfx,audio}/`, `docs/audio/` | motion-fx |
| Code reviews, playtest reports | `docs/reviews/`, `docs/playtests/` | review-qa |
| Research, analytics, store page, launch plan | `docs/growth/` | growth |
| Devlog, setup guide | `docs/devlog.md`, `docs/setup-guide.md` | coordinator |
| The working library: area guides, rules, templates | `AGENTS.md`, `library/` | each area its own `library/areas/<area>/` |
| Preferences and recurring-issue checks | `library/vault/` | any thread adds a line; Review-QA keeps the Seen counts |
| Copy of the Claude project's memory and instructions | `library/memory/` | Sync-Agent |

Areas, threads and models: `AGENTS.md` and `library/coordinator/CONTEXT.md`. `.claude/agents/` holds helper roles a thread may spin up, each owned by the area that owns its folders. Sync-Agent owns nothing outside `library/`. Write only in your own folders; for a change elsewhere, open an issue for the owner or add a note under "Proposed" in `docs/decisions.md`. Reason: two agents editing one file is the main source of merge conflicts.

**Project memory** (the Claude project's, not this repo) is an index, `MEMORY.md`, of topic files, each under 4 KB because only the first 4 KB shows when recalled: add to the matching topic file or start a new one, never grow one past that. Dated calls and ids live there; lasting preferences and checks go in the vault. **The cloud shared folder** holds pictures, videos and private files: nothing loose at its top level, every file in `work/<issue>-<name>/` (layout in `library/coordinator/shared-folder-CLAUDE.md`).

## Rules
1. **Agents never work in the live place.** Commit before any agent session. Reason: a mistake there reaches players at once.
2. **Code lives in files.** Edit scripts under `src/`; Rojo syncs them and overwrites any Studio edit. Studio is for the world, non-script instances, playtests, console output and screenshots.
3. **Server authority.** The client asks and the server decides. Validate every remote argument and rate-limit every remote (skill `remote-security-checklist`). Reason: a player can run any code on their device.
4. **Pipeline per feature:** spec, build, review, QA. No agent signs off its own work.
5. **Small steps.** One feature per PR with a test plan. Small same-area fixes may share one PR with a list of what changed; a thread may batch several features in one PR with one switch each. Reason: small changes are easy to review and roll back.
6. **Done means the gate passes** (`games/clean-a-cat/check.sh` or `check.ps1`: rojo sourcemap, luau-lsp, selene, stylua), the vault checks for your work pass and a playtest shows no new console errors.
7. **Creator Store assets** are checked for scripts before use (skill `roblox-creator-store-security-audit`). Reason: free models are the usual backdoor.
8. **Original IP only.** Mechanics may be inspired; names, characters, art and audio are ours.
9. **Paid random items** follow `monetization-policy`: odds shown before purchase, also when bought with a currency Robux can buy.
10. **Young audience.** No dark patterns, filter user text, match the declared maturity label.
11. **Models.** Every thread, and any helper it starts, runs on Opus 5.6 (Derek, 2026-12-24: "fable is at cap switch everything to opus 5.6 from now on"; replaces the 2026-12-22 mix with Fable 5.2), at high or extra high effort.
12. **Decisions** go in `docs/decisions.md` with date and reason. An entry that adds a workflow, script or rule ends with `Template: yes` or `Template: no`.
13. **Secrets** stay in environment variables or GitHub secrets, never in the repo, chat or memory. The repo is public: no player names, user ids or sales numbers.
14. **Explain Roblox concepts** the first time they come up; the owner may be new to Luau and Studio.
15. **Issues and claims.** Every request, research included, starts as a GitHub issue (routine upkeep excepted: skill `routine-upkeep`, Derek 2026-12-17) from one of the forms in `.github/ISSUE_TEMPLATE/` (Task, Bug, Research, Claim work; body headings in `library/_templates/issue.md`) with an area label from `.github/labels.json` (`ui`, `animation`, `gameplay`, `model`, `sound`, `vfx`, `store-art`, `tools`, `qa`, `design`, `growth`, plus `launch-blocker` and `on-hold`); `issue-labels.yml` adds the area and `simple` labels from the form. Claim with `bash games/clean-a-cat/tools/claim.sh <issue> <thread>`, which checks open PRs and claims first. The finishing PR says "Closes #N". Open a "Claim work" issue before multi-PR work or work on shared files (the design document, `Services/DataService.luau`, `src/shared/SaveSchema.luau`, shared modules like `Remotes.luau`). Reason: threads must not build the same thing twice.
16. **Live switches.** A new feature ships behind a switch, off by default: a new file `src/shared/LiveFlagSwitches/<key>.luau` (copy `exampleFeature.luau`; the lists in `LiveFlags.luau` are closed since issue 2246, so two PRs adding switches never touch one file), and merges and publishes while off. On dev it turns on by itself when its publish lands (the publish run's last job lists them). A switch that must stay off in dev gets a reason line in `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt` in the same PR. The PR that adds a switch also adds its go-live line as a new file `docs/growth/go-live/<key>.md` (key, what it needs, when it may go live), never an edit of the checklist. On live it goes on with the live push that carries it, once live is open again (rule 17); the off switch stays for rollback. Every tutorial or first-session change ships this way, no exception. Reason: a bad first minute loses players, and a switch flips in a minute.
17. **Publishing and restarts.** Merges to main publish to dev (Clean-a-Cat-Dev) when the repo variable `AUTO_PUBLISH` is true, never to live. **Live is frozen on the release build, version 120** (`85c97257`, pushed 2026-12-25 10:58 AM ET on his "push fixes to live and watch the areas fixed to make sure it works") (Derek, 2026-12-24, ads started: "this will be starting release version (I am starting ads today) and then continue working on everything on dev"): no live push and no live switch change until his new word; all work goes to dev. This pauses his standing OK of 2026-12-22 ("ok to all for going live from now on"), so never put those words on a run now. When he gives the word: finish the batch on dev, check it, then one live push with the switches dev has on: `bash games/clean-a-cat/tools/full-pass.sh` names the newest main commit that already has a full check pass (`full-watch.yml` keeps one ready, issue 4248; by hand: `check.yml` with `commit`, about 90 minutes), then `publish.yml` with target `live`, that `commit` and `owner_go_ahead` his words; without them a live publish, switch change or restart stops red. Do not ask him when live opens again; keep working on dev. **One exception, funnels** (Derek, 2026-12-25: "put funnels instantly always that isn't something that effects live"): a switch that only counts players goes on in live as soon as dev shows it counting, with those words in `owner_go_ahead` (how: `library/_shared/rules.md` section 5). A publish reaches new servers only. Never restart servers without the owner's own fresh words. Reason: ads bring new players to a build he chose, and a restart disconnects everyone.
18. **Uploads are group owned.** A personal upload does not load in a group-owned game, and placeholder art can hide that for days. Check each upload loads on dev, then on live after promotion.

## Roblox quick facts
- A **place** is one world file; an **experience** (universe) is the published game holding places.
- **Server scripts** run on Roblox's server, **client scripts** on each device, **ModuleScripts** are libraries either side can `require`. `ReplicatedStorage` is visible to both, `ServerStorage` to the server only.
- **RemoteEvents and RemoteFunctions** connect client and server; an exploiter can fire any of them with any arguments.
- **Rojo** maps folders on disk to the instance tree (`default.project.json`).
- **DataStores** hold saves and the live switches.
- **Open Cloud** is Roblox's web API; GitHub Actions uses it, with a key in GitHub secrets, to publish and flip switches.

## Naming
Files `PascalCase.luau`; server entry points `.server.luau`, client ones `.client.luau`. Studio instances `PascalCase`. Assets `CleanACat_<Category>_<Name>` (see `asset-pipeline`). Placeholder parts `PH_<Thing>`.

## Before every push
Run `bash games/clean-a-cat/tools/prepush.sh` and push only after "Pre-push check passed". It merges the newest main and runs what CI runs on a pull request, the quick set (check.sh with the pinned tools, the cloudcheck types, unit tests and rule checks; a few minutes). `--full` adds the map check, line checks and the whole UI gate (55 to 75 minutes in the cloud), which GitHub runs every night and a live publish needs on its commit. `--screens` adds the quick screen check instead, beside the quick set less its scene and leak checks (GitHub runs both on every pull request): the UI gate scenes the change touches at every gated size, a few more at five key sizes, picked from the diff (about 14 minutes in all), plus the line checks when effects or customers changed (issues 3702, 4271). It prints what it left out; the nightly and pre-live full check covers that. Task threads run the quick set, and UI, effects and customer-motion PRs run `--screens` and note it on the PR (vault check). It stops on uncommitted or untracked files. When only documents differ from main (`docs/`, `library/`, `.claude/`, root `*.md`: `.github/scripts/docs-paths.sh`) it checks the library links and passes in seconds; CI then skips the game checks and the merge starts no dev publish. On a cloud thread Selene uses the API list main's last check kept; if that fails it says Selene was skipped, and a lint error can still go red on GitHub. Hot shared files (`Remotes.luau`, the toast and HUD modules in `src/client/UI/`): a feature PR adds its own lines there, any other change to them gets its own small PR, and when two open PRs touch one, merge main into the second right before arming. Reason: a red check emails the owner.

## Known traps
- **200 local variables per function,** and a file's top level counts as one. Many `local X = require(...)` lines stop compiling ("Out of local registers"). Group requires in a table or require inside functions.
- **Run StyLua from `games/clean-a-cat` with `--respect-ignores`,** never from the root, or it reformats the vendored files in `src/server/Vendor/`.
- **CI's luau-lsp is the judge.** Annotate values read from tables before comparing with nil; type an if-expression's result before looping over it.
- **A green PR stuck "blocked"** with checks "expected" has a cancelled newest run. Turn auto-merge off and on.
- **Stacked PRs:** GitHub does not retarget a PR whose base merged unless the base branch is deleted. Retarget to main by hand.
- **Never reset a branch to main while its PR is open;** armed auto-merge could merge the wrong change. The push guard (`tools/githooks/pre-push`, installed by `prepush.sh`) refuses force pushes and pushes to main without `OWNER_GO_AHEAD="<Derek's words>"`; never use `--no-verify`.
- **After a merge, start again with `bash games/clean-a-cat/tools/newbranch.sh`.** It moves your branch to the newest main with no reset or force.
- More traps per role are in each role's library file.
