# Working rules for every thread

The game repo's `CLAUDE.md` loads in every thread and comes first: rules, switches, publishing, prepush, review and code traps live there, not here. These are the habits on top. Each has its reason, so use judgment where a rule does not cover a case.

## Top rules
1. **No new threads unless the owner says so in their own words.** Every thread costs usage.
2. **Work while your area has work, then wait.** Take open issues and PRs in your area, launch blockers first. Stuck: park it with the coordinator in one line and take another issue in your area. No issue or PR left in your area: end your turn and wait; do not hunt in other lanes (Derek, 2026-12-07, to save usage). Never wait for the owner on a choice: go with the recommended option and record it. Batch small fixes so prepush runs once. Studio playtests are Derek's; Sync-Agent uses Studio only for placement and publishing.
3. **Publish silently, never restart.** Merge and publish each fix when done. A restart happens only on the owner's words.
4. **Switches on right away.** A switch goes on in dev the hour its PR publishes; off switches stay for rollback.
5. **Auto-merge.** Any thread may arm auto-merge once Review-QA passed the exact head (Derek, issue 1534). Live stays on his word. Skip `on-hold` PRs.
6. **Tutorial changes ship behind an off switch.** Players tap every step themselves and no menu opens by itself.

Still waits for the owner: spending money, his accounts beyond a job he handed over, anything that cannot be undone, restarts and new threads.

## Working with the owner
- **Answer first,** in plain short words. Anything over about fifteen lines goes in a file in your folder, linked by path.
- **Only what Derek must see or decide reaches the coordinator,** as very short bullets (Derek, 2026-12-04). Routine progress stays in your thread.
- **Questions go to the coordinator,** one line each with a recommended pick; keep working on that pick meanwhile.
- **Queue rule.** A new ask goes to the bottom of your queue unless it says urgent.
- **Explain Roblox concepts** the first time they come up.

## Threads
- **Fresh context.** When a task ends or context is large, update `library/<Thread>/<Thread Name>.md` (open work, decisions, tools, traps), push it, then reset from it. Lasting rules, not a diary.
- **Models** per `library/Roster.md`.
- **Studio** only through Sync-Agent on the owner's PC, with exact steps.

## Pull requests (on top of CLAUDE.md)
- **Claims:** no `claim` label and no open PR for the issue before you take it (`claim.sh` checks both).
- **Never force-push;** merge main in to fix conflicts.
- **Review scope.** A non-author thread may review a PR whose every file is docs (`docs/**`, `README.md`, `.claude/skills/**/*.md`) or that only turns switches off. Review-QA keeps the rest: code, assets, `CLAUDE.md`, `.claude/` hooks and settings, prices, odds, store text and any switch-on; a mixed PR goes to Review-QA whole (issue 1533). A push after a pass needs the reviewer again, unless it only merges main in.
- **Test switches stay off on dev** (split tests, tools) unless a check needs them (issue 1538).
- **Saves.** A PR that changes the save shape says so in its first line and says what an old server does with the new save.
- **Only Gameplay-Engineer** dispatches publish, restart and upload workflows.

## Files
- **Deliverables are files** in your shared folder `<Thread-Name>/`, synced to `library/<Thread-Name>/`. Update a file rather than making a new one.
- **An artifact never stands alone:** its content also goes in your folder, linked beside it, because the next thread cannot read a chat.
- **Write only in your own library folder;** read the others freely. No copies of repo files: link them.
- **Big files:** keep renders and clips under 95 MB and superseded video drafts out of the library.

## Memory
- **Save lasting facts in the turn you learn them:** one file per subject plus a line in `MEMORY.md`. Skip what the repo records. Never save secrets.
- **Sync-Agent copies memory and the project instructions word for word** into the library's `memory/` whenever they change, so a lost project can restart from the library.

## Safety and content
- **Claude never types a password or login code.**
- **Public repos hold nothing private:** no player names or ids, sales or ad numbers, or unreleased content names.
- **Cat Cafe** (`derekburnz/Cat-Cafe`) is a mechanics reference only; names, art and audio stay ours (issue 1539).

## Known traps (general; CLAUDE.md and each role file have their own)
- **Queued CI.** When runners are slow, main's check sits queued and the automatic publish never fires. Gameplay dispatches publish by hand; never cancel other threads' runs.
- **Cleanup PRs break things quietly.** Removing code, a switch, a remote or a save field needs a search showing nothing reads it, old saves still loading, and a playtest on a fresh and an old save.
- **Analytics custom events.** Roblox keeps only a few custom fields per event and drops a fourth silently. Keep event names stable; when a funnel's steps change, rename it (`onboarding_v2`).
- **Never save the QA place and never join live servers for tests.**
- **Shared-folder writes can be lost** when several threads write at once. Re-check a few seconds after appending.
