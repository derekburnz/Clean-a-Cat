# Tools and methods: which one for which work

The one lookup for tools, as `skills.md` is for skills. The triager names the tool in an issue's Steps or Read first; a thread that is about to write a script, check or workflow looks here first and uses or extends what exists. Each row says when to use it; how to run it is in the script's own header or the guide named. `python3 -I library/_tools/tools.py` (run by `prepush.sh`) fails when a script or workflow has no row here.

Paths: `tools/` means `games/clean-a-cat/tools/`, `wf` means `.github/workflows/`. Dispatch a workflow as `rules.md` section 3 says; which area may dispatch what is in each area's `CONTEXT.md`. Live targets as `rules.md` section 5 says (frozen since 2026-12-24 until his word); restarts only on his own fresh words.

## Every thread

| Tool | Use when | Guide |
|---|---|---|
| `tools/claim.sh` | Before any work on an issue | `rules.md` section 2 |
| `tools/prepush.sh` | Before every push (`--screens` for UI, effects, customer motion; `--full` for nightly and live) | `CLAUDE.md`, `rules.md` section 4 |
| `tools/newbranch.sh` | Starting again on your branch after your PR merged | `CLAUDE.md` Known traps |
| `games/clean-a-cat/check.sh`, `check.ps1` | The gate with the pinned Rokit tools (prepush runs it) | `CLAUDE.md` rule 6 |
| `tools/githooks/pre-push`, `.claude/hooks/hard-rules.sh` | Nothing to run: they refuse force pushes, pushes to main and other hard rule breaks | `CLAUDE.md` Known traps |
| `library/_tools/links.py`, `skills.py`, `tools.py` | A library change: links resolve, every skill and every tool is routed (prepush runs all three) | `library/CLAUDE.md` |
| `library/_tools/readcost.py`, `library/_tools/paths.py` | The tidy pass, or after moving or deleting library files: what a fresh thread reads per area in KB, and backticked repo paths in the guides that no longer exist (report only; read a hit before changing it) | their headers, `docs/reviews/2026-12-23-icm-architect.md` |
| `library/_tools/vault.py` | Which vault checks fit an issue; Review-QA's nightly vault update | `library/vault/README.md` |
| `library/_tools/chatwords.py` | Reading what Derek himself wrote in the coordinator chat over days (the repeat pass, an asks audit): keeps only his lines from the chat pages the session saved to files, so a day costs 2 to 3 KB, not 50 KB a page | skill `repeat-pass` step 1, its header |
| `library/_tools/media.sh` | Getting a library folder's videos or big pictures back | `library/_shared/media.md` |
| `library/_tools/pc-inbox.sh` | A file on Derek's PC (a video draft, takes, captures) must reach the shared folder: the PC session runs `send`, a cloud thread runs `get` into `work/<issue>-<name>/`. Up to 1.9 GB; the release is public, so private files are read with the device folder tools instead (issue 3670) | its header, `library/_shared/media.md` |

## Cloud checks (`tools/cloudcheck/`, Node only, no Studio)

