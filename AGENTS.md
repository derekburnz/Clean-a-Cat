# Clean a Cat: start here

This repo (`derekburnz/Clean-a-Cat`) holds the game and, under `library/`, the working library: what a thread reads, which tools and skills it uses and which checks it passes for its kind of work. `CLAUDE.md` (the studio rules) loads in every thread by itself. Public repo: no secrets, player names, user ids or money numbers.

The old library repo `derekburnz/Clean-a-Cat-Library` is frozen since 2026-12-08: every library path is `library/...` here. The top of `library/` holds one page, `library/CLAUDE.md` (a short map), and folders (Derek, 2026-12-22, issue 4073).

## How work runs (since 2026-12-08)
- **Every piece of work starts as an issue** on this repo, research and library changes included (Derek, 2026-12-08): it tracks progress and shows where work got stuck. Shape: `library/_templates/issue.md`.
- **Routine upkeep needs no new issue** (Derek, 2026-12-17): a red nightly full check, a failing nightly dev check, the vault nightly update and the tidy pass are cleared straight away by a thread with skill `routine-upkeep`, which has the steps. A bot-filed tracking issue is closed by the fix's PR; nobody files one by hand.
- **Issues name exact files** (paths, keys, values) so a thread opens only those. An issue marked `Simple: yes` (a text, number, colour or one-file fix) runs on Sonnet 5.5.
- **Task threads:** one short fresh thread per small issue. The coordinator starts it with a brief (`library/_templates/task-brief.md`). It reads this file, then one area folder, does the issue, opens its PR ready for review, sends Review-QA one line with the PR number (none for a plain documents PR) and ends. It does not wait for checks, review or the merge: Review-QA reviews and arms auto-merge (Derek, 2026-12-08).
- **A task thread resolves itself** right after its end report (Derek, 2026-12-08: he should not have to resolve finished threads by hand). If Review-QA asks for changes it messages the thread, which reopens it; the thread fixes, pushes, reports and resolves again.
- **Messages are few** (Derek, 2026-12-08: thread chatter costs tokens). Mid-task, message the coordinator only when truly blocked, in one short line. Otherwise send one batched end report, once, as the thread reply (no second message to a sibling thread): the PR, the result in a line, any problems, and any decision Derek must make with your pick. Anything for Derek goes through the coordinator, never to him in a thread. No progress messages.
- **Never end a turn with planned work left** (Derek, 2026-12-08: going idle with work left must never happen). Do the next step in the same turn; while a PR waits for review, start the next piece of work. Stop only when truly blocked on Derek (tell the coordinator in one line) or when everything is done. Never sit in a blocked or waiting state otherwise: Review-QA and Sync-Agent go idle only when out of work; task threads resolve when done.
- **Screenshots and captures only when the issue is about looks** (UI, models, effects). Reading pictures costs tokens; a logic fix needs none.
- **Lasting threads:** Review-QA (`library/areas/review-qa/`) and Sync-Agent (`library/areas/sync/`). The coordinator replaces each with a fresh one about once a day; a fresh one starts cold from its folder's `CONTEXT.md` and `status.md`.
- **Never two threads in the same area or files at once.** No cap on the number of threads.

