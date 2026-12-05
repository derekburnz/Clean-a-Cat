# Studio report: PR 1184 firstPreload, main e265ba43 (2026-11-29)

Result: line 1 FAIL, lines 2 and 4 PASS, line 3 about the same as before.

Setup:
- Fresh unsaved local place with firstPreload and starterClear on.
- Two real first sessions with no seeds: one on iphone_7, one on desktop.
- A per-frame logger recorded each shown ImageLabel's IsLoaded and whether the Starter ad was visible.

1. Pictures drawn on their first frame: FAIL.
   - "Meet Suds!" on iphone_7: all 5 pictures were blank for 0.272 s (65 frames).
   - "Meet Suds!" on desktop: 4 pictures were blank for 0.217 s (53 frames).
   - The Starter pack picture was blank for its first 0.318 s on iphone_7 (77 frames) and 0.219 s on desktop (51 frames).
   - Cat 2's recap: all pictures but one were blank on the first frame, and all had loaded within 0.21 s.
   - The preload does not remove the 0.2 to 0.3 s blank.
2. Closing the Suds bubble during a take never flashes the ad: PASS.
   - On iphone_7 the bubble closed at 187.977 s and the take came at 188.046 s, and the ad stayed hidden.
   - A 0.36 s show at 190.477 s happened later, during the walk to the tub, so the bubble did not cause it.
   - The desktop run stayed hidden until the tub.
   - The 0.11 s blink seen on e4bc0f9 did not come back.
3. Join to first frame:
   - The truck moves 0.41 s after the join, against 0.39 s before.
   - Client start to first frame: iphone_7 1.413 s (1.58 s before), desktop 1.586 s.
   - No measurable cost.
4. Console: no new errors.
