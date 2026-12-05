---
name: how-we-work
description: Process rules and known traps for publishing, switches, review, Studio and pushes.
---

## Places
- Roblox ids: live universe 10778773655, place 79301459457383. Dev universe 10778775478, place 111265803618777. Group Creampuff Games 107520049. Uploads must be group owned.
- Library: rules at library/Working-Rules.md, roster at library/Roster.md, full memory history at memory/ (index memory/README.md).
- Open Cloud key is a GitHub secret. Auto-merge and auto-delete branches are on in all repos. Cloud threads cannot delete branches.

## Review
- Review-QA reviews code, tests, tools, .github, assets, CLAUDE.md, .claude settings, any price, odds or store text, and any switch-on.
- Any non-author thread may review a PR that is only docs (docs/**, README.md, skills .md) or only switch-off.
- A mixed PR goes to Review-QA. Any thread may arm auto-merge on a Review-QA-passed PR.

## Pushing
- Before any push run games/clean-a-cat/tools/prepush.sh. It takes 12 to 20 minutes: run in background with a 40 minute timeout.
- Never pipe it into tail. Do: `prepush.sh > log 2>&1; grep -q "Pre-push check passed" log && git push`.

## Switches
- A new switch turns on in dev by itself on the next publish. Keep one off by adding it to tools/opencloud/dev-switch-hold.txt with a reason.
- Only Gameplay runs the flags workflow by hand. Others may run read-only show.
- Growth owns the go-live checklist. Send Growth each new switch key and line.
- Live switches go on only on Derek's word.

## Studio
- Studio runs only on the PC DESKTOP-DFOGFG7 via Sync-Agent Remote Control. Use its "Downloads" row from list_devices, never the laptop's default folder. Game clone: C:\Users\Derek\Downloads\games\Clean-a-Cat. PC must be on with the Claude app open.
- Studio open on the dev place makes the dev publish fail (HTTP 409). Close Studio, then Gameplay reruns publish.yml for dev. A green publish run may be a skipped one: check its jobs before saying a change is on dev.
- Studio reads its own switch store (CleanACat_Flags_dev). Compare with dev (flags show) before trusting a Studio test. If different, Gameplay runs new-on for studio. openingReplay is off in dev on purpose.
- Roblox web APIs are unreachable from cloud threads.

## Other rules
- Small same-area fixes may share a PR. Test switches stay off on dev.
- After a dev publish, tell Derek in one line to rejoin the dev game.
- Every new decision says "Template: yes or no" (does it belong in Roblox-Game-Template).
- Studio screen control still needs Derek to press Allow at the PC.
- New project setup order: memory and instructions, then the 7 threads with models from library/Roster.md, each reads its skills, resolve the starter thread, then tell Derek.
