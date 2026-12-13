---
name: calls-process
description: Derek's calls on threads, issues first, no stalls, parallel work
---

- PROCESS (Derek 2026-12-08): Derek mentions work -> coordinator sends note to Sync-Agent -> Sync files full issue from template (type, simple/normal, area, files, skills, done checklist) and returns number -> coordinator starts a task thread on that issue (model per size). Never start a thread before its issue exists.
- RULE (Derek 2026-12-08 10:24 AM): threads never stop with work left. Coordinator checks list_threads for stalled threads (stopped/idle with planned work, failed) on EVERY wake and restarts them right away.
- Do not wait for Derek's permission. Go with your recommendation (2026-12-05).
- Never type his passwords or codes.
- 2026-12-08 7:16 AM ET NEW SETUP (replaces 7 role threads): one short task thread per small issue, reads library top level AGENTS.md then only its area folder, tools, skills (ICM style, ref github.com/RinDig/icm-architect). No thread cap; never two threads in same area/files. Review-QA and Sync-Agent stay, coordinator replaces each fresh about daily, same permissions. Switchover: all old threads finish, library reworked and synced to GitHub, then resolve ALL old threads (QA and Sync too) and start fresh QA and Sync. Project instructions updated.
- 2026-12-08 8:01 AM ET: Derek paused issue work until the new library architecture is done; only file issues from what he says. Old threads deleted by Derek. Wash notes filed as 2105 (hints) and 2106 (tool at pointer).
- 2026-12-08: task threads default Opus 5.5 medium (project default model set; pass effort medium on start_thread).
- NEXT after library merge into Clean-a-Cat (Derek 2026-12-08 8:18 AM, msg cmsg_012Wcs1UsGoT13CTXegMhimgAKFL5Y6RbLtje9ULEn5nUC): start a thread to audit the whole merged repo: cut old process, simplify, merge scattered docs into one place; rewrite all .md skills so each is findable per issue (threads read only skills for their issue, not a whole field); then coordinator updates project instructions to match.
- Derek approved (2026-12-08): for the cleanup pass add (1) test run of 2 or 3 small issues in different areas before full rollout, (2) issue template: area, files, done means, how to check, (3) handoff notes on the issue when unfinished, (4) area lock: mark issue in progress, (5) lean memory: only Derek's decisions and ids, rest in repo, (6) tidy pass every 3 days by one thread trimming outdated rules and notes (coordinator starts it).
- 2026-12-08: EVERYTHING starts as an issue first, research included. Clear issue templates are a top priority in the cleanup.
- 2026-12-09 5:15 AM: queue sat idle overnight with ~40 open issues; Derek: finish and clear all, never let the queue go idle again. On every wake, if open issues exist and areas are free, start the next threads (no waiting for a batch to settle).
- 2026-12-09 6:40 AM: Derek wants issues worked in parallel. Shared test files (e.g. uigate-scenes.luau) are NOT a reason to serialize; only same feature files. Each thread merges newest main before review.
- Browsers (2026-12-08): threads should use Derek's DESKTOP, which shows as "Browser 2 (Windows)"; Browser 1 is his laptop.
- Never assign or request review from GitHub login 2573351.
