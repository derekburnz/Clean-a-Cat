# Sync-Agent status (2026-12-08, last update by the old role thread)

Derek is moving to one fresh thread per issue (2026-12-08). This thread is closing. A fresh Sync-Agent starts cold from `CONTEXT.md` beside this file, then this file.

## State
- PC session: one Remote Control session on DESKTOP-DFOGFG7, using the "Downloads" folder row from list_devices. Studio is closed. Nothing is running.
- Trials (keep or remove due 2026-12-15, tracked in `areas/gameplay/tool-trials-1803.md`):
  - DevForum MCP (game `.mcp.json`, PR 2033).
  - `rbx-studio` Studio MCP on the PC (issue 1781, closed; smoke check passed).
- Store page video (1798): takes recorded on build 77bec4d, in `areas/motion-fx/page-video-takes-2026-12-08/` and the shared folder. Motion-FX is cutting them. Derek watches before any upload.
- Growth funnel notes: `areas/growth/transcripts-2026-12-08/`.
- Findings filed as launch-blockers: 2063 (dark tub cats), 2064 (pop-ups cover play), 2065 (1 or 2 star washes), 2069 (room tub keeps its old look).

## Open
- 1450 go-live dry run: a timed 10 minute run on a fresh save at 667x375 in the published dev game, after the launch-blocker fixes are on dev. It needs Derek to press Allow for screen control. The steps are in Clean-a-Cat `docs/growth/go-live-checklist.md` step 0.7.
- Roblox-Game-Template follow-up (from 1542): port the newer LiveFlags layout, switches that turn on in dev by themselves, the hold file, nightly and whats-new.
- townRing stays on the dev hold until Sync has looked at the ring in Studio (Review-QA's condition, `areas/review-qa/status.md`).
- Shared folder move (library rework, 2026-12-08): copy each old role folder in `/mnt/project-files/` into its area folder (`Gameplay-Engineer/` to `gameplay/`, `Design-Agent/` to `design/`, `Model-Agent/` to `model/`, `Motion-FX-Agent/` to `motion-fx/`, `Growth-Agent/` to `growth/`, `Review-QA-Agent/` to `review-qa/`, `Sync-Agent/` to `sync/`, `Coordinator/` to `coordinator/`), only after the old role threads have ended. Re-read after writing (network mount), then remove the old folders and update `/mnt/project-files/CLAUDE.md` from `coordinator/shared-folder-CLAUDE.md`.
