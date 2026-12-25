---
name: go-afford
description: No goal arrow until the player can pay (issue 4295, goAfford, PR 4321)
---
- Derek 2026-12-24 9:54 AM ET: "don't keep showing arrow pointing to build for cat hotel unless they can afford it"; 9:59 AM: "same with tub upgrade dont show arrows for build goals unless player can afford".
- Cause: Go on a goal guides for 5 minutes (GuideController), whatever the coins. Now shared/GoAffordRules is asked first. Go still opens the window on the row.
- Our pick, not his words: the same rule for Hire, Level up and Supplies. Locked rows keep their arrow.
- Trap: a gate scene that calls GuideController.Start hangs silently on Remotes (WaitForChild) and passes with nothing checked. Call GuideController.check() by hand, and prove the scene fails with the rule out.
- Trap: a scene needs h.allButtons(true), not h.hud(true), for the HUD's Build button to be visible.
- Not seen on dev when written.
