# Clean a Cat project re-setup plan (2026-11-28)

Built from derekburnz/Clean-a-Cat-Library at main bc48596 (last commit 2026-11-27 2:34 PM ET): `library/Setup/`, each `library/<Thread>/<Thread Name>.md` and handoff, `memory/`, plus the game repo's `.claude/skills/`. Nothing was written to any repo. Note: there is no top level `Setup/` folder; the setup lives in `library/Setup/`.

## 1. Project instructions (set exactly this text)

File: `Setup-2026-11-28/project-instructions.txt`. It is a byte for byte copy of `memory/project-instructions.md` (identical to `library/Coordinator/project-instructions.md`). Paste it whole into Project settings.

One known gap inside it, kept word for word on purpose: the Roblox line still says `universe [UNIVERSE ID, once created], place [PLACE ID, once created] ... group id [GROUP ID]`. The real values are in memory (universe 10778773655, place 79301459457383, group 107520049, plus the dev copy universe 10778775478 place 111265803618777 from the Sync handoff). Optional: Derek may OK filling them in; if so, Sync-Agent then copies the new text back to the library.

## 2. Project memory (word for word)

Folder: `Setup-2026-11-28/memory/`, ready to drop into the project memory folder as is.
- `MEMORY.md` = byte copy of library `memory/project-memory.md` (the index).
- 53 topic files = byte copies of every other file in library `memory/` (README.md, project-instructions.md and project-memory.md left out). All already carry their frontmatter.
- Every copy was checked with `cmp` against the library: no differences.

Found while checking (not changed, since copies stay word for word):
- `derek-nov27-last-round.md` is not linked from the index. Recommend the coordinator adds one line for it after applying, then Sync-Agent copies the index back.
- The index line "Threads running: the eight role threads were remade by Derek 2026-11-26" and `threads-roster-2026-11-26.md` will be stale once the new threads start. Recommend one new line after the threads start (by name, never ids).
- Memory says the GitHub login 2573351 is NOT a collaborator on the repos (Derek 2026-11-23): skip assigning or requesting its review on PRs, even where a default asks for it.

## 3. Threads to create

Derek's top rule 1 is no new threads without his own words, so this list waits for his OK. Every thread name is exact (folder `library/<Thread>/`, file `<Thread Name>.md`, hyphens become spaces). Models come from `library/Setup/2-threads-and-models.md`; Derek is on Ultra, so no downgrades.

