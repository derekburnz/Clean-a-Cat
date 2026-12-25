---
name: arrow-hold
description: Yellow arrow flashing in Expeditions and beside Equip Best (issue 4300, arrowHold)
---
- Derek 2026-12-24 9:58 AM ET: "arrow for expiditions is flashing in and out buggy", "same with autofill arrow".
- Cause: one shared arrow (UI/GuideArrow). A goal's Go still guiding (GuideController.checkGuide, every 0.2 s) or a Show me card (BubbleController) called point(nil) under any window not its own, whoever held the arrow; the lesson put it back 0.25 s later. Not arrowClear's placement.
- Fix (switch arrowHold, off, client only): shared/ArrowHoldRules, GuideArrow.point(target, who). A guide clears only its own arrow; order bubble, goal, ready, best, trip. A new guide adds itself to ORDER and always gives its name; a call with no name wins over all (gate scenes use that).
- Proof: gate scenes ArrowHoldEasy and ArrowHoldFill run the real GuideController and fail with the switch off.
- Trap (Review-QA): once a guide may not clear another's arrow, each guide must clear its own when it gives up. checkReady dropped readyLit without a clear and the arrow stayed stuck; scene ArrowHoldReady covers it. PR 4317, auto-merge armed 2026-12-24.
