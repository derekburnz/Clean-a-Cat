---
name: how-we-work
description: Process rules and known traps for publishing, switches, review, Studio and pushes.
---

## Places
- Roblox ids: live universe 10778773655, place 79301459457383. Dev universe 10778775478, place 111265803618777. Group Creampuff Games 107520049. Uploads must be group owned.
- Library: merged into Clean-a-Cat on 2026-12-08 (PR 2091) under `library/`; the Clean-a-Cat-Library repo is retired (Derek deletes it). Entry is the root AGENTS.md, routing by issue label to library/areas/<area>/CONTEXT.md; rules library/_shared/rules.md; coordinator guide library/coordinator/CONTEXT.md; templates library/_templates/; old paths library/MOVED.md; videos and big pictures on the `library-media` release (library/MEDIA.md, library/_tools/media.sh). Links check: `python3 -I library/_tools/links.py . --skip docs games assets`.
- CI since PR 2098: PRs and main pushes run the quick set; UI gate, line checks and map check run nightly (or check.yml by hand with input commit=<sha>). A live publish needs artifact full-check-passed-<sha>, so run that hand check on the sha Derek tested before live. The artifact was never saved until PR 2262 (2026-12-08); first working live publish: version 86 from 0fc0624; version 87 from aefda21 (issue 2300); version 89 from 71ddc1e (issue 2491, 2026-12-09). flags.yml action compare must run with target dev (on target live it asks for owner_go_ahead). Server size: store-setup.yml action server-size reads it without confirm, sets 6 with confirm yes (live needs owner_go_ahead). Live was 50, set to 6 on 2026-12-08. Check the run lists the artifact before dispatching live. Live experience was still unreleased (page shows Notify, no Play) on 2026-12-08.
- Never end a turn with planned work left (Derek 2026-12-08); stop only when truly blocked or done.
- Docs-only changes (docs/, library/, .claude/, root *.md) skip the game checks, pass in about a minute and start no dev publish (.github/scripts/docs-paths.sh).
- Models per area: coordinator/CONTEXT.md table is the one source (gameplay, ui, tools Opus 5.5 high; design, model Fable 5.2 medium; motion-fx, growth, sync Sonnet 5.5; review-qa, coordinator Opus 5.5 medium).
- Badges (PR 2141): badges.yml makes them via Open Cloud, free slots only (5 per experience per UTC day, cost 0 sent so Roblox refuses instead of charging). Dev runs daily by itself; live by hand with Derek's words. Key needs scope legacy-universe.badge:manage-and-spend-robux. Checked 2026-12-09 (badges.yml action keys, read only): ROBLOX_GROUP_KEY lacks it for dev ("Scope not authorized"), OWNER_KEY has it. PR 2453 makes badges.sh try the group key then the owner key.
- Open Cloud key is a GitHub secret. Auto-merge and auto-delete branches are on in all repos. Cloud threads cannot delete branches.