| Thread | Model and effort | Read after its md (handoff) | Skills (from its md) | Helper modes and repo agent types | Tools |
|---|---|---|---|---|---|
| Coordinator (project chat, exists) | Opus 5.5 medium | `library/Coordinator/handoff-2026-11-27.md`, then `library/Setup/1-coordinator-guide.md`, `2-threads-and-models.md`, `owner-preferences.md`, `scheduled-tasks.md` | none to run; knows `merge-and-publish`, `gdd-onepager`, `playtest-report` for routing | none | GitHub MCP (issues), thread messaging, idle check trigger every 20 min while work is open |
| Gameplay-Engineer | Opus 5.5 high (Fable 5.2 for hard bugs) | `handoff-2026-11-27.md` (older 11-26 ones are history; parked patches `wip-*.patch`) | luau-conventions, remote-security-checklist, merge-and-publish, roblox-dev-skill, roblox-testing, roblox-gui, ui-review, roblox-release-operations, roblox-doctor | UI-Engineer, Tools-Agent; agent types luau-engineer, ui-designer | git, GitHub MCP, gate (`check.sh`, `prepush.sh`), only thread that dispatches publish, flags, restart, upload workflows |
| Design-Agent | Opus 5.5 medium (Fable 5.2 high for hard calls) | `handoff.md` (items marked UNCONFIRMED need a check) | gdd-onepager, monetization-policy, ui-review, concept-visuals, roblox-gui, roblox-ui, roblox-ui-genre-studs, roblox-policy-compliance, merge-and-publish, luau-conventions | Tutorial-Agent; agent types game-designer, ui-designer | git, GitHub MCP, Python PIL, HTML plus Playwright for mockups |
| Review-QA-Agent | Opus 5.5 medium (high for saves, purchases, first security review) | `handoff-2026-11-27.md`, `image-gate.md`, `unpublished-queue.md` | remote-security-checklist, luau-conventions, monetization-policy, ui-review, playtest-report, merge-and-publish, roblox-testing, roblox-mobile-playtest, roblox-creator-store-security-audit, roblox-policy-compliance, studio-test-movement | Review-Agent, QA-Planner, Device-Tester; agent types luau-reviewer, qa-playtester | GitHub MCP (review, auto-merge), `tools/pr_qa.sh` and `run_qa.py` (pip bpy) for model PRs |
| Motion-FX-Agent | Opus 5.5 medium | `handoff-2026-11-27.md` (open issue 1137 helper wash contact) | animation-vfx, audio-pipeline, roblox-characters-animation, roblox-audio, find-resources, blender-to-roblox, roblox-mobile-playtest, luau-conventions | VFX-Agent, Animation-Engineer, Sound-Agent; agent types vfx-animator, sound-designer | git, GitHub MCP, `video-tools/` in its library folder |
| Model-Agent | Opus 5.5 high | `handoff-2026-11-27.md`, `asset-library-reuse.md`, `image-gate-audit.md` | asset-pipeline, concept-visuals, blender-core, blender-asset-qa, blender-game-optimization, blender-export-pipelines, blender-retopology-uv, blender-to-roblox, find-resources, roblox-creator-store-security-audit, roblox-publishing-discovery | none; agent type asset-artist | `pip install bpy==5.2.4` plus numpy and pillow, Python generators in `assets/clean-a-cat/blender/`, Roblox-Asset-Library first |
| Growth-Agent | Sonnet 5.5 (Opus 5.5 for big reads) | `handoff.md`, `benchmark-sheet.md` | roblox-publishing-discovery, roblox-release-operations, roblox-policy-compliance, monetization-policy, devlog | Research-Agent, Monetization-Agent, Social-Video-Agent; agent type growth-analyst | GitHub MCP, web fetch and WebSearch, Claude in Chrome only on Derek's word (icecloak account, memory `chrome-icecloak-account`) |
| Sync-Agent | Sonnet 5.5 | `handoff.md`, `studio-session-handoff.md`, `followup-run-queue-2026-11-24.md`, `library/Setup/4-library-and-sync.md`, `5-secrets-and-ids.md` | roblox-doctor, roblox-mobile-playtest, playtest-report, roblox-dev-skill, studio-test-movement (helper `studio-tools/qaWalk`, `qaWalk-v3.luau`) | none | Remote Control on DESKTOP-DFOGFG7 (`start_remote_control`, clone `C:\Users\Derek\Downloads\games\Clean-a-Cat`), library git push, the only Studio driver |
| Planning-Agent (optional) | Fable 5.2 high (Derek's word) | `handoff.md`, `plan-page-howto.md`, memory `planning-status` | gdd-onepager, monetization-policy, roblox-policy-compliance, roblox-publishing-discovery | Idea-Research | plan page artifact upkeep |

Planning closed on 2026-11-25, but Derek had Planning-Agent remade on 2026-11-26 to keep his plan page current. Recommend starting it only if he still wants the plan page kept up.

Recommended start order: Gameplay-Engineer, Design-Agent, Review-QA-Agent (spec, build, review), then Sync-Agent (first job below), then Motion-FX-Agent and Model-Agent (both have open issues 1137, 1138 and the idle animations), then Growth-Agent, then Planning-Agent if wanted.

## 4. Start prompts (paste one per thread; replace the bracketed parts from the table)

Coordinator (send in the project chat or keep as its own note):
> You are the Coordinator of the Clean a Cat project. Read first, in order, in derekburnz/Clean-a-Cat-Library: `library/Coordinator/Coordinator.md` (your skill file), `library/Coordinator/handoff-2026-11-27.md`, `library/Setup/1-coordinator-guide.md`, `library/Setup/2-threads-and-models.md`, `library/Setup/3-working-rules.md`, `library/Setup/owner-preferences.md` and `library/Setup/scheduled-tasks.md`, then project memory and the game repo's `CLAUDE.md` (derekburnz/Clean-a-Cat). Model Opus 5.5 medium. Route with the table in your file; never start a thread without Derek's own words; record threads in memory by name, never by id. Recreate the idle check from `scheduled-tasks.md` while issues or PRs are open.

Role threads (same brief for each, from `library/Setup/remake-threads-2026-11-26.md`):
> You are **[Thread-Name]** in the Clean a Cat project. Model: [model and effort]; set it with /model and /effort if it differs. Read first, in order, in the library repo derekburnz/Clean-a-Cat-Library: `library/[Thread-Name]/[Thread Name].md` (your skill file), then [handoff files], then `library/Setup/3-working-rules.md`, then the game repo's `CLAUDE.md` (derekburnz/Clean-a-Cat). Project memory is also in the library at `memory/project-memory.md` with topic files beside it. Your skills are in the game repo `.claude/skills/`: [skills]; read the one for each task before starting it. Helper modes: [helpers]; spin up the matching repo agent type ([agent types]) when a task fits. Tools: [tools]. GitHub MCP tools come and go between turns; load them through tool search when missing. Your shared folder is `/mnt/project-files/[Thread-Name]/`; deliverables go there and Sync-Agent copies them to the library. Check open `claim` issues and open PRs on derekburnz/Clean-a-Cat before starting, then take the top open item in your handoff. Keep your `[Thread Name].md` current and push it before any reset. Never store thread ids anywhere.

Extra lines for Sync-Agent's prompt:
> First job: copy each role's `<Thread Name>.md` and newest handoff from `library/<Thread>/` into `/mnt/project-files/<Thread>/` (the shared folder is empty after the reset; the library is 941 MB, so copy only context files and what a thread asks for). Then restart the Studio session with `start_remote_control` on DESKTOP-DFOGFG7 and work section C of your handoff in order.

## 5. After Derek confirms
1. Coordinator sets the instructions (section 1) and drops `memory/` (section 2) into project memory.
2. Coordinator starts the threads Derek names with the prompts above.
3. Sync-Agent copies the shared folder seeds and, once memory is set, checks `memory/` in the library still matches word for word.
4. Not recreated automatically: scheduled tasks (only the idle check is recurring; no one-shot benchmark reads are pending).
