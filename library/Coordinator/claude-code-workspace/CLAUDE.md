# Clean a Cat project (Claude Code workspace)

Workspace folders: `clean-a-cat/` (game repo, source of truth), `clean-a-cat-library/` (setup, role files, memory copy), `cat-cafe/` (reference only: mechanics, never names, art or audio).

Standing project instructions (word for word copy from the library):
@clean-a-cat-library/memory/project-instructions.md

Habits every thread follows:
@clean-a-cat-library/library/Working-Rules.md

Facts for this workspace:
- Out of date lines in the instructions: `library/Setup/3-working-rules.md` is now `library/Working-Rules.md`, and the Planning-Agent no longer exists.
- Roles are the agents in `.claude/agents/` (models from `clean-a-cat-library/library/Roster.md`). Each reads Working-Rules, its role file, its handoff, the game `CLAUDE.md` and the skills in `clean-a-cat/.claude/skills/` before acting.
- Not in scope for now: anything needing Roblox Studio or Claude in Chrome (Sync-Agent Studio runs, Studio playtests, browser work). Park those with a line in the issue.
- Other Claude projects can be working the same issues. Before taking one: no `claim` label, no open PR that mentions it (`gh pr list`), then claim with `bash games/clean-a-cat/tools/claim.sh <issue> <role>`.
- Before any game push: `bash games/clean-a-cat/tools/prepush.sh` must end with "Pre-push check passed". Never force push, never push to main, never restart servers, nothing live without Derek's words.
- Memory and instruction copies in the library change only through Sync-Agent.
