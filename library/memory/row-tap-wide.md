---
name: row-tap-wide
description: Dev-size gate reds of 2026-12-21 (PR 3850): Pets pop at a06dev from fillNoLift, rowTapWide tab taps
---
- Routine upkeep 2026-12-21. Seven dev-size reds on main b2fbed01; PR 3843 covered 5 (goal bar scenes read RoundFillShare, Quests and Gift allow lines). PR 3850 the other 2.
- WindowSteadyPopPets a06dev: started with PR 3828 (fillNoLift). Its fill subtraction applied to the whole windowRoom `over`, so the list trim missed a 7 px overflow from the drawn fill, trimmed a pass late. Fix: subtract only before the hung raise. TabRowStillGiftFirst still guarded (fails without it).
- DeviceWordsPadPill smallphonedev: started with PR 3799 (spaDecorTab). Third Build tab plus pad bumper pictures leave no room for words; picture-only pill was 37.5 px wide. New switch rowTapWide: picture-only pill button at least `reach` wide (WindowTabs.rowPill).
- Method: git bisect run with --first-parent in two worktrees in parallel, script runs one scene at one size with --out per run (~1 min a step, done in ~7 min).
