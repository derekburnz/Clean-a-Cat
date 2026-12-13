---
name: ids-and-ci
description: Roblox ids, library layout, CI and live publish artifact, models per area
---

- Roblox ids: live universe 10778773655, place 79301459457383. Dev universe 10778775478, place 111265803618777. Group Creampuff Games 107520049. Uploads must be group owned.
- Library: merged into Clean-a-Cat on 2026-12-08 (PR 2091) under `library/`; the Clean-a-Cat-Library repo is retired (Derek deletes it). Entry is the root AGENTS.md, routing by issue label to library/areas/<area>/CONTEXT.md; rules library/_shared/rules.md; coordinator guide library/coordinator/CONTEXT.md; templates library/_templates/; old paths library/MOVED.md; videos and big pictures on the `library-media` release (library/MEDIA.md, library/_tools/media.sh). Links check: `python3 -I library/_tools/links.py . --skip docs games assets`.
- CI since PR 2098: PRs and main pushes run the quick set; UI gate, line checks and map check run nightly (or check.yml by hand with input commit=<sha>). A live publish needs artifact full-check-passed-<sha>, so run that hand check on the sha Derek tested before live. The artifact was never saved until PR 2262 (2026-12-08); first working live publish: version 86 from 0fc0624; version 87 from aefda21 (issue 2300); version 89 from 71ddc1e (issue 2491, 2026-12-09). flags.yml action compare must run with target dev (on target live it asks for owner_go_ahead). Server size: store-setup.yml action server-size reads it without confirm, sets 6 with confirm yes (live needs owner_go_ahead). Live was 50, set to 6 on 2026-12-08. Check the run lists the artifact before dispatching live. Live experience was still unreleased (page shows Notify, no Play) on 2026-12-08.
- Never end a turn with planned work left (Derek 2026-12-08); stop only when truly blocked or done.
- Docs-only changes (docs/, library/, .claude/, root *.md) skip the game checks, pass in about a minute and start no dev publish (.github/scripts/docs-paths.sh).
- Models per area: coordinator/CONTEXT.md table is the one source (gameplay, ui, tools Opus 5.5 high; design, model Fable 5.2 medium; motion-fx, growth, sync Sonnet 5.5; review-qa, coordinator Opus 5.5 medium).
- Open Cloud key is a GitHub secret. Auto-merge and auto-delete branches are on in all repos. Cloud threads cannot delete branches.
