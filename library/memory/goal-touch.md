---
name: goal-touch
description: Goal card Go did nothing on touch (issue 3877, switch goalTouch): cause, fix, touch trap
---
- Found in the 2026-12-22 Studio bug run: on phone and tablet a tap on the goal card did nothing; mouse and gamepad worked.
- Cause: a Frame with Active = true drawn over a TextButton takes a touch but lets a mouse click through. So a mouse test never shows it.
- Fix (goalTouch, needs goalTapAll, QuestTracker): the StartedTap button goes over the card (ZIndex), and the card is Active only while it shows no goal.
- Gate scene GoalTouch has a small "which piece takes the touch first" walk (taker), worth copying for other tap-through-a-card cases. It does not send real touches; a phone or Studio device emulator check is still needed.
