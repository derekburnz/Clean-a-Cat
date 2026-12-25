# Clean a Cat library

The working library of the game repo `derekburnz/Clean-a-Cat`: what a thread reads, which tools and skills it uses and which checks it passes. Threads start at [AGENTS.md](../AGENTS.md) in the repo root, which routes each issue to one area folder here. This page is only the map.

**This folder's top level holds this page and folders, nothing else** (Derek, 2026-12-22, issue 4073). A new page goes in the folder for its subject.

| Folder | Holds |
|---|---|
| `_shared/` | what every thread may need: `rules.md`, `folders.md` (what is where, and which area owns it), `skills.md`, `tools.md`, `code-map.md`, `owner.md`, `ids-and-secrets.md`, `media.md` (videos and big pictures on the release), `choices.md` (set up this way on purpose), `moved.md` (where a moved or deleted page went) |
| `vault/` | Derek's preferences and the recurring issues with their checks ([home](vault/README.md)); `history/` has his exact words behind a rule |
| `areas/<area>/` | `CONTEXT.md` (the contract for that kind of work), `traps/` by kind of work where the area has them, its tools and references, `past-work/` for dated one-offs a page still links |
| `coordinator/` | the coordinator guide, new project setup, notes on other games |
| `_templates/` | the task brief, the issue body, the lasting thread status file, the `CONTEXT.md` shape |
| `_tools/` | the library checks (`links.py`, `skills.py`, `tools.py`, `vault.py`) and the media and PC inbox scripts |
| `memory/` | word for word copy of the Claude project's memory and instructions (Sync-Agent keeps it; never edit by hand) |

## Keeping it clean
- Public repo: never secrets, player names or ids, or money numbers. Pictures under 2 MB, no videos in git ([media.md](_shared/media.md)).
- A one-off deliverable (a sheet, a before and after picture, a run report) goes in the shared folder `work/<issue>-<name>/`, not here. It comes here only when a guide page links it, and it is deleted when nothing links it any more. Git history keeps every deleted file.
- A dated page (`<name>-<date>.md`) is a record: once its lasting lines are in a guide page, a playbook or the vault, delete it.
- A moved or deleted page gets a row in [moved.md](_shared/moved.md) in the same PR.
- Before deleting or moving a file, search the whole repo for its name (pages, scripts, workflows, skills), then run `python3 -I library/_tools/links.py . --skip docs games assets`, `python3 -I library/_tools/skills.py` and `python3 -I library/_tools/tools.py` from the repo root (`links.py` is from icm-architect, MIT).
