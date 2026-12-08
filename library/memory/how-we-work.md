---
name: how-we-work
description: Process rules and known traps for publishing, switches, review, Studio and pushes.
---

## Places
- Roblox ids: live universe 10778773655, place 79301459457383. Dev universe 10778775478, place 111265803618777. Group Creampuff Games 107520049. Uploads must be group owned.
- Library (reworked 2026-12-08 for task threads, ICM style): entry AGENTS.md routes by issue label to areas/<area>/CONTEXT.md (gameplay, ui, design, tools, model, motion-fx, growth, review-qa, sync); rules _shared/rules.md; coordinator guide coordinator/CONTEXT.md (how to write small issues, start threads, daily QA/Sync reset, model per area); brief and issue templates in _templates/; old paths in library/MOVED.md; memory history at memory/. `python3 -I _tools/links.py` checks links.
- Models per area: coordinator/CONTEXT.md table is the one source (gameplay, ui, tools Opus 5.5 high; design, model Fable 5.2 medium; motion-fx, growth, sync Sonnet 5.5; review-qa, coordinator Opus 5.5 medium).
- Open Cloud key is a GitHub secret. Auto-merge and auto-delete branches are on in all repos. Cloud threads cannot delete branches.

## Review
- Review-QA reviews code, tests, tools, .github, assets, CLAUDE.md, .claude settings, any price, odds or store text, and any switch-on.
- Any non-author thread may review a PR that is only docs (docs/**, README.md, skills .md) or only switch-off.
- A mixed PR goes to Review-QA. Any thread may arm auto-merge on a Review-QA-passed PR.
- Auto-mode refuses arming for a PR's own author and for a thread that did not open it. Derek said yes on 2026-12-07 ("yes ship it") to auto-merge without him: PR 2013 added a rule in .github/scripts/automerge.sh, so a gate PR from Review-QA's branch (repo variable UPLOAD_GATE_BRANCH) that only adds lines to upload-allow.txt merges by itself when its check run ends green. Off switch: repo variable UPLOAD_GATE_AUTOMERGE=false. Open gate PRs ready for review, not drafts.
- After a merge, confirm a check run and a publish run exist for the merge commit. On 2026-12-07 PR 2013's merge started neither (GitHub startup failures). Fix: a gameplay or tools thread runs publish.yml by hand for dev, then flags with action new-on for dev and then studio, because a hand publish skips the new switch job.
- upload-asset.yml runs one at a time and a dispatch queued behind a pending one is cancelled: dispatch batches one by one, waiting for each.
- Derek sometimes runs a separate console Claude session. Its PRs are drafts on branches like gameplay/<issue>-..., and its agents sign as old role names. Audit them: on 2026-12-06 PR 1858 had truncated files (LiveFlags.luau cut off). The coordinator gives each draft to a task thread or closes it.

## Pushing
- Before any push run games/clean-a-cat/tools/prepush.sh. It takes 12 to 40 minutes (2026-12-08: about 40, the UI gate alone 30): run in background, wait in the foreground in the same turn.
- A cloud thread's background run is stopped a few minutes after the thread's turn ends (seen 2026-12-07). Do not end the turn and come back by reminder.
- Never pipe it into tail. Do: `prepush.sh > log 2>&1; grep -q "Pre-push check passed" log && git push`.
- Never run prepush.sh in a worktree whose cloudcheck/node_modules is a symlink: its npm ci empties the target.

## Switches
- A new switch turns on in dev by itself on the next publish. Keep one off by adding it to tools/opencloud/dev-switch-hold.txt with a reason.
- Since 2026-12-08 the PR that adds a switch also adds its go-live line to docs/growth/go-live-checklist.md (no Growth thread to send keys to); Review-QA checks with the sweep in the library areas/growth/CONTEXT.md.
- Only gameplay or tools threads run the flags workflow by hand. Others may run read-only show.
- Live switches go on only on Derek's word. Test switches stay off on dev.

## Studio
- Studio runs only on the PC DESKTOP-DFOGFG7 via Sync-Agent Remote Control. Use its "Downloads" row from list_devices, never the laptop's default folder. PC work folder: C:\Users\Derek\Downloads\roblox\Clean-a-Cat. PC must be on with the Claude app open. Screen control needs Derek to press Allow.
- Studio open on the dev place makes the dev publish fail (HTTP 409). Close Studio, then rerun publish.yml for dev. A green publish run may be a skipped one: check its jobs before saying a change is on dev.
- Studio reads its own switch store (CleanACat_Flags_dev). Compare with dev (flags show) before trusting a Studio test. If different, run new-on for studio. openingReplay is off in dev on purpose.
- Roblox web APIs are unreachable from cloud threads.
- Derek does most Studio playtesting himself to save usage (2026-12-07). Sync-Agent uses Studio only for placement and publishing work; send test checklists to Derek via the coordinator instead.

## Other rules
- Shared folder: files under <area>/ (gameplay, ui, design, tools, model, motion-fx, growth, review-qa, sync, coordinator), matching the library's areas. Old role folders are moved by Sync-Agent once the old threads end. No old handoff or setup files lying around (Derek 2026-12-05).
- Decisions page for Derek: https://claude.ai/artifact/37xmVNDth1US3evYr5Ej1m, kept by design threads, template at the shared folder's design decisions-needed/index.html. His Save writes the answers into the page itself (the `state` JSON block): read the live page and keep that block's answers (copy to answers/<date>.json) before any republish. Never make a second page.
- One feature per PR; small same-area fixes from one issue may share it.
- Public repos and issues hold decisions only. Ad money figures and Derek's account status stay in the shared folder (decisions-needed/answers/), never in docs, issue comments or the library (Review-QA, 2026-12-06).
- After a dev publish, the coordinator tells Derek in one line to rejoin the dev game.
- Player feedback (Derek 2026-12-08: must work before launch): the game saves it in the DataStore Feedback_v1, one key per UTC day, with no names or ids. The feedback workflow (PR 2067) reads it by hand or every morning, for live and dev. Notes stay out of the public Actions logs (rule 13). Read notes in Creator Hub > Data Stores, or with feedback.sh on the PC.
- Every new decision says "Template: yes or no" (does it belong in Roblox-Game-Template).
- New project setup order (library coordinator/new-project.md): memory and instructions, then the two lasting threads (Review-QA, Sync-Agent), resolve the starter thread, tell Derek, then task threads per issue.
