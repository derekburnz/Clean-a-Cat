# Studio queue (Sync-Agent)

Since 2026-12-07 Derek runs Studio playtests himself. This queue holds only placement and publishing work on his PC, sent by other threads with exact steps. Reports go to `studio-reports/<commit>-<date>/`. Older queue entries were cleared on 2026-12-07 (git history keeps them).

## Open
- **Next PC batch, first:** store page gameplay take (issue 3567). Follow `library/areas/motion-fx/video-tools/page-video/gameplay-take.md` end to end: setup, a real 1920x1080 capture (try the oversize Studio window first, else the Roblox Player on dev), the four parts twice each, `check_take.sh <take> --take` on the first take before the rest. Takes to `Downloads\roblox\video\<date>\gp_<part>_<n>.mp4`, then tell the coordinator the folder so a cloud thread cuts it. Never upload; Derek uploads.
- (replaced 2026-12-20 by the gameplay take above; Roblox refused the r14 trailer) Page video scene 3 take for r14.
- Next PC session (Studio stays closed until Derek lifts the 2026-12-11 stop; this needs no Studio): run `git worktree prune` in the PC clone, 3 stale scratchpad records (issue 2912).
- (none; 1798 re-record done 2026-12-10 on b7ef303, takes in the shared folder work/1798-page-video/takes-2026-12-09/, notes in library/areas/motion-fx/page-video-takes-2026-12-09/)