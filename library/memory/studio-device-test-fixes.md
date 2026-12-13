---
name: studio-device-test-fixes
description: Fixes from the 2026-12-12 Studio device and controller test (issues 3002 to 3006, 3015), traps
---
- PR 3026 (2026-12-13): switches recapNextFit (3002), helperShort (3003), passShortWords (3004), hintClearControls (3005, first session), gamepadSafeBuy (3006).
- 3004 item 3 (Settings/Profile tab row moves 2 to 3 px on A06), 2026-12-13: Studio showed the cause. WindowTabs lays the row while the window still pops in (Motion.popIn MotionScale 0.85 to 1), reading the band's scale too small, so the 44 px taps were 53 px tall in Settings and 48 in Profile and the centred row moved. Switch tabRowPop divides the pop out; gate scene TabRowStillPop (lays the row again mid-pop) and TabRowStill now also compare the taps' y and height. The drawn pills themselves moved under 0.5 px.
- 3015 (Suds bubble on gamepad, switch bubblePad) goes in its own PR after 3026.
- Thumbs check is RIGHT (corrected 2026-12-13): gate boxes are screen px (top bar included), and Studio's jump top under the bar (A06 190 = 280 - 90, iPhone 14 240 = 330 - 90) is screen H - 90, the gate's box. Only code reading AbsolutePosition must subtract the inset (ShowHow does).
- Studio trap: a tap by instance path on TopPills.Pills.Settings opened Pets; raw taps at GUI position + (47, 0) work.
- Trap: prepush --full took about 2 h 40 min on 4 cores (18 sizes). Start it early; never edit the tree while it runs (use a git worktree for the next issue).