## Review
- Review-QA reviews code, tests, tools, .github, assets, CLAUDE.md, .claude settings, any price, odds or store text, and any switch-on.
- Any non-author thread may review a PR that is only docs (docs/**, README.md, skills .md) or only switch-off.
- A mixed PR goes to Review-QA. Any thread may arm auto-merge on a Review-QA-passed PR.
- Auto-mode refuses arming for a PR's own author and for a thread that did not open it. Derek said yes on 2026-12-07 ("yes ship it") to auto-merge without him: PR 2013 added a rule in .github/scripts/automerge.sh, so a gate PR from any Review-QA branch (PR 2100, by prefix) that only adds lines to upload-allow.txt merges by itself when its check run ends green. Off switch: repo variable UPLOAD_GATE_AUTOMERGE=false (not set, so on). Only repo variable set: AUTO_PUBLISH=true. Open gate PRs ready for review, not drafts, and title them "Upload gate: ..." (automerge.sh checks the title; PR 2428 sat until renamed and its check re-run, 2026-12-09).
- After a merge, confirm a check run and a publish run exist for the merge commit. On 2026-12-07 PR 2013's merge started neither (GitHub startup failures). Fix: a gameplay or tools thread runs publish.yml by hand for dev, then flags with action new-on for dev and then studio, because a hand publish skips the new switch job.
- upload-asset.yml runs one at a time and a dispatch queued behind a pending one is cancelled: dispatch batches one by one, waiting for each.
- Derek sometimes runs a separate console Claude session. Its PRs are drafts on branches like gameplay/<issue>-..., and its agents sign as old role names. Audit them: on 2026-12-06 PR 1858 had truncated files (LiveFlags.luau cut off). The coordinator gives each draft to a task thread or closes it.

## Pushing
- Before any push run games/clean-a-cat/tools/prepush.sh. It takes 12 to 40 minutes (2026-12-08: about 40, the UI gate alone 30): run in background, wait in the foreground in the same turn.
- A cloud thread's background run is stopped a few minutes after the thread's turn ends (seen 2026-12-07). Do not end the turn and come back by reminder.
- Never pipe it into tail. Do: `prepush.sh > log 2>&1; grep -q "Pre-push check passed" log && git push`.
- Never run prepush.sh in a worktree whose cloudcheck/node_modules is a symlink: its npm ci empties the target.
- A cloud thread may push only its one session branch, so "one PR per part" plans run in sequence: the next PR opens from the same branch once the last has merged (issue 2189). To check a UI fix fast, `node uigate.mjs --sizes $(node uigate.mjs --gated --list | paste -sd,) --scene <Name>` runs one scene at all 12 sizes in seconds. A gate scene that turns switches on goes at the end of SCENES: switches stay on into later scenes.

- Coordinator briefs for ui, motion-fx and customer-motion threads must say: run prepush.sh --full before the PR and note it on the PR (Review-QA asks, 2026-12-08). Threads resolve after the PR, so do not count on them for it later.

- Analytics (issue 2634, PR 2638, switch leaveTrack): wash_v3 funnel (every wash step) replaces wash_v2 while on; session_end event per leave (activity, wash step or window, minutes band). Read guide in library/areas/growth/playbooks/funnels.md. Roblox limits: 10 funnels, 100 event names, 3 fields, 8000 field combos.

## Switches
- A new switch turns on in dev by itself on the next publish. Keep one off by adding it to tools/opencloud/dev-switch-hold.txt with a reason.
- Since 2026-12-08 the PR that adds a switch also adds its go-live line (no Growth thread to send keys to); Review-QA checks with the sweep in the library areas/growth/CONTEXT.md.
- Issue 2246 (PR 2249, then a stage 2+3 PR): GitHub ignores merge=union, so append-only lists are one file per entry: switch src/shared/LiveFlagSwitches/<key>.luau, go-live line docs/growth/go-live/<key>.md, code map library/_shared/code-map/<feature>.md, UI gate scene tools/cloudcheck/uigate-scenes/<Name>.luau. Old lists are closed; never append to them.
- Only gameplay or tools threads run the flags workflow by hand. Others may run read-only show.
- Live switches go on only on Derek's word. Test switches stay off on dev.

## Studio
- Studio runs only on the PC DESKTOP-DFOGFG7 via Sync-Agent Remote Control. Use its "Downloads" row from list_devices, never the laptop's default folder. PC work folder: C:\Users\Derek\Downloads\roblox\Clean-a-Cat. PC must be on with the Claude app open. Screen control needs Derek to press Allow.
- Studio open on the dev place makes the dev publish fail (HTTP 409). Close Studio, then rerun publish.yml for dev. A green publish run may be a skipped one: check its jobs before saying a change is on dev.
- Studio reads its own switch store (CleanACat_Flags_dev). Compare with dev (flags show) before trusting a Studio test. If different, run new-on for studio. openingReplay is off in dev on purpose.
- Roblox web APIs are unreachable from cloud threads. Derek's Chrome (Claude in Chrome, signed in) reaches them and Creator Hub; he OKed store text edits there 2026-12-08. Promo text field max 25 chars; event subtitle max about 25. Event date fields only take the picker. Winter Bells event: roblox.com/events/3751914399756059298.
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
- Store (2026-12-08, issue 2381, PR 2386): live now has all 6 passes and 9 products dev has, pictures set, launch sale prices as dev, all on sale (ids in Passes.luau and Products.luau). store-setup `only` input filters passes, products and price actions too. CatPass Season 1 stays 199 (not on sale) on both; a full sale-prices run without `only` would halve it. Snow globe products not made on either. Dev 2x 2098734880 at 10. Managed pricing (price optimization, regional) not adopted on either; every item off. Creator Hub API read in Chrome: apis.roblox.com/game-passes/v1/universes/<u>/game-passes/<id>/creator. A pass price can only be set while for sale.
- 4x Coins (issue 2368, PR 2427): dev pass made 2026-12-09 by store-setup at 79, id 2114591305 (not yet in Passes.luau). The id goes in only with its picture's upload id (BuyPictures.spec fails a pass with an id but no picture). Live pass not made: needs Derek's words.
- Event picture upload (worked 2026-12-08): Creator Hub loads files only from Roblox sites; open the reviewed file's GitHub page in the same Chrome tab, carry the bytes to the event edit page, set Upload Image. Save once; Roblox image review may delay showing.
- Look rule (Derek 2026-12-09, issue 2454): every model, UI, vfx or design issue lists its look skills under Read first: the elect4eo Blender skills repo (installed as blender-* skills), asset-pipeline, ui-review, roblox-gui etc. The triager always fills it; Derek should never need to repeat it.
