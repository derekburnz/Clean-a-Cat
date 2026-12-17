---
name: room-edge
description: Pets window off screen on big screens (issue 3351, switch roomEdge, PR 3458): finding, fix, gate method
---
- Derek 2026-12-16 9:39 AM ET: "the pets menu seems to open up off screen after a certain amount of pets". His picture: shared folder uploads (1805 x 1002, scale 1.3), card over the top bar and X standing above the screen. Gate pictures: work/3351-pets-on-screen/.
- Found: at 1805 x 1002 in dev state the Pets window (tabFrameFirst whole room frame) fills the room edge to edge, 2 px each side, with 4 or 30 pets. His exact higher spot (card over the top bar, X untucked) did not reproduce in the gate (fresh open, step by step pop). Guesses: old server build, or sizes read mid pop (issue 3280 windowSteady; as of 18:30Z 2026-12-16 no branch or PR has windowSteady code).
- Fix (switch roomEdge, UI/Window keepOnScreen): Kit.screenScale over 1 keeps 4% of room height clear above and below every window; on any screen an untucked X that would stand above the room tucks in. Phones unchanged.
- Gate: scene PetsOnScreen (Few, Many). Outside dev state it turns the frame chain on itself so console (scale 1.3) and ipadpro check it. A local 1805 x 1002 size: add `{ name: 'bigtouchdev', width: 1805, height: 1002, touch: true, inset: 58, devState: true }` to DEVSTATE_PROFILES in uigate-checks.mjs for the run, revert before commit. One scene at one size takes about 15 s.
