# Where the old role folders went (library rework, 2026-12-08)

The seven role threads were replaced by one task thread per issue. Start at `AGENTS.md` in the repo root. Old links from the game repo or memory land here:

| Old path | New path |
|---|---|
| `HANDOFF.md`, `library/Roster.md`, `library/Coordinator/Coordinator.md` | `AGENTS.md`, `coordinator/CONTEXT.md` (models per area), `coordinator/new-project.md` |
| `library/Working-Rules.md`, `library/Coordinator/owner-preferences.md` | `_shared/rules.md`, `_shared/owner.md` |
| `library/Coordinator/references/`, `shared-folder-CLAUDE.md` | `coordinator/` |
| `library/Gameplay-Engineer/` | `areas/gameplay/` (UI-Engineer mode is `areas/ui/`, Tools-Agent mode is `areas/tools/`) |
| `library/Gameplay-Engineer/Tools-Agent/secrets-and-ids.md` | `_shared/ids-and-secrets.md` |
| `library/Design-Agent/` | `areas/design/` (Tutorial-Agent is `areas/design/tutorial.md`) |
| `library/Model-Agent/` | `areas/model/` |
| `library/Motion-FX-Agent/` | `areas/motion-fx/` (VFX, Animation, Sound helpers are `vfx.md`, `animation.md`, `sound.md`) |
| `library/Growth-Agent/` | `areas/growth/` (Monetization, Research, Social-Video helpers are `monetization.md`, `research.md`, `social-video.md`) |
| `library/Review-QA-Agent/` | `areas/review-qa/` (handoff is `status.md`; Review-Agent folded into `CONTEXT.md`) |
| `library/Sync-Agent/` | `areas/sync/` (handoff is `status.md`, studio-session-handoff is `studio-pc.md`) |

Old role files and handoffs were removed; their lasting rules and traps are in each area's `CONTEXT.md`, and git history keeps the originals.
