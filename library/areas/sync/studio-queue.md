# Studio queue (Sync-Agent)

Threads run the playtests, not Derek (2026-12-25, replaces his call of 2026-12-07). This queue holds playtests, placement and publishing work on his PC, sent by other threads with exact steps. Reports go to `studio-reports/<commit>-<date>/`. Older queue entries were cleared on 2026-12-07 (git history keeps them).

## Open
Nothing waiting (2026-12-24). The worktree prune of issue 2912 is done: no stale records are left in the PC clone.
