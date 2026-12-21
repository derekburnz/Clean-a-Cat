---
name: reset-anyone
description: Reset save row and confirm for every player in Settings (issue 3783, resetAnyone, PR 3821)
---
- Derek 2026-12-21 10:01 AM ET: "add a reset save button in settings to bottom right and make players confirm it" (picture: the empty slot under Odds on boards).
- Issue 3783, PR 3821, switch resetAnyone (off by default). Reuses the owner-only reset (issue 1037, resetSave): same remote RequestResetSave, 1 per 5 s, ResetRules.keep.
- Picks (ours, not yet Derek's call): Robux buys stay owned (passes, receipts, packs, supporter total, CatPass paid track, Robux bells items); confirm is row tap, then a red Reset that arms ("Tap again") and confirms on a second tap within 4 s.
- Build: ResetRules.may(allowed, saveOn, anyoneOn); Settings row key "resetSave" (kind "action") last in the grid, right column takes the extra row so it is the bottom right; old footer button hides while the switch is on. UI/ResetConfirm covers the card like the song list; reset mark drawn in code (red disc, white ring, ">").
- Pictures: shared folder work/3783-reset-save/.
- Gate traps: Kit.screenScale() returns 3 values, so never pass it straight into math.min/max. A dev phone size shrinks the Settings card to about 0.62, below Kit.SCALE_MIN: buttons need 72 design px for 44 real. The Settings card stands 10 px past the bottom on non-dev phone sizes, so a full-card sink TextButton is flagged offscreen; leave the bottom padding out. A scene with h.hud(true) and Settings full gets closecoins at phonecomfort; open it as SettingsEdges does.
