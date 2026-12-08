# Clean a Cat library: start here

Working library for the Roblox game Clean a Cat. The game itself is `derekburnz/Clean-a-Cat` (source of truth; its `CLAUDE.md` loads in every thread and holds the studio rules). This repo tells a thread what to read, which tools and skills to use and which checks to pass for its kind of work. Public repo: no secrets, player names, user ids or money numbers.

## How work runs (since 2026-12-08)
- **Task threads:** one short fresh thread per small issue. The coordinator starts it with a brief (`_templates/task-brief.md`). It reads this file, then one area folder, does the issue, gets it merged and ends.
- **Lasting threads:** Review-QA (`areas/review-qa/`) and Sync-Agent (`areas/sync/`). The coordinator replaces each with a fresh one about once a day; a fresh one starts cold from its folder's `CONTEXT.md` and `status.md`.
- **Never two threads in the same area or files at once.** No cap on the number of threads.

## Read in this order, and nothing else
1. This file.
2. `_shared/rules.md`: rules every thread follows (owner, GitHub, prepush, switches, publish).
3. Your area's `CONTEXT.md` from the table below. It names the skills and extra files for each kind of work in that area; read only the ones your issue needs.

Paths written `game:<path>` are in `derekburnz/Clean-a-Cat`; skills are that repo's `.claude/skills/<name>/SKILL.md`; every other path is in this repo.

## Route by the issue's label

| Issue label or ask | Area folder | Thread |
|---|---|---|
| `gameplay` (server, remotes, saves, Config, world placement in code) | [areas/gameplay](areas/gameplay/CONTEXT.md) | task |
| `ui` (HUD, screens, menus, buttons, UI wiring) | [areas/ui](areas/ui/CONTEXT.md) | task |
| `design` (specs, numbers, economy, tutorial flow, decisions) | [areas/design](areas/design/CONTEXT.md) | task |
| `tools` (CI, publish, switches, Open Cloud, uploads workflow) | [areas/tools](areas/tools/CONTEXT.md) | task |
| `model`, `store-art` pictures (Blender, areas, icons, store pictures) | [areas/model](areas/model/CONTEXT.md) | task |
| `vfx`, `animation`, `sound` (effects, motion, audio, video cuts) | [areas/motion-fx](areas/motion-fx/CONTEXT.md) | task |
| Growth: stats, funnels, store copy, go-live list, research, social video | [areas/growth](areas/growth/CONTEXT.md) | task |
| `qa`, reviewing a PR, test plans, image gate | [areas/review-qa](areas/review-qa/CONTEXT.md) | lasting |
| Studio on Derek's PC, library and memory sync | [areas/sync](areas/sync/CONTEXT.md) | lasting |
| Coordinator: writing issues, starting threads, daily resets | [coordinator](coordinator/CONTEXT.md) | coordinator |

An issue that spans areas goes to its first pipeline step (design, then build, then review, then QA). No thread signs off its own work.

## Where things live

| Folder | What it holds |
|---|---|
| `_shared/` | rules every thread reads, Derek's ways, ids and secret names |
| `_templates/` | the task brief, the issue body, the lasting thread status file |
| `areas/<area>/` | `CONTEXT.md` (the contract) plus that area's tools, references and past deliverables |
| `coordinator/` | the coordinator guide, new project setup, game references |
| `memory/` | word for word copy of project memory and instructions (Sync-Agent keeps it) |
| `_tools/links.py` | `python3 -I _tools/links.py` checks every link here resolves |
| `library/MOVED.md` | old role-folder paths and where they went |

## Status
Work state lives on GitHub (issues, PRs, checks), not here. The two lasting threads keep one `status.md` each. A lasting lesson for an area goes in that area's `CONTEXT.md` under Known traps, in a small library PR.