## Read in this order, and nothing else
1. This file.
2. `library/_shared/rules.md`: rules every thread follows (owner, GitHub, prepush, switches, publish).
3. Your area's `CONTEXT.md` from the table below. It names the skills, tools and extra files for each kind of work in that area.
4. The vault (`library/vault/`, issue 2897): the lines of [checks.md](library/vault/checks.md) for your kind of work, run before you open a PR, and the [preferences](library/vault/README.md#preferences) pages for your area (the table there says which: UI and look, menus and windows, the wash loop, world and town, models and art, game and store, tools and skills). These are Derek's calls and the issues that kept coming back; a miss is CHANGES NEEDED.
5. Exactly what the issue's `Read first` and `Look skills` fields name, and nothing more. If a field is empty or names a skill that does not exist, look it up in `library/_shared/skills.md` (every skill, what it is for, which areas use it, how it loads) and fix the issue body. When no skill there fits the work and one might do it better, skill `find-skills` looks for one outside (Derek, 2026-12-22): it never installs anything, you finish the task with what we have and name the find in your end report, and a `tools` issue reads and routes the found skill before any thread uses it.
6. Before you write a new script, check or workflow, or work around a site or app you cannot reach: `library/_shared/tools.md` (every tool, workflow and method, and when to use it). Use or extend what is there.

Every path is from this repo's root: library files start with `library/`, game files with `games/`, `docs/`, `assets/` or `.github/`. Skills are `.claude/skills/<name>/SKILL.md`. About 22 skills are listed to every thread; the rest are set to `name-only` in `.claude/settings.json` (`skillOverrides`): only their name is listed, and they load when a CONTEXT file or a person names them (`/name`). Some skills also load by themselves for the files you touch (`paths:` in their frontmatter). Videos and big pictures of the library are on a release, not in git: `library/_shared/media.md`. The cloud shared folder (pictures, videos, decisions page, references) is laid out in `library/coordinator/shared-folder-CLAUDE.md`.

## Route by the issue's label

| Issue label or ask | Area folder | Thread |
|---|---|---|
| `gameplay` (server, remotes, saves, Config, world placement in code) | [areas/gameplay](library/areas/gameplay/CONTEXT.md) | task |
| `ui` (HUD, screens, menus, buttons, UI wiring) | [areas/ui](library/areas/ui/CONTEXT.md) | task |
| `design` (specs, numbers, economy, tutorial flow, decisions) | [areas/design](library/areas/design/CONTEXT.md) | task |
| `tools` (CI, publish, switches, Open Cloud, uploads workflow) | [areas/tools](library/areas/tools/CONTEXT.md) | task |
| `model`, `store-art` pictures (Blender, areas, icons, store pictures) | [areas/model](library/areas/model/CONTEXT.md) | task |
| `vfx`, `animation`, `sound` (effects, motion, audio, video cuts) | [areas/motion-fx](library/areas/motion-fx/CONTEXT.md) | task |
| Growth: stats, funnels, store copy, go-live list, research, social video | [areas/growth](library/areas/growth/CONTEXT.md) | task |
| `qa`, reviewing a PR, test plans, image gate | [areas/review-qa](library/areas/review-qa/CONTEXT.md) | lasting |
| Studio on Derek's PC, library and memory sync | [areas/sync](library/areas/sync/CONTEXT.md) | lasting |
| Coordinator: writing issues, starting threads, daily resets | [coordinator](library/coordinator/CONTEXT.md) | coordinator |

An issue that spans areas goes to its first pipeline step (design, then build, then review, then QA). No thread signs off its own work.

**Look issues** (model, store-art, ui, vfx, animation, look design) carry a required `Look skills` field: the rule is `library/_shared/rules.md` section 8, the skills per kind of look are in `library/_shared/skills.md` (Look issues).

**Code map.** `library/_shared/code-map.md` lists the real files for each feature. The issue's Files field comes from it. A task thread that finds the issue's files were wrong corrects the map in its PR (one line, same PR). A new feature adds its line as a new file in `library/_shared/code-map/` (issue 2246), never an append.

**Closing issues.** Every PR body says `Closes #N` for the issue it finishes, so GitHub closes it on merge. A PR that finishes only part says `Part of #N` and leaves the rest written under Where it stands. Sync-Agent sweeps for open issues whose work has merged and closes them.

## Where things live

| Folder | What it holds |
|---|---|
| `library/_shared/` | rules every thread reads (`rules.md`), the skill lookup (`skills.md`), the tool and method lookup (`tools.md`), the code map, Derek's ways, ids and secret names |
| `library/vault/` | Derek's preferences and the recurring issues, each with a check ([home](library/vault/README.md)); plain markdown, browsable in Obsidian |
| `library/_templates/` | the task brief, the issue body, the lasting thread status file |
| `library/areas/<area>/` | `CONTEXT.md` (the contract) plus that area's tools, references and past deliverables |
| `library/coordinator/` | the coordinator guide, new project setup, game references |
| `library/memory/` | word for word copy of project memory and instructions (Sync-Agent keeps it) |
| `library/_tools/` | `python3 -I library/_tools/links.py . --skip docs games assets` checks every library link resolves; `python3 -I library/_tools/skills.py` checks every skill is routed in `skills.md` and every skill a guide names exists; `python3 -I library/_tools/tools.py` checks every tool script and workflow is routed in `tools.md` (`prepush.sh` runs both); `media.sh` gets a folder's videos back |
| `library/_shared/media.md` | the library videos and big pictures kept on the release `library-media` |
| `library/_shared/choices.md` | what is set up this way on purpose, one line each, so nobody "fixes" it |

## Status
Work state lives on GitHub (issues, PRs, checks), not here. The two lasting threads keep one `status.md` each. A lasting lesson for an area goes in that area's `CONTEXT.md` under Known traps, in a small library PR.

A **library PR** changes only documents (`library/`, `docs/`, `.claude/` skill text, root `*.md`; the list is `.github/scripts/docs-paths.sh`). Its checks pass in about a minute without running the game checks, and its merge starts no dev publish. Run `prepush.sh` (quick set only) before pushing all the same: when only documents differ from main it checks the library links and passes in seconds. **Quick documents path:** when every file is a plain document (a `.md` file under `docs/` or `library/`, a skill's `.md`, `README.md`; scripts there still go to Review-QA) and no path names a store page, price, odds or the go-live list, the PR merges by itself once its checks pass, with no label and no review (`.github/scripts/automerge.sh`; off switch: repo variable `DOCS_AUTOMERGE=false`). Open it ready for review from your `claude/` branch and end. A PR that also touches `.github/`, code, tools, `CLAUDE.md`, `AGENTS.md`, `.claude/` settings, hooks or agents, or any price, odds or store text goes to Review-QA. A tiny code fix (a few lines, one file, no price, odds, save or remote change) gets Review-QA's short review, ahead of bigger PRs.