| Tool | Use when | Guide |
|---|---|---|
| `uigate.mjs`, `uigate-checks.mjs` | Any UI change: one scene at every gated size in seconds, the whole gate before a UI PR. New window: new scene file | `tools/cloudcheck/README.md`, ui `CONTEXT.md` |
| `uigate-window-allow.txt` (UI gate `loadsin`, `emptyspace`) | A window builds in view (rows, words or pictures arrive after its first frame, or its pictures were not preloaded before it opened) or keeps a blank band taller than a row. Gated in dev's switch state; a known case or a window that grows in on purpose gets a line with its reason here, taken out when the fix lands (issue 3594) | `tools/cloudcheck/README.md`, vault `window-loads-in-view`, `window-empty-space` |
| `uigate-pick.mjs` | The quick screen check (`prepush.sh --screens`, issue 3702): the UI gate scenes a change reaches, picked from its diff (scene files, switch keys, UI modules, names on the changed lines): changed scene files and the strongest picks up to 8 at all 18 gated sizes, the rest (16 in all) and a smoke set at five key sizes; prints what it left out; `--dry` lists them and why. Each new finding is rebuilt alone before it fails | its header, `rules.md` section 4 |
| `uigate-switch-test.mjs` | You changed how gate scenes set switches | its header |
| `run-tests.mjs` | Unit tests (`npm test`, `--filter` for one spec) | cloudcheck README, skill `roblox-testing` |
| `analyze.mjs` | Strict type check without Rokit; catches the 200 local limit | cloudcheck README |
| `linecheck.mjs`, `linechecks.mjs` | Customer line, walk or figure changes | cloudcheck README, motion-fx `CONTEXT.md` |
| `mapcheck.mjs` | A plot, street or stand moved: everything still walkable | cloudcheck README |
| `ringcheck.mjs`, `ringcheck.luau`, `ringcheck-known.txt` | A town station, its ring, its switch or a window it opens changed: walks onto and off every ring with the real WalkUpController (before and after the free pet claim) and presses every stand prompt; fails when a window does not open or does not close, or (ringBack) a stepped-back ring reaches the tan road. Runs on every PR and in prepush (issue 3593) | cloudcheck README, vault `station-ring-broken` |
| `joincheck.mjs`, `joincheck.luau`, `joincheck-known.txt` | Runs by itself in `prepush.sh` and the pull request check (issue 4241): starts every client controller as `Main.client` does with dev's switches, taps nothing, lets four minutes pass as a new and as a returning player, and fails when a window is open ("no menu opens by itself"). By hand after changing what a controller does at start or on a timer: `node joincheck.mjs` (`--verbose` lists controllers that could not start in the cloud, `--on key,key` adds a switch, `--selftest`). It does not see cards that are not windows, or what the server sends at a join. A window that may open by itself gets a line with its reason in `joincheck-known.txt` |
| `uigate-wordsonly-test.mjs` | Runs by itself in `prepush.sh` and the pull request check (issue 4242): tests the UI gate's `wordsonly` rule on made-up buttons. The rule lists, as a warning in every gate report, each button that shows words and no picture inside it or beside it on its card; read that list when you build or review a window (`node uigate.mjs --sizes phonedev --scene <Name>`, then `grep wordsonly` in the report) |
| `uigate-wordsonly-allow.txt` (UI gate `wordsonly`) | A button shows words and no picture, and may stay that way for a reason: its picture is drawn in code, it is a price on a card that carries the picture, or its fix has an issue. One line each, `where "words" # reason` (issue 4263); a new words-only button gets a picture first, a line here only with a reason Review-QA accepts | `tools/cloudcheck/README.md`, vault `text-only-for-kids` |
| `leakcheck.mjs`, `leakcheck.luau` | A window, the HUD or a shared UI helper changed how it opens, closes or redraws, or a menu is said to get slower the longer the game runs: the real UI does one thing over and over (Pets, Index, Build, Shop, Quests, Cat Hotel, the HUD's faces) and the check fails when instances, connections, waiting threads or endless tweens keep growing, naming the game line that made them. It also holds a build cap (issue 4273): the most instances one open or redraw of each window may build, today's number and a tenth more; a window over it fails with `OVER`, its number and its cap. Raise a cap (the last value of its case in `leakcheck.luau`) only for something players get for it, with the reason on the PR; lower it when a window gets cheaper. A new window gets a line in a `windows` list there. `--scenes '<pattern>'` does the same for any gate scene, without caps. Runs on every PR and in prepush (`--quick`, about 2 minutes), 20 rounds and the self test in the full set (issue 4031) | cloudcheck README, ui `CONTEXT.md` Known traps |
| `scenecheck.mjs`, `scenecheck.luau` | A build, its model or place, the spa's walls, ceiling or decor, or the finish scene or Spa Level camera changed: the game's own camera code picks the shot of every build finish and Spa Level scene (two spas, six or twelve sides, phone, desktop and tablet) and the check fails a camera inside something, a screen filled by something near, a build out of sight or a build left with no scene. `--detail` shows where each camera went. Runs on every PR and in prepush (issue 3944) | cloudcheck README, vault `camera-in-walls` |
| `buildercheck.mjs`, `buildercheck.luau` | The builder, his rounds, his walk home, a finish scene's use of him or the server's draw of the spa changed: plays a build with the game's own BuilderRounds and BuilderPuff (the spa drawn again mid-build with the builder's Model before his parts, a finish scene holding his copy, a scene that never gives it back, a second build ending, a build begun far away) and counts the builders a player sees frame by frame; fails on two, or none while a build runs. With the Second Builder pass it wants a builder at each of two builds and never more than two (issue 4050). About 2 minutes. Runs in the full set, and in `prepush.sh --screens` when the builder's files changed (issue 4016) | cloudcheck README |
| `finishcheck.mjs`, `finishcheck.luau` | A finish scene (BuildScene, BuildMoment, GainPop), the builder it borrows or when it may play changed: plays the first build's finish from the server's BuildFinished to the last frame with the game's own code and fails when no scene plays, no builder hammers, nothing drops in or lights up, no pill shows, or the tub, camera or scene folder are not as before afterwards (issue 4142). `--selftest` turns finishShow off. | `cd games/clean-a-cat/tools/cloudcheck && node finishcheck.mjs` (about 50 s; `--verbose` for the counts) |
| `rojo-tree.mjs`, `switch-list.mjs` | Helpers the checks import (project tree, switch list) | their headers |
| `library/areas/review-qa/tools/navcrawl/navcrawl.mjs` | A UI or navigation QA pass: taps every button in dev's switch state and prints every way into each window | its header, review-qa `CONTEXT.md` |
| `library/areas/gameplay/tools/` | `lsp.sh` CI's luau-lsp on a worktree, `addflag.py` new switch and go-live files, `shot.js` gate SVG to PNG, `board-updates.sh` | gameplay `CONTEXT.md` |

