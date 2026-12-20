---
name: ring-back
description: Town stand rings pulled off the tan road round the fountain (issue 3598, ringBack, PR 3610)
---
- Derek 2026-12-19 7:49 PM ET: "lots of the station circles are just creeping onto the middle road can move stations back and their circles with them a little bit if needed". The "middle road" is the tan ring round the fountain, radius 26.3 to 41.7 (Square cylinders; town.py drew them as squares, so it never showed; now drawn as a band).
- With ringFront, rings reached in to radius 35 to 40. Fix behind ringBack (needs stationLayout, ringFront): BACK_SPOTS (same bearings) with back corners within 58.5 (pink kerb 57 to 60, winter light strands start r 59.5 at 6.4 high, gap bearing +-6 deg), BACK_GAP 0.5, BACK_RINGS sized so the inner rim is 42+: Codes and Advent 5.8, Feedback 5.5, EventBooth 5.15, Stall 4.4 (deep body, smallest).
- Pet Stall moved 2.9 out: buy reach is from Spot_Stall (20), ring far edge stays within 12.
- Gift (free pet stand) left out: issue 3592 owns it; its ring reaches r 35. With its front 3.9 and back 4.8, it needs about R 53.7 and a ring near 4 to clear 42.
- Spec trap: CFrame is not in the test runner, so spotFrame cannot be run there.
- Pictures: shared folder work/3598-ring-back/.
