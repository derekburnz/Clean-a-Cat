---
name: go-tub
description: Go's arrow moves to the tub after any cat pick up (issue 3318, switch goTub): cause, design, limits
---
- Derek 2026-12-16 9:19 AM ET: "if you click go on wash a cat but pick up a different one it doesn't stop showing the arrow for a bit make it instantly disapear and after picking up any cat it just points at tub until game started".
- Cause: a wash goal's Go (GuideController.go) drew FloorTrail on counter place 1 and hid it only after GuideViewRules.GO_SECONDS (12 s). CarryController hides only its own tutorial trail (trailShown) and, with leadFirstOnly, draws none to the tub after the tutorial.
- Fix (switch goTub, client only, needs guideGo and customerCarry): GuideController follows the Player attribute CarryRules.ATTRIBUTE. "arms" hides the counter arrow in the same frame and shows the slim arrow at SpaLayout.tubSpot() with no time limit; nil (in the tub) or "door" (put back) hides it. Go with a cat already in the arms points at the tub. Rules: shared/GoTubRules (spec). CarryController and the Take button files not touched.
- A thread's reading, not Derek's call: the tub arrow shows only when Go was pressed and its arrow was still up (within 12 s) at the pick up. A pick up with no Go shows no arrow after the tutorial (leadFirstOnly, Derek 2026-11-30 wanted trails gone after the tutorial). If he wants the tub arrow on every carry, that is CarryController.leadToTub's guiding().
- Traps: luau-lsp widens "cat" | "tub" singleton types across modules (use string); StyLua sorts the require lines; prepush --full took over 50 minutes with other threads' load.
- PR 3397. The --full UI gate hung 55 min on the four dev-state sizes (same as PR 3101) and was stopped; quick set passed. Not yet seen in Studio or on dev.
