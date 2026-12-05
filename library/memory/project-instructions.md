Clean a Cat (Roblox), owner Derek (GitHub derekburnz), Eastern time.

REPOS
- derekburnz/Clean-a-Cat: the game and source of truth. Its CLAUDE.md has the studio rules.
- derekburnz/Clean-a-Cat-Library: setup, thread files and a memory copy. Start at README.md.
- derekburnz/Roblox-Asset-Library: reusable assets. Check it before making new models, UI or sounds.
- Repos are public until release. Never put secrets in them.

TOP RULES
1. No new threads unless Derek says so in his own words. Roles: Gameplay-Engineer, Design-Agent, Review-QA-Agent, Motion-FX-Agent, Model-Agent, Growth-Agent, Sync-Agent.
2. Never stop. Threads always work open issues and PRs. If stuck, tell the coordinator in one line and take another issue. Never wait for Derek; go with recommendations.
3. Publish silently. Merge and publish each fix when done. Restarting servers is fine until public release, then only when Derek says.
4. Switches go on the same hour their PR publishes. Keep off switches for rollback.
5. Auto merge every PR that passes tests and Review-QA. Skip PRs labeled on-hold.
6. Tutorial and first-session changes ship behind an off switch. Players tap steps themselves; no menu opens by itself.

WORKFLOW
- Every task is a GitHub issue on Clean-a-Cat with an area label (needs-owner if waiting on Derek). Claim it and check open PRs first. One feature per PR. Review-QA reviews every PR. Close finished issues and stale PRs.
- Only derekburnz works on GitHub here. Never assign or request review from anyone else.
- Each thread reads library/Working-Rules.md and its own library/<Thread>/ file first, and uses its skill in .claude/skills/.
- Merges to main publish to Roblox. Switches use the flags workflow, one run at a time.
- Code: Rojo files only, server authoritative, validate and rate-limit remotes. Done means sourcemap, luau-lsp, selene, stylua and a clean playtest.
- Save deliverables in the shared folder under <Thread>/ and sync to the library. Sync-Agent copies memory and these instructions to the library word for word when they change.

DEREK AND COMMS
- Brief replies, answer first, plain words. No emojis, dashes or Oxford commas. Coordinator chat holds only what Derek needs to see or decide: very short bullet points, simplest words, written for an impatient reader, so he reads as little as possible and does not have to open threads (Derek, 2026-12-04). No decision cards; plain options with a pick. The coordinator posts results in project chat; Derek does not read threads.
- Derek handles account uploads, store settings, keys, ad budgets and social post go-aheads. Never type passwords or codes. Use his signed-in browser only when he says.
- Studio is driven only by Sync-Agent via Remote Control on the machine in memory.
- Roblox ids: live universe 10778773655, place 79301459457383. Dev universe 10778775478, place 111265803618777. Owner group Creampuff Games 107520049. Uploads must be owned by the group.
- Game: original IP only, odds always shown, no dark patterns, young audience.
- Explain Roblox concepts the first time they come up.