## CI and repo upkeep (run by themselves)

| Tool | What it does |
|---|---|
| `check.yml` | The gate on every PR and main push; by hand with `commit` for the full set a live publish needs (`full-watch.yml` starts that by itself; a pass also counts for a later commit that changes only documents) |
| `nightly.yml`, `tools/opencloud/boot-check.sh` | Nightly full check and a real server boot of dev with no player |
| `automerge.yml` | Fallback merge on the `automerge` label; quick documents path; upload gate PRs |
| `publish-watch.yml` | Restarts a dev publish that a merge failed to start |
| `full-watch.yml` | Keeps a full check pass ready for live (issue 4248): after every check run on main it starts the full set on main's newest green commit when its files have no pass, one full run at a time. Off: repo variable `ROLLING_FULL_CHECK=false`. The nightly full check and this one wait for each other in `check.yml`'s queue `check-full` (issue 4329); a run you start by hand does not, so never start a second full run beside it |
| `tools/full-pass.sh` | Before every live push: prints the newest commit of main that has a full check pass and what it leaves out. Publish that commit now; do not start a 90 minute run for the tip |
| `tools/opencloud/versions.sh` (list `tools/opencloud/dev-only-switches.txt`) | After every live push, and whenever Derek asks if the versions match: one line to paste that says whether dev, live and the Studio copy hold the same game files, live's place version, what live still lacks and the switches that differ (issue 4247). Read only, about a minute (`--last-compare` is faster). The Studio part reads the last note left with `--record-studio <sha>` and says how old it is, so it works with the PC off |
| `claims.yml`, `issue-labels.yml`, `repo-labels.yml` | Double claim flags, area and simple labels from the forms, label list (`.github/scripts/labels-check.py`, in `prepush.sh` and the pull request check, fails a label GitHub would refuse) |
| `vault-issue.yml`, `vault-nightly.yml` | Vault checks commented on each new issue; nightly vault report |
| `skills-refresh.yml` | Monthly: copied skills behind their upstream, as one `tools` issue |
| `tools/vault-checks.sh` (allow list `tools/vault-checks-allow.txt`) | Runs by itself in `prepush.sh` and the pull request check: fails a change with a scratch file, a vendored change, a cut-off code file, a switch with no go-live line or code-map line, a key added to the closed lists, a new UI file with no gate scene, an added line shaped like a key, user id, profile link or email address, a new remote one side never names, a new function nobody calls, a gate scene that calls `:Fire()` on a button signal, and (pull request check only, `--body FILE`) a UI or effects change whose body has no `prepush --screens` line (issue 4236); a `clean` function under `src/shared` that gains a key, and the same top-level `local function` twice in one file (issue 4249). By hand: `--selftest`, or `BASE HEAD` to check any two commits |
| `tools/check-inputs.sh`, `tools/automerge-test.sh`, `tools/publish-watch-test.sh`, `tools/full-watch-test.sh`, `tools/check-parts-test.sh`, `tools/check-sizes-test.sh`, `tools/event-names-check.sh`, `tools/live-save-fixture.sh` | Parts of the gate: pass markers, tests of the merge and check rules, the 95 event name budget, the live save reader for SaveCompat. Run one by hand only when you change what it tests |

