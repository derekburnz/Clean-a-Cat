---
name: how-we-work
description: Process rules and known traps for publishing, switches, review, Studio and pushes.
---

## Places
- Roblox ids: live universe 10778773655, place 79301459457383. Dev universe 10778775478, place 111265803618777. Group Creampuff Games 107520049. Uploads must be group owned.
- Models (library/Roster.md is the source, 2026-12-07): Gameplay-Engineer Fable 5.2 high; Design-Agent and Model-Agent Fable 5.2 medium; Review-QA-Agent and Coordinator Opus 5.5 medium; Growth-Agent, Sync-Agent and Motion-FX-Agent Sonnet 5.5.
- Library: rules at library/Working-Rules.md, roster at library/Roster.md, full memory history at memory/ (index memory/README.md).
- Open Cloud key is a GitHub secret. Auto-merge and auto-delete branches are on in all repos. Cloud threads cannot delete branches.

## Review
- Review-QA reviews code, tests, tools, .github, assets, CLAUDE.md, .claude settings, any price, odds or store text, and any switch-on.
- Any non-author thread may review a PR that is only docs (docs/**, README.md, skills .md) or only switch-off.
- A mixed PR goes to Review-QA. Any thread may arm auto-merge on a Review-QA-passed PR.
- Auto-mode refuses arming for a PR's own author and for a thread that did not open it, so Review-QA's own gate PRs (upload-allow.txt) need Derek to press merge (he did for 1829, 2026-12-06). On 2026-12-07 Derek asked for auto-merge without him; the classifier still refused (Undermining Oversight). No settings rule can fix it: cloud project threads ignore repo .claude/settings.json permission rules (Claude docs, claude-projects). Offered instead: a GitHub workflow (Gameplay builds, Review-QA reviews) that arms auto-merge on a green gate PR changing only upload-allow.txt, built only after Derek's own yes. Until then Derek taps auto-merge on gate PRs.
- upload-asset.yml runs one at a time and a dispatch queued behind a pending one is cancelled: dispatch batches one by one, waiting for each.
- Derek sometimes runs a separate console Claude session. Its PRs are drafts on branches like gameplay/<issue>-..., and its agents sign as our role names. Audit them: on 2026-12-06 PR 1858 had truncated files (LiveFlags.luau cut off). The owning thread takes each draft over or closes it.

## Pushing
- Before any push run games/clean-a-cat/tools/prepush.sh. It takes 12 to 25 minutes: run in background with a 40 minute timeout.
- A cloud thread's background run is stopped a few minutes after the thread's turn ends (seen 2026-12-07: prepush died at the UI gate). Keep working in the same turn until it finishes; do not end the turn and come back by reminder.
- Never pipe it into tail. Do: `prepush.sh > log 2>&1; grep -q "Pre-push check passed" log && git push`.

## Switches
- A new switch turns on in dev by itself on the next publish. Keep one off by adding it to tools/opencloud/dev-switch-hold.txt with a reason.
- Only Gameplay runs the flags workflow by hand. Others may run read-only show.
- Growth owns the go-live checklist. Send Growth each new switch key and line.
- Live switches go on only on Derek's word.

## Studio
- Studio runs only on the PC DESKTOP-DFOGFG7 via Sync-Agent Remote Control. Use its "Downloads" row from list_devices, never the laptop's default folder. PC work folder: C:\Users\Derek\Downloads\roblox\Clean-a-Cat (the games folder was renamed to roblox on 2026-12-05 by Derek's ask). PC must be on with the Claude app open.
- Studio open on the dev place makes the dev publish fail (HTTP 409). Close Studio, then Gameplay reruns publish.yml for dev. A green publish run may be a skipped one: check its jobs before saying a change is on dev.
- Studio reads its own switch store (CleanACat_Flags_dev). Compare with dev (flags show) before trusting a Studio test. If different, Gameplay runs new-on for studio. openingReplay is off in dev on purpose.
- Roblox web APIs are unreachable from cloud threads.
- Derek does most Studio playtesting himself to save usage (2026-12-07). Sync-Agent uses Studio only for placement and publishing work; send test checklists to Derek via the coordinator instead.

## Other rules
- Shared folder: each thread keeps files under <Thread>/. General or leftover files go under Coordinator/. No old handoff or setup files lying around (Derek 2026-12-05).
- Decisions page for Derek: https://claude.ai/artifact/37xmVNDth1US3evYr5Ej1m, owned by Design-Agent, template at Design-Agent/decisions-needed/index.html in the shared folder. His Save writes the answers into the page itself (the `state` JSON block): read the live page and keep that block's answers (copy to answers/<date>.json) before any republish. Never make a second page.
- Small same-area fixes may share a PR. Test switches stay off on dev.
- A thread has one branch, so one open PR at a time. Batch several features in one PR with one switch each (Review-QA accepts this, 2026-12-06). Build each in its own git worktree, merge them, then run prepush once.
- Never run prepush.sh in a worktree whose cloudcheck/node_modules is a symlink: its npm ci empties the target.
- Public repos and issues hold decisions only. Ad money figures and Derek's account status stay in the shared folder (Design-Agent/decisions-needed/answers/), never in docs, issue comments or the library (Review-QA, 2026-12-06).
- After a dev publish, tell Derek in one line to rejoin the dev game.
- Every new decision says "Template: yes or no" (does it belong in Roblox-Game-Template).
- Studio screen control still needs Derek to press Allow at the PC.
- New project setup order: memory and instructions, then the 7 threads with models from library/Roster.md, each reads its skills, resolve the starter thread, then tell Derek.
