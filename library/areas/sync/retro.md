# Weekly retro over past sessions (issue 2682)

A short pass, about once a week, that turns repeated mistakes into fixes for the library. Idea from a reel (notes: `library/areas/growth/transcripts-2026-12-09/biswash-claude-session-history-reel-notes.md`); no plugin needed, it is a plain read and write by Sync-Agent.

## What to read (read only, last 7 days)
- **On the PC:** Claude Code session files under `C:\Users\Derek\.claude\projects\` (one folder per working folder, `.jsonl` per session). Read them through the Remote Control session; never copy them off the PC, never edit or delete them.
- **In the cloud:** the project's thread replies (`list_threads`, `read_thread`), Review-QA comments on merged PRs (`gh api repos/derekburnz/Clean-a-Cat/issues/<n>/comments`), and PRs that needed a second push after review.

## What to look for
1. A correction Derek or Review-QA gave more than once (same rule re-explained, same review finding).
2. A trap that cost a rework: a red check, a reverted change, a re-recorded take, a PR closed and redone.
3. A task done by hand more than twice that a script, skill step or template line could do.
4. A rule or skill that was wrong or out of date when a thread read it.

## What to write
- One docs PR from the Sync branch: `docs/devlog.md` gets a short dated "Retro" entry (counts and the top findings), and each proposal is a concrete edit to the file that owns it (an area `CONTEXT.md` Known traps line, `library/_shared/rules.md`, a skill's `SKILL.md`). Skill and rules edits go to Review-QA like any skill change; never commit them straight to main.
- Each proposal says what happened (in our words), how often, and the exact edit. Aim for 3 to 8; if nothing repeats, write "nothing found" in the devlog entry and stop.
- If a finding needs code or a tool, file an issue for it instead of editing.

## Privacy (the repo is public)
Our own summary only. No copied chat text or prompts, no keys or tokens, no player names, user ids, account status or money figures, no file contents from the PC beyond what is already in the repo. Run the secret scan from `library-and-sync.md` before pushing.

## When
By hand for now; after the first run, judge whether it was worth the usage before asking the coordinator for a weekly schedule.
