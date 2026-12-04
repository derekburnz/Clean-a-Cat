# Clean a Cat studio rules

Game name: **Clean a Cat**. Game slug used in paths: `clean-a-cat`. Code names and asset names start with `CleanACat`.
Repo: `derekburnz/Clean-a-Cat`. This repo is the source of truth for the game. Work on a branch, open a pull request and let CI run the check gate. Once Review-QA has passed a pull request, any thread may turn on GitHub auto-merge (merge commit; the owner's standing OK, 2026-12-03) and it merges itself when the required check passes. Merges to main publish to the dev copy of the game from GitHub Actions; live gets a build only on the owner's word (skill `merge-and-publish`).

These rules load in every Claude session that opens this repo. Each rule has its reason, so you can use judgment when a case is not covered.

## Read first, in this order
New Claude project or a thread starting cold: first read `HANDOFF.md` and `README.md` in derekburnz/Clean-a-Cat-Library. They hold the project instructions, the memory copy, every role's file and handoff, and what waits on the owner.
1. `docs/design/clean-a-cat/gdd.md` (the one-page design; owned by Design-Agent).
2. `docs/decisions.md` (what has been decided and why). Append, never rewrite.
3. The skill for your task in `.claude/skills/<name>/SKILL.md`.
4. `docs/setup-guide.md` when a tool is missing on the PC.

## Where things live
| What | Path | Owner thread |
|---|---|---|
| Luau code (Rojo synced) | `games/clean-a-cat/src/{server,client,shared}` | Gameplay-Engineer (UI-Engineer helper for `src/client/UI/`) |
| Rojo project, tool configs, check gate | `games/clean-a-cat/` | Gameplay-Engineer |
| CI, Open Cloud publish, live switches | `.github/`, `games/clean-a-cat/tools/opencloud/` | Gameplay-Engineer |
| Tool versions | `rokit.toml` (repo root) | Gameplay-Engineer |
| Design docs | `docs/design/clean-a-cat/` | Design-Agent |
| Style guide | `docs/art/style-guide.md` | Model-Agent |
| Concept screenshots, UI mockups | `docs/concepts/clean-a-cat/`, `assets/clean-a-cat/ui/` | Model-Agent (UI mockups: Design-Agent) |
| 3D sources and exports | `assets/clean-a-cat/blender/`, `assets/clean-a-cat/exports/` | Model-Agent |
| Rojo-synced model files | `assets/clean-a-cat/rbx/` (becomes `ReplicatedStorage.Assets`) | Model-Agent |
| Animation and VFX code (client only) | `games/clean-a-cat/src/client/Effects/` | Motion-FX-Agent |
| Animation sources, VFX textures | `assets/clean-a-cat/anim/`, `assets/clean-a-cat/vfx/` | Motion-FX-Agent |
| Client audio code, audio files and license log | `games/clean-a-cat/src/client/Audio/`, `assets/clean-a-cat/audio/`, `docs/audio/` | Motion-FX-Agent |
| Code reviews | `docs/reviews/<date>-<topic>.md` | Review-QA-Agent |
| Playtest reports and tickets | `docs/playtests/<date>.md` | Review-QA-Agent |
| Research, analytics plan, store page, launch plan | `docs/growth/` | Growth-Agent |
| Decisions, devlog, setup guide | `docs/decisions.md`, `docs/devlog.md`, `docs/setup-guide.md` | Coordinator (decisions.md: Design-Agent) |

Threads, models and owners: `library/Roster.md` in the library repo. The files in `.claude/agents/` are helper roles that a thread may spin up; each belongs to the thread that owns its folders above (design to Design-Agent, engineer and UI to Gameplay-Engineer, review and QA to Review-QA-Agent, effects and sound to Motion-FX-Agent, assets to Model-Agent, growth to Growth-Agent). Sync-Agent owns nothing here. Create a folder when its first file arrives. Write only inside the folders your thread owns. If you need a change elsewhere, open an issue for the owner or write a note in `docs/decisions.md` under "Proposed". Reason: two agents editing one file is the main source of merge conflicts and lost work.

## Rules
1. **Back up first.** Commit before any agent session. Agents work in a dev copy of the place, never the published one. Reason: an agent mistake in the live place reaches players at once.
2. **Code lives in files.** Scripts are edited under `src/` and synced by Rojo. Never edit a Rojo-managed script inside Studio; Rojo overwrites it. Studio tools are for the world, non-script instances, playtests, console output and screenshots.
3. **Server authority.** The client asks and the server decides. Validate every remote argument and rate-limit every remote (skill `remote-security-checklist`). Reason: a player can run any code on their own device.
4. **Pipeline per feature:** design spec, engineer build, reviewer check, QA playtest. No agent signs off its own work. Reason: an author misses their own mistakes.
5. **Small steps.** One feature per branch and pull request, each with a test plan. Small fixes in the same area may share one pull request with a list of what changed; a new feature still gets its own pull request and switch. Reason: a small change is easy to review and easy to roll back.
6. **Done means the gate passes:** `cd games/clean-a-cat` then `./check.ps1` (Windows) or `./check.sh`. It runs `rojo sourcemap`, `luau-lsp analyze`, `selene` and `stylua --check`. Then a playtest with no new console errors.
7. **Creator Store assets** are inspected for scripts before use (skill `roblox-creator-store-security-audit`). Reason: free models are the usual way a backdoor gets into a game.
8. **Original IP only.** Mechanics can be inspired by other games; names, characters, art and audio are ours.
9. **Paid random items** follow `monetization-policy` every time: odds always shown before purchase. It also applies when the random thing is bought with a currency that Robux can buy.
10. **Young audience by default.** No dark patterns, filter user text and match content to the maturity label the game declares.
11. **Usage budget.** Fable for design, architecture and hard bugs; Opus for building; Sonnet or Haiku for chores.
12. **Decisions** go in `docs/decisions.md` with date and reason. Append, never rewrite. An entry that adds a workflow, script or rule ends with `Template: yes` or `Template: no`.
13. **Secrets** (Open Cloud keys, tokens) stay in environment variables or GitHub secrets, never in the repo, in chat or in memory. If this repo is public, nothing private goes in it: no player names, user ids or sales numbers.
14. **Explain Roblox concepts** the first time they come up. The owner may know other fields well and still be new to Luau and Studio.
15. **Issues and claims.** Every open request is a GitHub issue (the "Task" form) with an area label from `.github/labels.json` (`ui`, `animation`, `gameplay`, `model`, `sound`, `vfx`, `store-art`, `tools`, `qa`, `design`, plus `needs-owner` when it waits on the owner). Pick your next job from those issues. To take one, first search open pull requests for its number (an issue with no claim label can still have a pull request), then add the `claim` label and comment who is on it. Claim with `bash games/clean-a-cat/tools/claim.sh <issue number> <your thread name>`: it checks open pull requests and existing claims first, then adds the claim label and comment. The pull request that finishes it says "Closes" plus the issue number. Open a "Claim work" issue before work that takes more than one pull request or touches shared files (the design document, the save service `Services/DataService.luau` and `src/shared/SaveSchema.luau`, and shared modules in `src/shared/` such as `Remotes.luau` or a later `Config`). Reason: this is how several threads, or two Claude projects sharing this repo, avoid building the same thing twice.
16. **Live switches.** A new feature ships behind a switch in `src/shared/LiveFlags.luau`, off by default. Its pull request merges and publishes while off. On dev, the switch goes on by itself when its publish lands: the publish run's last job turns on every new switch and lists them in its summary, so read that to confirm. A switch that must stay off in dev (a tool, parked work, half a feature) gets a line with the reason in `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt` in the same pull request. On live, it goes on only when the owner says so. The off switch stays for instant rollback. Every change to the tutorial or the first session ships this way with no exception. Reason: a bad first minute loses players before anyone can react, and a switch flips in a minute while a fix takes a publish.
17. **Publishing and restarts.** Merges to main publish by themselves to the dev copy (Clean-a-Cat-Dev) when the repo variable `AUTO_PUBLISH` is true, never to live. Live is promoted only after the owner has tested on dev and says so in their own words: run `publish.yml` with target `live`, `commit` set to the full sha the owner tested (each dev run's summary shows it) and `owner_go_ahead` set to his words. A live publish, live switch change or live restart with no `owner_go_ahead` stops red before it does anything. Switches and restarts are set per experience the same way, dev by default. A publish reaches new servers only. Never restart servers unless the owner says so in their own words. Reason: the owner checks every change before players see it, and a restart disconnects every player.
18. **Uploads are group owned** when a Roblox group owns the game. An image, sound or animation uploaded under a personal account does not load in a group-owned game, and placeholder art can hide the failure for days. After any upload, check the asset loads on dev, then again in the live game after promotion.

## Luau quick facts (for anyone new to Roblox)
- A **place** is one level or world file. An **experience** (also called a universe) is the published game that holds places. We work in a dev copy of the place.
- **Server scripts** run on Roblox's server (`ServerScriptService`), **client scripts** on each player's device (`StarterPlayerScripts`), and **ModuleScripts** are libraries either side can `require`. `ReplicatedStorage` is visible to both; `ServerStorage` only to the server.
- **RemoteEvents and RemoteFunctions** are how client and server talk. An exploiter can fire any remote with any arguments, so the server validates everything.
- **Rojo** maps folders on disk to that instance tree using `default.project.json`.
- **DataStores** are Roblox's saved key and value storage. Saves and the live switches live there.
- **Open Cloud** is Roblox's web API. GitHub Actions uses it, with a key held as a GitHub secret, to publish the place and flip switches.

## Naming
Files: `PascalCase.luau`. Server entry points end in `.server.luau`, client ones in `.client.luau`. Instances in Studio: `PascalCase`. Assets: `CleanACat_<Category>_<Name>` (see `asset-pipeline`). Placeholder parts: `PH_<Thing>`.

## Before every push
Run `bash games/clean-a-cat/tools/prepush.sh` and push only when it ends with "Pre-push check passed". It merges the newest main into your branch, then runs exactly what GitHub runs (check.sh with the rokit.toml tool versions, which it fetches on a cloud thread, plus the cloudcheck types, tests and UI gate). It stops on uncommitted or untracked files, because GitHub tests the commit. On a cloud thread Selene cannot fetch Roblox's API list itself, so the script downloads the copy main's last check run kept; only when that fails is Selene skipped (it says so), and then a lint error can still go red on GitHub. Push straight after it passes. Hot shared files (`src/shared/LiveFlags.luau`, `src/shared/Remotes.luau`, the toast and HUD modules under `src/client/UI/`): a feature pull request still adds its own switch or remote lines there (rule 16), but any other change to one of them goes in a small pull request of its own, and when two open pull requests touch the same one, merge main into the second (prepush.sh does) right before it is armed. Reason: a red check run emails the owner, and on 2026-11-26 every one came from a push that skipped a local step or was tested against an old main.

## Known traps
- **Luau allows 200 local variables per function,** and a file's top level counts as one function. A big module with many `local X = require(...)` lines stops compiling with "Out of local registers". Group requires into one table or require inside the function that uses them.
- **Run StyLua from `games/clean-a-cat`** with `--respect-ignores`, never from the repo root. Otherwise it reformats vendored files under `src/server/Vendor/`, which must stay exactly as shipped.
- **CI's luau-lsp is the judge.** A looser local checker can pass code that CI fails. Annotate values read from tables before comparing them with nil, and type the result of an if-expression before looping over it.
- **A green pull request stuck "blocked"** with required checks "expected" usually has a cancelled run as its newest. Turn auto-merge off and on again to start a fresh run.
- **Two pull requests that both add a switch** edit the same lists in `LiveFlags.luau`. Merge main into the second one before it is armed.
- **Stacked pull requests:** GitHub does not retarget a pull request whose base branch merged unless that branch is deleted. Retarget it to main by hand before it auto-merges.
- **Never reset a branch to main while its pull request is open.** A force push replaces the head of the open pull request, and armed auto-merge could merge the wrong change. The push guard (`tools/githooks/pre-push`, installed by `prepush.sh`) refuses a force push and a push to main unless Derek's own words are on the command as `OWNER_GO_AHEAD="..."`; never push with `--no-verify`.
- **Start new work after a merge with `bash games/clean-a-cat/tools/newbranch.sh`.** It moves your branch to the newest main, here and on GitHub, with no reset and no force. It also stops a cloud thread's stop check from counting main's commits as "unpushed".
- More traps per role are in each agent's library file.
