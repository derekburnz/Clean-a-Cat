---
name: calls-process-2
description: Derek's calls on CI, usage cuts, Sync filing, look rule, notifications
---

- NEXT after merge (Derek 2026-12-08 8:23 AM): slim CI before production. Pre-push: quick checks only (style, tests). GitHub: one standard check per PR (not the split gates), under 3 minutes ideally. Slow UI/screen checks nightly on dev. Full set back on before live. Review-QA reviews stay. Needs an issue first.
- Setup research report (issue 2085): https://claude.ai/artifact/1KChmmZhVF8xDcaTnFDJMK. Feed into cleanup: skills 39 to about 20, issue forms Task/Bug/Research/Claim, path-triggered skills, pin and read outside skills.
- 2026-12-08: Sync-Agent files issues for the coordinator (coordinator cannot write GitHub). Studio work in batches; Studio testing only when Derek says. Approved after merge: quick review path for docs/tiny fixes, list upload job, auto restart of missing dev publish (all sent to merge thread).
- Usage cuts 2026-12-08: issues flagged simple start on claude-sonnet-5-5; threads don't wait on checks/review (open PR, report, close); screenshots only for look issues; coordinator batches and shortens posts; minimal thread messaging.
- Fable is back (2026-12-05). Models per area now in library coordinator/CONTEXT.md.
- Derek's notes: the coordinator files each as an issue and gives him the number (Design-Agent did this before 2026-12-08).
- 2026-12-07 6:33 PM ET, Derek going to sleep: keep finishing and clearing all issues overnight; if Gameplay-Engineer runs out of Fable, switch it to Opus and continue.
- 2026-12-08 3:44 PM: Derek kept Sync-Agent filing issues (threads never file their own; coordinator must route every ask to Sync first: Sync picks type, label, skills, files issue; then thread on that number). Quick things the coordinator answers in chat need no issue. Approved rules: quick pre-push only per task (full check nightly and before live), one finish report per thread, merge newest main right before review.
- LOOK RULE (Derek 2026-12-09 6:44 AM): every model, UI design or look issue must be clean, and its issue and thread instructions must point to the Blender skill package (the elect4eo Blender skills) plus any other modeling/UI skills and tools needed. Coordinator adds this to every such thread's instructions; the issue template and area CONTEXT files carry it too.
- Every Roblox event listing always gets its own event picture (Derek 2026-12-08).
- Notifications (Derek 2026-12-08): daily come-back notification after 1+ day away ("you've earned X"), reuse Cat-Cafe code; in-game ask to opt in to notifications only after tutorial done and 3+ min in (his exception to no-auto-open).
- 2026-12-16: Fable limit hit; Derek: Fable threads change to Opus 5.5 (project default now Opus 5.5). Messaging a Fable thread to switch did NOT work (they failed again): start a fresh Opus thread to take over and resolve the old one.
- ROUTINE UPKEEP, NO ISSUE (Derek 2026-12-17 9:26 AM ET, voice): red nightly full check, failing nightly dev check, vault nightly update and the 3 day tidy pass are cleared directly by a thread with skill `routine-upkeep` (repo .claude/skills/routine-upkeep, PR 3481): no new issue, no Sync filing, no oversight. Coordinator starts a thread when a bot issue ("Nightly full check failed on main", "Nightly dev check is failing", "Vault nightly update") is open with no PR on it. Bot issues stay as trackers; the fix PR closes them.
- Derek 2026-12-17 4:58 PM ET: always keep at least one open Review-QA and one open Sync-Agent thread. Never resolve the last of either; restart one at once if it closes.
- Derek 2026-12-17 6:50 PM ET: every issue and update must work on all devices and be QA checked; Review-QA sends back UI changes not checked at all gated sizes.
- Derek 2026-12-17 7:02 PM ET: he tests on LIVE now; push merged updates (and their switches) to live in rounds, not one push at the end.
- Derek 2026-12-21 4:00 PM ET: "switch everything to at least opus 5.6 or fable". 4:03 PM: "opus 5.6 is out". Project default for new threads is now claude-opus-5-6 (accepted by settings); the coordinator runs on Fable 5.2. Nothing below Opus 5.6 for any thread (replaces the per-area model table).
