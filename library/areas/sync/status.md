# Sync-Agent status (2026-12-20, fresh Sync-Agent)

## 2026-12-20 (fresh Sync-Agent)
- Derek 2026-12-20 9:08 AM ET: "stop doing tasks inside sync". Real work (store video, Studio takes) gets its own task thread; Sync files issues, copies memory, places only.
- Open issues checked against `_templates/issue.md` and fixed (3666, 3670, 3671, 3672, 3675). 3671 is now the store video reshoot of r14 in true 1080p; Derek's "good version" is byte for byte `work/1798-page-video/current/clean-a-cat-page-video-r14-notitle.mp4`.
- Memory copy synced to `library/memory/` (PR 3678).

## 2026-12-17 (fresh Sync-Agent)
- Derek 2026-12-17 4:58 PM ET: always keep at least one open Sync-Agent and one open Review-QA thread; this thread stays open when idle (never resolves itself).
- Memory copy synced to `library/memory/` (all topic files added 2026-12-15 to 2026-12-17, the new instructions lines on routine upkeep, tools lookups and the preferences vault).

## 2026-12-13 (fresh Sync-Agent)
- 2026-12-13/14: page video takes r9 to r13 shot on the PC (files stay in `Downloads\roblox\video\2026-12-13-r8\` and `2026-12-14\`; the chat upload from the PC never reached the shared folder, and this thread's folder tools were refused, so the video thread reads them from the PC). One take is waiting in `studio-queue.md`.
- Filed: 3060 to 3062, 3072, 3073, 3075, 3077, 3078, 3084, 3087 (closed, notes in work/3087-video-notes/), 3088 to 3090, 3093 to 3095. Last 5 live badges made 2026-12-14 00:26 UTC (PR 3099).
- Memory copy synced to `library/memory/` (topic split of 2026-12-11 plus pages added since): PR 3057.
- Dev checked: publish run for main ba490ee built and uploaded (jobs checked, not skipped).
- Live badges: last 5 can be made after 2026-12-14 00:20 UTC (7:20 PM ET Dec 13); coordinator told to start a thread if the badge thread has not.
- When out of work: send the coordinator one short report, then end idle (never blocked). New asks arrive by coordinator message.

## 2026-12-09 night (fresh Sync-Agent)
- Triage list sent to the coordinator: unowned PRs 2594, 2591, 2558, 2508 need Review-QA; 2637 waits to 12-12; 2487 may be covered by PR 2517.
- Closed 2559 (townGifts merged) and 2459 (look check done).
- Memory copy: added `later.md` (PR 2665).
- 1798 re-record running on the PC since 23:40 UTC on b7ef303 (spa look PRs merged).
- 2146 badges closed on Derek's call; the rest is a note in `library/memory/later.md`.

## 2026-12-09 evening
- Triage list sent to the coordinator; threads started for 2651, 2464+2465, 2561, 2603, 2653 (new tools issue: UI gate small phone dev job time limit).
- 2379 closed (all devices already on). 2146: 5 of 10 dev badges made, the rest come from the next daily badges run. 2058: private servers on in live at 10 Robux a month, status commented; plot check and go-live line left.
- 1798 re-record queued in `studio-queue.md`.
- Memory copy synced to `library/memory/` (adds `creator-hub-settings.md`).

Derek is moving to one fresh thread per issue (2026-12-08). This thread is closing. A fresh Sync-Agent starts cold from `CONTEXT.md` beside this file, then this file.

## State
- Shared folder move done 2026-12-08: old role folders renamed to area folders (`gameplay/`, `design/`, `model/`, `motion-fx/`, `growth/`, `review-qa/`, `sync/`, `coordinator/`), file lists checked, `CLAUDE.md` already matches `library/coordinator/shared-folder-CLAUDE.md`.
- PC session: one Remote Control session on DESKTOP-DFOGFG7, using the "Downloads" folder row from list_devices. Studio is closed. Nothing is running.
- Trials ended 2026-12-15 (issue 3133): the DevForum MCP and the `rbx-studio` Studio MCP were removed; see `library/areas/gameplay/tool-trials-1803.md`. Leftover PC files to delete are listed in `studio-pc.md`.
- Store page video (1798): takes recorded on build 77bec4d, in `library/areas/motion-fx/page-video-takes-2026-12-08/` and the shared folder. Motion-FX is cutting them. Derek watches before any upload.
- Growth funnel notes: `library/areas/growth/transcripts/2026-12-08/`.
- Findings filed as launch-blockers: 2063 (dark tub cats), 2064 (pop-ups cover play), 2065 (1 or 2 star washes), 2069 (room tub keeps its old look).

## Open
- 1450 go-live dry run: a timed 10 minute run on a fresh save at 667x375 in the published dev game, after the launch-blocker fixes are on dev. It needs Derek to press Allow for screen control. The steps are in Clean-a-Cat `docs/growth/go-live-checklist.md` step 0.7.
- Roblox-Game-Template follow-up (from 1542): port the newer LiveFlags layout, switches that turn on in dev by themselves, the hold file, nightly and whats-new.
- townRing stays on the dev hold until Sync has looked at the ring in Studio (Review-QA's condition, `library/areas/review-qa/status.md`).
