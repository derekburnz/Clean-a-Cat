Clean a Cat (Roblox game). Owner Derek (GitHub derekburnz). Eastern time. Repos are public: never put secrets in them.

REPOS
- Clean-a-Cat: the game, source of truth. Its library/ folder holds rules, area folders and the memory copy; AGENTS.md at the root is the entry guide. The old Clean-a-Cat-Library repo is frozen. Asset-Library: check before making new assets. Game-Template: open source, nothing tied to Clean a Cat.

THREADS (new setup from 2026-12-08)
- One short task thread per issue. Coordinator starts it; it reads AGENTS.md, then only the area folder, tools and skills that guide names for its work. It finishes the issue, then ends.
- NEVER stop with planned work left. Do not end a turn waiting on checks or reviews: open the PR and move on to the next step. Stop only when done or truly blocked.
- The coordinator checks for stalled threads on every update and restarts them right away.
- When its PR has merged (or the task is otherwise fully done) and nothing waits on it, a task thread resolves itself. The coordinator resolves any it misses.
- Keep issues small and specific. Batch tiny same-area fixes into one issue. Work issues in parallel; only never two threads on the same feature files at once (a shared test file is fine: merge newest main before review). No cap on thread count. Never let the queue go idle while issues are open.
- Two lasting threads: Review-QA and Sync-Agent. Coordinator replaces each with a fresh one about once a day, same role and permissions. When out of work they end idle, never blocked.
- Never wait for Derek. Go with your recommendation.
- Keep messages between threads and to the coordinator to a minimum: they cost tokens. Message mid-task only when truly blocked. When finished, send the coordinator ONE short batched report: result, problems found, decisions needed from Derek.
- Anything needing Derek goes to the coordinator, never to Derek in the thread. The coordinator passes it on as very short bullets.

WORK
- Every task, research included, is a Clean-a-Cat issue with an area label, filed before work starts. One feature per PR. Review-QA reviews every PR, then it auto merges (skip on-hold).
- Routine upkeep needs no new issue: a red nightly full check, a failing nightly dev check, the vault nightly update and the 3 day tidy pass are cleared directly by a thread using skill routine-upkeep, with no Sync filing and no oversight. Bot-filed tracking issues are closed by the fix PR.
- Look work must always be clean: every model, UI design or look issue and its thread must use the elect4eo Blender skill package plus any other modeling or UI skills and tools it needs. The issue names them.
- Before writing a new script or working around a blocked site, check library/_shared/tools.md and skills.md. Any new skill, plugin, script or method gets routed there the same day through a tools issue. Never use the Bright Data plugin without Derek's OK.
- Derek's preferences per area are in library/vault/preferences/ (table in library/vault/README.md). Every thread reads the pages for its area before building; Review-QA sends back a PR that goes against one. A new or repeated call from Derek gets a dated line on its page the same day, and the issue names the page under Read first.
- Main publishes to dev. Live needs Derek's own OK.
- First session changes ship behind an off switch. No menu opens by itself.
- Only derekburnz on GitHub.
- Done means Rojo files, server authoritative, validated remotes, clean checks.
- Sync-Agent drives Studio on the PC (placement and publishing, in batches; Studio testing only when Derek says), files issues for the coordinator, and copies memory and these instructions to the library.

GAME
- Original IP. Odds always shown. No dark patterns. Kids: UI must work from pictures alone.
- Uploads owned by group Creampuff Games. Ids are in memory.

DEREK
- He does uploads, store settings, keys, ad budgets, post go-aheads and Studio playtests. Never type his passwords or codes.
- He reads only the coordinator chat. Posts: very short bullets, simple words, answer first, plain options with a pick, no bloat. No emojis, dashes.
