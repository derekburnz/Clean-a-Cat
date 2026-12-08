# Where old library paths went

## The library repo merged into the game repo (2026-12-08, issue 2084)

`derekburnz/Clean-a-Cat-Library` was merged into `derekburnz/Clean-a-Cat` and then deleted. Its text history is kept here (git log -- library/).

| Old (library repo) | New (game repo) |
|---|---|
| `AGENTS.md`, `CLAUDE.md` | `AGENTS.md` in the repo root (CLAUDE.md there already loads it) |
| `README.md`, `library/MOVED.md` | `library/README.md`, `library/MOVED.md` |
| `_shared/`, `_templates/`, `_tools/`, `areas/`, `coordinator/`, `memory/` | the same under `library/` |
| `game:<path>` in library text | `<path>` (one repo now) |
| videos, other games' reference pictures, files over 2 MB | release `library-media`, one zip per folder (`library/MEDIA.md`) |
| `HANDOFF.md`, `.github/workflows/delete-old-branches-once.yml`, `LICENSE` | dropped (pointer, one-time job, same license as the game repo) |

## Role folders to areas (library rework, 2026-12-08)

The seven role threads were replaced by one task thread per issue. Start at `AGENTS.md` in the root of `derekburnz/Clean-a-Cat`. Old links from the game repo or memory land here (new paths as they are after the merge above):

| Old path | New path |
|---|---|
| `HANDOFF.md`, `library/Roster.md`, `library/Coordinator/Coordinator.md` | `AGENTS.md` (repo root), `library/coordinator/CONTEXT.md` (models per area), `library/coordinator/new-project.md` |
| `library/Working-Rules.md`, `library/Coordinator/owner-preferences.md` | `library/_shared/rules.md`, `library/_shared/owner.md` |
| `library/Coordinator/references/`, `shared-folder-CLAUDE.md` | `library/coordinator/` |
| `library/Gameplay-Engineer/` | `library/areas/gameplay/` (UI-Engineer mode is `library/areas/ui/`, Tools-Agent mode is `library/areas/tools/`) |
| `library/Gameplay-Engineer/Tools-Agent/secrets-and-ids.md` | `library/_shared/ids-and-secrets.md` |
| `library/Design-Agent/` | `library/areas/design/` (Tutorial-Agent is `library/areas/design/tutorial.md`) |
| `library/Model-Agent/` | `library/areas/model/` |
| `library/Motion-FX-Agent/` | `library/areas/motion-fx/` (VFX, Animation, Sound helpers are `vfx.md`, `animation.md`, `sound.md`) |
| `library/Growth-Agent/` | `library/areas/growth/` (Monetization, Research, Social-Video helpers are `monetization.md`, `research.md`, `social-video.md`) |
| `library/Review-QA-Agent/` | `library/areas/review-qa/` (handoff is `status.md`; Review-Agent folded into `CONTEXT.md`) |
| `library/Sync-Agent/` | `library/areas/sync/` (handoff is `status.md`, studio-session-handoff is `studio-pc.md`) |

Old role files and handoffs were removed; their lasting rules and traps are in each area's `CONTEXT.md`, and git history keeps the originals.

## Shared project folder (2026-12-08, issue 2102)

The shared folder `/mnt/project-files/` was reorganized by purpose. See `library/coordinator/shared-folder-CLAUDE.md`. Old names in the memory copies under `library/memory/` mean the folders below.

| Old shared-folder path | New path |
|---|---|
| `<Role>-Agent/` or `<area>/` role files, handoffs, dated notes, studio reports, patches | `archive/<area>/` (same inner path) |
| `Design-Agent/decisions-needed/` | `decisions/` (`index.html`, `answers/`) |
| `Coordinator/references/` | `references/` |
| `Design-Agent/playtest-notes-<date>/` | `inbox/playtest-notes-<date>/` |
| issue folders such as `Design-Agent/build-nudge-1744/`, `Model-Agent/cats-1887/` | `work/<issue>-<name>/` (`work/1744-build-nudge/`, `work/1887-cats/`) |
| `Model-Agent/store-art/`, `Growth-Agent/store-page-uploads/`, `Model-Agent/group-brand-2026-11-30/`, `Growth-Agent/group-brand-2026-11-30/` | `work/store-art/`, `work/store-page-uploads/`, `work/group-brand/model/`, `work/group-brand/growth/` |
| `Motion-FX-Agent/page-video-*` | `work/1798-page-video/` (`final/`, `drafts-*`, `takes-*`) |
| `Motion-FX-Agent/video-tools/`, `Growth-Agent/story-kit/`, `*/tools/`, `Sync-Agent/studio-tools/` | `tools/video/`, `tools/story-kit/`, `tools/<area>/`, `tools/studio/` |
| `Growth-Agent/playbooks/`, `Design-Agent/specs-2026-12-08/` | `notes/growth-playbooks/`, `notes/specs-2026-12-08/` |
| `review-qa/upload-ids-*.txt`, `Review-QA-Agent/upload-ids-*` | `archive/review-qa/upload-ids-*.txt` |