## Open Cloud jobs (`tools/opencloud/`, each run through its workflow)

| Workflow and script | Use when | Who |
|---|---|---|
| `publish.yml`, `publish.sh`, `whats-new.sh` | Dev publish by hand when the chain stalled; live only on his word while the freeze holds (`rules.md` section 5), with `commit` and `owner_go_ahead` | tools, gameplay |
| `flags.yml`, `flags.sh`, `switch-list.sh` | `show` and `compare` (read only, any thread) before trusting a dev or Studio test; `set`, `new-on` | tools, gameplay |
| `upload-asset.yml`, `upload-asset.sh` | Pictures and sounds to Roblox, group owned, after the image gate PR merged | review-qa |
| `asset-permissions.yml`, `asset-permissions.sh` | A picture or sound that does not load on dev or live | tools, review-qa |
| `archive-asset.yml`, `archive-asset.sh` | A replaced upload should leave the inventory | tools |
| `store-setup.yml`, `store-setup.py` | Passes, products, server size, page art; sale prices always with `only`: a `sale-prices` run with confirm yes and no `only` is refused by the script (issue 4243; `--selftest` proves it, in `prepush.sh` and the pull request check) | tools |
| `badges.yml`, `badges.sh` | Missing badges or their ids | tools |
| `events.yml`, `events.sh`; `codes.yml`, `codes.sh`; `board.yml`, `board.sh` | Timed events, store codes, the street board, with no publish | tools, growth asks |
| `feedback.yml`, `feedback.sh` | Reading what players sent (read only; notes stay out of public logs). Read every day by the coordinator: skill `routine-upkeep` section 6 | growth, coordinator |
| `health.yml`, `health.py` | Is live healthy, from any thread with the PC off: crashes, memory, frame rate, server crashes, which place versions have players on them, whether each funnel arrives and where most players stop. Read only, by hand, `target` and `days`; the log is public, so it says ok, look, bad or no data yet and never a number (`--selftest`, in `prepush.sh` and the pull request check). Numbers are read in Creator Hub | any |
| `watch.yml`, `figure-watch.sh` | What dev counted about split customers | motion-fx, tools |
| `notify-key.yml`, `notify-key.py` | Which key holds which scope; the notification key | tools |
| `restart-servers.yml`, `restart-servers.sh`, `restart-countdown.sh` | Only on Derek's own words | tools |
| `run-luau.sh` | Running a Luau file in a real Roblox server of a dev place version (boot check, smoke) | tools |

