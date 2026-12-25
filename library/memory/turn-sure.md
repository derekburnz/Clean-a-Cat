---
name: turn-sure
description: Scrub turn missed with turnClean on (issue 4019, turnSure) and the brush turn (issue 4020, brushTurn)
---
- Derek 2026-12-22 5:24 PM ET, with a picture (scrub bar 85%, clean front): "sometimes zero dirt left on front but is on back but doesnt turn". Same call as 2026-12-21 (issue 3788, turnClean). Issue 4019, switch turnSure. Same hour: "issue - make cat turn while brushing also". Issue 4020, switch brushTurn. Both in one PR.
- turnClean was on in dev and live, so the look ran. Three causes found by replay, none by reading alone:
  1. Turn of nothing: ScrubRules.turnToShow turns to the middle of the hidden mud. Both hind paws (Mud15, Mud16, about 72 degrees each side, outside the 55 degree cone) left: the middle points at the camera, yaw 0.
  2. Paw and leg mud at the water line (ScrubRules.isLow) counted as in view under the blue water and held him at the front while plain mud was on his back.
  3. A patch faded by scrubWear (80% see-through) and left still held him.
- Fix: shared/TurnSureRules (pure): hard to see mud (low, or look 0.6 and up) holds only when no plain mud not shown yet is on another side; a patch rubbed in the last 1.5 s always holds; the turn goes to a patch outside the cone and shows the most mud, plain first; shown and not rubbed mud is "passed" (stops a swing between two sides); 4 s with no mud rubbed turns him to mud on another side (4 times at most, never when all mud is in front, never before the first patch is off); 4 clean side turns in a row with nothing rubbed pops the rest. ScrubController.sureLook from cleanTurnTick; lift and pointer move turns stand down while on.
- brushTurn: half a turn once at half the brush bar (WashSidesRules.BRUSH_TURN, turnSide); the step's shake turns him back. Needs washSides and washMeter.
- Derek's 2026-11-23 call "no camera or cat turning by itself against the player" shaped the idle turn limits.
- Replay method (cloud, no Studio): read each `CleanACat_Cat_<Kind>_Dirty_Sit.model.json` in assets/clean-a-cat/rbx, take every `_MudNN` box at tub scale 1.5 in the pivot frame (front is -Z), the tub boxes, the WashScreenRules front camera (fov 50), port sideClean, turnToShow, canSee, cast rays against the boxes, and draw a small pixel picture to say what a player sees (25 px of a 300 px screen is a fair player, 60 px with solid water a strict one). 46 distinct mud layouts. Patch levels with lowDirt: 7, 10, 14, 20; bar 85% is 11 of 13 on level 3.
- PR 4055, merged 2026-12-22 6:43 PM ET (Review-QA pass, auto-merge). Both switches on in dev with its publish; live waits for Derek's word.
- Limits: not tried in Studio (Studio tests only when Derek says; the PR text wrongly cited the 12-11 STOP, lifted 12-17); Derek's dev scrub is the real test. The small bib Mud07 on Amber, Copper, Opal at level 1 is tiny (25 to 52 px) and on Copper and Opal out of the sponge's reach from the front; it ends by the pop.
- Trap: ScrubController is near 200 locals: new state is fields on ScrubController, requires inside functions, and a function used earlier in the file must be defined earlier or luau-lsp fails.
- Trap: addflag.py wraps the switch comment at 116 columns and breaks a path at its hyphen ("go-" then "live/..."): fix by hand.
