---
name: review-and-pushing
description: Who reviews what, auto-merge and upload gate rules, prepush and UI gate traps
---

## Review
- Review-QA reviews code, tests, tools, .github, assets, CLAUDE.md, .claude settings, any price, odds or store text, and any switch-on.
- Any non-author thread may review a PR that is only docs (docs/**, README.md, skills .md) or only switch-off.
- A mixed PR goes to Review-QA. Any thread may arm auto-merge on a Review-QA-passed PR.
- Auto-mode refuses arming for a PR's own author and for a thread that did not open it. Derek said yes on 2026-12-07 ("yes ship it") to auto-merge without him: PR 2013 added a rule in .github/scripts/automerge.sh, so a gate PR from any Review-QA branch (PR 2100, by prefix) that only adds lines to upload-allow.txt merges by itself when its check run ends green. Off switch: repo variable UPLOAD_GATE_AUTOMERGE=false (not set, so on). Only repo variable set: AUTO_PUBLISH=true. Open gate PRs ready for review, not drafts, and title them "Upload gate: ..." (automerge.sh checks the title; PR 2428 sat until renamed and its check re-run, 2026-12-09).
- Missing runs after a merge, upload-asset one at a time and Derek's console-session draft PRs: library/_shared/rules.md section 9 and the gameplay CONTEXT.

## Pushing
- prepush.sh: how to run it is library/_shared/rules.md section 4 (quick set a few minutes, seconds for documents only; --full about 40 minutes).
- A cloud thread may push only its one session branch, so "one PR per part" plans run in sequence: the next PR opens from the same branch once the last has merged (issue 2189). To check a UI fix fast, `node uigate.mjs --sizes $(node uigate.mjs --gated --list | paste -sd,) --scene <Name>` runs one scene at all 12 sizes in seconds. A gate scene that turns switches on goes at the end of SCENES: switches stay on into later scenes.
- 2026-12-10: local `prepush.sh --full` now dies on the phonedev UI gate size ("wasm not enough memory", same with or without the new change); main's own full check was red on six sizes then. Gate tricks: `--flag x` is reset by each scene (use a devState size or a temp profile to test a switch); to see a06 in dev state, temporarily add `devState: true` to a profile in uigate-checks.mjs and revert.
- Coordinator briefs for ui, motion-fx and customer-motion threads must say: run prepush.sh --full before the PR and note it on the PR (Review-QA asks, 2026-12-08). Threads resolve after the PR, so do not count on them for it later.