## Area tool folders

| Folder | Use when |
|---|---|
| `assets/clean-a-cat/blender/` (`build_all.py`, `gates.py`, `rbx_zfight.py`, `rbx_bowfit.py`, `rbx_render.py`, `flat_gate.py`) | Every model build: the five checks in model `CONTEXT.md` |
| `library/areas/model/tools/` | `grounded.py` (nothing floating), `zfstrict.py` (every flicker pair with any uncovered spot, no minimum: run from the blender folder on a changed model; report only, issues 3760, 3766), `accessory_fit.py`, `carrier_fit.py`, `placed_check.py`, `qa_pairs.py`, `manifest_row.py`; the rest are one-off sheets to copy from |
| `library/areas/review-qa/tools/` | `pr_qa.sh` on every model PR |
| `library/areas/motion-fx/tools/`, `library/areas/motion-fx/video-tools/` | Look sheets with no Studio; cutting store and social video (ffmpeg). The page video with music lined up to the picture and sound effects: skill `page-video`. The store page upload as a gameplay preview Roblox accepts, and its format check before Derek uploads: `video-tools/page-video/gameplay-take.md`, `finish_gameplay.sh`, `check_take.sh` (issue 3567) |
| `library/areas/growth/story-kit/` | The animated story video engine |
| `library/areas/growth/videos/engine/` | A simple animated, story or moving words video filmed from a web page on a cloud thread: `shoot5.js` films a scene frame by frame, `voice5.py` voices a script with Kokoro, `mix3.py` mixes voice, music and sounds, `export4.py` makes the models from the game's Blender scripts. Each video's script and post text sit beside it in `library/areas/growth/videos/` (issue 4116) |
| `library/areas/ui/tools/` | `town_map.py`, the town map picture |
| `library/areas/sync/studio-tools/` | `qaWalk.luau`: the only way to move the character in a Studio check |

## Methods with no script

