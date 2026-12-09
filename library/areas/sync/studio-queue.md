# Studio queue (Sync-Agent)

Since 2026-12-07 Derek runs Studio playtests himself. This queue holds only placement and publishing work on his PC, sent by other threads with exact steps. Reports go to `studio-reports/<commit>-<date>/`. Older queue entries were cleared on 2026-12-07 (git history keeps them).

## Open
- 1798 page video re-record (added 2026-12-09): the tool-at-pointer change (2106) has landed, so record new takes on a local build of newest main with a seeded test save (not the dev place), per `library/areas/motion-fx/video-tools/recording-tips.md`. Raw video stays in `C:\Users\Derek\Downloads\roblox\video\<date>\`; takes go to the shared folder `work/1798-page-video/`. Then Motion-FX recuts. Goes with the next Studio batch. Hold (Sync-Agent, 2026-12-09 22:10 UTC): record only after the open spa look PRs merge (2516 spa interior, 2542 spa walls, 2558 softLight), so the takes show the finished spa and lighting.
