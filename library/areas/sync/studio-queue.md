# Studio queue (Sync-Agent)

Since 2026-12-07 Derek runs Studio playtests himself. This queue holds only placement and publishing work on his PC, sent by other threads with exact steps. Reports go to `studio-reports/<commit>-<date>/`. Older queue entries were cleared on 2026-12-07 (git history keeps them).

## Open
- Next PC session (needs no Studio): run `git worktree prune` in the PC clone, 3 stale scratchpad records (issue 2912).