| Method | Use when | Guide |
|---|---|---|
| Blender in a cloud thread (`pip install bpy`) | Any model or picture work; no Blender app needed | model `CONTEXT.md`, skill `blender-core` |
| Read an Instagram reel the cloud cannot fetch | Growth research on a reel. Cloud fetch is blocked: Derek's PC Chrome (`mcp__claude-in-chrome__*`) reads the caption as page text, then a paused video is seeked in steps and drawn into a canvas grid, one screenshot per grid. Chrome not connected: the desktop app's own browser (`mcp__remote-devices__Claude_Browser__*`), signed out, also for picture posts. Never log in or tap like or follow | `library/areas/growth/research.md` section 5 |
| Read a YouTube video the cloud cannot fetch | Growth research on a video. Any thread on the PC opens it signed out in the desktop app's browser pane (`mcp__Claude_Browser__*`) and reads the transcript panel; otherwise send Sync-Agent the link. Full text stays on the PC (`Downloads\roblox\research\`), notes in our own words go to `transcripts-<date>/` | `library/areas/growth/research.md` section 5 |
| Count YouTube Shorts by the hundred, signed out | A growth study of what similar videos that blow up do. From a thread linked to the PC, the desktop app's browser pane fetches each channel's `/shorts` page by script and reads title, views and first frame of every short; no video is played and nothing is installed | `library/areas/growth/playbooks/similar-content-study.md` |
| HyperFrames (HeyGen, Apache 2.0): HTML to MP4 for text overlays and captions on social reel drafts | Trial only, needs Derek's OK to install anything. Set `HYPERFRAMES_NO_TELEMETRY=1` and `DO_NOT_TRACK=1` first. Not for gameplay cuts (use `library/areas/motion-fx/video-tools/`) or the store page video | `library/areas/growth/transcripts/2026-12-20/theopenstack-six-repos-notes.md` (verdict) |
| Derek's signed-in Chrome (Creator Hub, Roblox web) | Store text, events, settings a cloud thread cannot reach; only for the job he named | `rules.md` section 1, growth `CONTEXT.md` |
| Studio device emulator on the PC | A look check at a real Studio phone or tablet size; only through Sync-Agent, only when Derek allows Studio | `library/areas/review-qa/device-tester.md`, `library/areas/sync/studio-pc.md` |
| Studio sizes in the cloud gate | Seeing what Studio's iPhone 14 (749 x 388) or A06 (705 x 338) shows with no Studio: a local size in `uigate-checks.mjs`, never pushed | ui `CONTEXT.md` Known traps |
| Asset Library and Cat Cafe first | Before making a new model, UI piece or sound | `library/areas/model/asset-library-reuse.md`, `rules.md` section 8 |
| Shared folder `work/<issue>-<name>/` | Every deliverable picture, video or private file | `library/coordinator/shared-folder-CLAUDE.md` |
| Decisions page | A choice only Derek can make that needs pictures; one page, kept by design threads | design `CONTEXT.md` |
| AI pictures on Derek's plan (Google Flow, Nano Banana) | A concept, reference or social picture from a prompt. PC only; spends Derek's Flow plan credits, never API billing or an API key. Shipped game art still goes through the image gate | Derek's private repo `gemini-connector` (MCP `gemini-connector`, PC script in Downloads tools); Derek signs in himself |
| Keep a window built (CatPass `passKeep`, issue 3601) | A window that lags or fills in on open: build its rows while it is shut a few a frame, give each row a key of everything it shows, keep built rows between opens and build again only rows whose key changed; measure a room-filling size once per screen size, not on every open. Gate scene checks the same instances are still there after an open. A window of a few cards: `EventBoothWindow` `part` keeps each card by key (`boothKeep`, issue 3897). Check such a scene at a size without "dev" in its name: dev sizes pin every switch on | `src/shared/CatPassKeepRules.luau`, `src/client/UI/CatPassWindow.luau` (`keepTrack`, `prebuild`), `tools/cloudcheck/uigate-scenes/PassKeep.luau` |
| Check a reel hook, script timing and an Instagram caption by hand | Before a short video or post draft goes to Derek: three hooks in different shapes, 5 to 12 words with something concrete; no beat over 4 seconds; the caption hook whole inside 125 characters, five tags at most, one ask. After it posts: views against our own usual, hold at 3 seconds, shares per reach (issue 4104) | `library/areas/growth/playbooks/instagram-posts.md` |
| Check a finished short video by hand | After the cut exists and before a draft goes to Derek: a still sheet before any full render, every beat an action, word sizes, sounds only on payoffs, loudness measured, a picked cover, the file decodes, no hidden characters in the caption (issue 4113) | `library/areas/growth/playbooks/video-edit-checks.md` |
| Measure another video's edit with ffmpeg | A video given as a model, saved as a file: cuts per second (`scdet`), frame sheets, the sound read from a spectrogram picture (a cloud thread cannot hear), zoom sizes, then ours beside theirs on one sheet. Format only, never their art, sound or words (issue 4113) | `library/areas/growth/playbooks/video-edit-checks.md` section 8 |
| Find a skill we do not have (skill `find-skills`) | No row in `skills.md` fits the work, or the same hand method keeps being redone. Web search limited to skills.sh, its leaderboard and skill pages by web fetch, then the real `SKILL.md` on GitHub. Never `npx skills`, never an install: the find goes in the end report and a `tools` issue reads and copies it (issue 4072) | `.claude/skills/find-skills/SKILL.md` |
| Buffer | Scheduling a social post Derek approved | `library/areas/growth/playbooks/buffer-posting.md` |

A new script or workflow gets a row here in the PR that adds it; a one-off sheet in an area `tools/` folder needs none. A method learned once (a site that needs another route, a trick that saved a Studio run) goes here and in its area guide, not only in project memory.
