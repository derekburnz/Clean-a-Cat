# Clean a Cat: start here

This page only routes: what to read, and which area folder an issue goes to. `CLAUDE.md` (the studio rules) loads in every thread by itself. How a thread works from claim to end report, messages, reviews and merging are in `library/_shared/rules.md`. Public repo: no secrets, player names, user ids or money numbers.

The old library repo `derekburnz/Clean-a-Cat-Library` is frozen since 2026-12-08: every library path is `library/...` here. The top of `library/` holds one page, `library/CLAUDE.md` (a short map), and folders (Derek, 2026-12-22, issue 4073).

**New Claude plan or project, and the old one has stopped?** Read [library/coordinator/handoff.md](library/coordinator/handoff.md) first: what is in flight, what goes live next, what to connect.

## Read in this order, and nothing else
1. This file.
2. `library/_shared/rules.md`: rules every thread follows (owner, a task thread's life, GitHub and merging, prepush, switches, publish).
3. Your area's `CONTEXT.md` from the table below. It names the skills, tools and extra files for each kind of work in that area.
4. The vault (`library/vault/`, issue 2897): the check lines for your area, printed by `python3 -I library/_tools/vault.py checks <area>` (add a second area when your change touches its files; do not open the whole of [checks.md](library/vault/checks.md), issue 4546), run before you open a PR, and the [preferences](library/vault/README.md#preferences) pages your area always reads plus the ones your issue names (the table there says which; issue 4078). These are Derek's calls and the issues that kept coming back; a miss is CHANGES NEEDED.
5. Exactly what the issue's `Read first` and `Look skills` fields name, and nothing more. If a field is empty or names a skill that does not exist, look it up in `library/_shared/skills.md` (every skill, what it is for, which areas use it, how it loads) and fix the issue body. When no skill there fits the work and one might do it better, skill `find-skills` looks for one outside (Derek, 2026-12-22): it never installs anything, you finish the task with what we have and name the find in your end report, and a `tools` issue reads and routes the found skill before any thread uses it.
6. Before you write a new script, check or workflow, or work around a site or app you cannot reach: `library/_shared/tools.md` (every tool, workflow and method, and when to use it). Use or extend what is there.

Every path is from this repo's root: library files start with `library/`, game files with `games/`, `docs/`, `assets/` or `.github/`. Skills are `.claude/skills/<name>/SKILL.md`. About 22 skills are listed to every thread; the rest are set to `name-only` in `.claude/settings.json` (`skillOverrides`): only their name is listed, and they load when a CONTEXT file or a person names them (`/name`). Call a skill and its first line names another repo (`Base directory for this skill: .../Cat-Cafe/...`)? Drop it and read ours at the path above: the Cat-Cafe repo has skills and helper roles (`.claude/agents/`) with the same names (issue 4546). Videos and big pictures of the library are on a release, not in git: `library/_shared/media.md`. The cloud shared folder (pictures, videos, decisions page, references) is laid out in `library/coordinator/shared-folder-CLAUDE.md`.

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

**Code map.** `library/_shared/code-map.md` lists the real files for each feature; the issue's Files field comes from it (how to correct or add a line: `rules.md` section 7).

**Where things live.** The map of `library/` is `library/CLAUDE.md`. Work state lives on GitHub (issues, PRs, checks), never in a page here.
