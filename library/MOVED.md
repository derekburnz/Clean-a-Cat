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
| `review-qa/upload-ids-*.txt`, `Review-QA-Agent/upload-ids-*`, `archive/review-qa/upload-ids-*.txt`, upload lists in `archive/model/` and `archive/gameplay/` | `notes/upload-ids/` (issue 2835) |

## Shared folder tidy (2026-12-10, issue 2835)

Loose files and area folders that crept back to the top level went to `work/<issue>-<name>/`:

| Old path | New path |
|---|---|
| top-level `round2-*`, `all-shots-*`, `customers-numbered.png` | `work/1798-page-video/current/` (newest round 2 under plain names) |
| top-level `cinematic-draft-*.mp4` | `work/1798-page-video/drafts-2026-12-10-round1/` |
| top-level `page-video-brief-2026-12-10.md` | `work/1798-page-video/brief-2026-12-10.md` |
| `review-qa/ui-nav-qa-2026-12-10/` | `work/2714-ui-nav-qa/` |
| `ui/<name>-<issue>/`, `model/<issue>/`, `store-art/<issue>/`, `gameplay/<issue>-*` | `work/<issue>-<name>/` |
| top-level HUD icon PNGs, `sheet.png`, `upload-list-2795.txt` | `work/2795-camera-sky-icons/` |

Superseded page video drafts (draft A to C, compare clips, recut 1, the first numbered reel, the older round 2 copies) were deleted.

## Library trim (2026-12-10, issue 2835)

Removed, git history keeps them: memory history files under `library/memory/` that the memory index no longer links (only current memory is copied now), and Studio reports from before 2026-12-08 under `library/areas/sync/studio-reports/`. `library/memory/motion-hooks.md` is now `library/areas/motion-fx/motion-hooks.md`; `library/memory/derek-playtest-notes.md` is now `library/areas/design/derek-playtest-notes.md`. The skill lookup is `library/_shared/skills.md`.

## Library structure cleanup (2026-12-20, issue 3672)

One-off issue deliverables moved under a `past-work/` folder in their area, so each area's top level holds its guides and standing references only. Media folders (`library/_tools/media-folders.txt`) stayed where they are, because the release zips are named by path.

| Old path | New path |
|---|---|
| `library/areas/model/<issue folder>/` (`cat-ideas-1770`, `cat-touchup-2378`, `feedback-stand-1766`, `glass-doors-2775`, `hotel-wing-2461`, `ideas-board-1767`, `leaderboards-play-3343`, `snow-crate-2672`, `town-circle-2173`, `town-map-1768`), `filthy-patches-3348.png` | `library/areas/model/past-work/<same name>` |
| `library/areas/gameplay/helper-row-2839.png`, `helper-row-paid-2848.png`, `play-board-3319.png`, `stands-aside-3307.png`, `itch-loops-3090.md` | `library/areas/gameplay/past-work/<same name>` |
| `library/areas/ui/board-tidy-3306.png`, `device-audit-2380.md` | `library/areas/ui/past-work/<same name>` |
| `library/areas/growth/transcripts-<date>/` | `library/areas/growth/transcripts/<date>/` |
