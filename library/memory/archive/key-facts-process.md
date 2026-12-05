---
name: key-facts-process
description: Studio machine, publishing, switches, review rules and tooling facts (copied from library memory 2026-12-05)
---

Part 2 of the library repo memory/project-memory.md, copied 2026-12-05. See key-facts-derek-calls.md for part 1.

- Studio machine: the PC DESKTOP-DFOGFG7, folder C:\Users\Derek\Downloads (game clone at C:\Users\Derek\Downloads\games\Clean-a-Cat), always, not the laptop (Derek, 2026-12-03). Claude in Chrome and desktop are on for testing. See studio-pc-remote-control.md.
- Open Cloud key is already saved as a GitHub secret.
- Before any push run bash games/clean-a-cat/tools/prepush.sh (see prepush-chain.md).
- Library layout: working rules at library/Working-Rules.md, roster at library/Roster.md.
- Since PR 1458 a new switch goes on in dev by itself on the next automatic publish. Only Gameplay runs flags by hand. See dev-switches-turn-on-themselves.md.
- Process ideas option B (Derek 2026-12-02, issues 1533 to 1544): docs-only and switch-off PRs may be reviewed by any non-author thread; any thread may arm auto-merge on a Review-QA-passed PR; small same-area fixes may share a PR; each Derek note becomes an issue; after a dev publish post one line and tell him to rejoin; test switches stay off on dev; every new decision gets "Template: yes or no". See process-choices-2026-12-03.md and review-scope-non-author.md.
- Derek turned on "Automatically delete head branches" and "Allow auto-merge" on all repos (2026-12-02). Cloud threads cannot delete branches (403).
- An open Studio window on the dev place blocks the dev publish (HTTP 409). A green publish run can be a skipped one. See studio-open-blocks-dev-publish.md.
- Growth-Agent owns the go-live checklist keys; others send Growth the switch key and line.
- Studio playtests read their own switch store (CleanACat_Flags_dev), not dev's. Compare before trusting a Studio result. See studio-switch-store.md.
- Roblox ids: live universe 10778773655, place 79301459457383. Dev universe 10778775478, place 111265803618777. Owner group Creampuff Games 107520049. Uploads must be group owned.
