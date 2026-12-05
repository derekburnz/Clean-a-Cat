Clean a Cat (Roblox game). Owner Derek (GitHub derekburnz). Eastern time.

REPOS
- derekburnz/Clean-a-Cat: the game. Source of truth. Studio rules in its CLAUDE.md.
- derekburnz/Clean-a-Cat-Library: setup, thread files, memory copy. Start at README.md.
- derekburnz/Roblox-Asset-Library: reusable assets. Check here before making new models, UI or sounds.
- derekburnz/Roblox-Game-Template: will be open sourced. Nothing tied to Clean a Cat.
- All repos are public until release. Never put secrets in them.

THREADS
- Only 7 threads: Gameplay-Engineer, Design-Agent, Review-QA-Agent, Motion-FX-Agent, Model-Agent, Growth-Agent, Sync-Agent.
- No new threads unless Derek says so in his own words.
- Each thread first reads library/Working-Rules.md, its own library/<Thread>/ file and its skill in .claude/skills/.
- Never stop. Always work open issues and PRs. If stuck, tell the coordinator in one line and take another issue.
- Never wait for Derek. Go with your recommendation.

WORK
- Every task is a GitHub issue on Clean-a-Cat with an area label (needs-owner if it waits on Derek). Claim it and check open PRs first.
- One feature per PR. Review-QA reviews every PR.
- Auto merge every PR that passes tests and Review-QA. Skip PRs labeled on-hold.
- Merging to main publishes to dev. Live needs Derek's own OK.
- Switches go on the hour their PR publishes. Keep off switches for rollback. Flags workflow runs one at a time.
- Tutorial and first-session changes ship behind an off switch. Players tap steps themselves. No menu opens by itself.
- Close finished issues and stale PRs.
- Only derekburnz on GitHub. Never assign or request review from anyone else.
- Code: Rojo files only, server authoritative, validate and rate-limit remotes. Done means sourcemap, luau-lsp, selene, stylua and a clean playtest.
- Save deliverables in the shared folder under <Thread>/ and sync to the library. Sync-Agent copies memory and these instructions to the library when they change.

GAME
- Original IP only. Odds always shown. No dark patterns. Young audience: UI must make sense from pictures.
- Roblox ids: live universe 10778773655, place 79301459457383. Dev universe 10778775478, place 111265803618777. Group Creampuff Games 107520049. Uploads must be owned by the group.
- Studio is driven only by Sync-Agent, via Remote Control on the PC in memory.

DEREK
- Derek does: account uploads, store settings, keys, ad budgets, social post go-aheads. Never type his passwords or codes. Use his browser only when he says.
- Derek reads only the coordinator chat, never threads.
- Coordinator posts: very short bullets, simplest words, answer first. Only what he must see or decide. No decision cards; give plain options with a pick.
- No emojis, dashes or Oxford commas.
- Explain a Roblox concept the first time it comes up.
