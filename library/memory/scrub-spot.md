---
name: scrub-spot
description: Scrub clears only the patch touched (issue 3347, switch scrubSpot): Derek's call, cause, design, numbers
---
- Derek 2026-12-16 9:24 AM ET: "the dirt section should not just fully go down whenever someone scrubs anywhere it should be they have to scrub the section". Issue 3347, switch scrubSpot, same PR as the filthy coat redo (issue 3348, memory filthy-coat).
- Cause: a tub cat is about 1.8 wide and 2.6 tall (studs, scale 1.5); `rubAt` rubbed every patch within the sponge's whole reach of the touch (1.04 starter with scrubFair, 1.4 Bubble Soap, 1.52 Super and Golden Sponge), so one spot took mud down over half the cat. Level 4 cakes nested in their mud piece made it worse. The grime film faded by the share of mud left on the whole cat.
- Design (shared/ScrubSpotRules.luau): a patch is rubbed when the touch is on one of its parts or within MARGIN 0.35 of the sponge's reach of one (0.36 studs starter, 0.53 best), so better sponges stay wider. A patch needs NEED 0.6 of the old rubbing (2.6 becomes 1.56 studs), never under 1.1 sweeps across it. scrubReach's low band kept (paw mud under water rubbed from the leg above). mudSight uses the margin as the in-sight distance so the cat still turns to show mud. The film fades per coat part by the mud within 0.45 studs of it (GrimeCoat tubSpots, BrushShine.setGrimeParts).
- Kept on purpose: the rest still pops at the bar's 90 percent (WashMeter.FULL_AT, the owner's 2026-11-25 call "hit full around 90% so people don't have to get it perfect"): at most 2 of 20 patches. If Derek wants every patch scrubbed, pass fullAt 1 for the scrub step.
- Replay numbers (spec ScrubSpotRules): level 1 steady 7.3 s before, 6.5 s with; child's wobbly 18.7 s before, 21.4 s with. Not yet scrubbed in Studio or on a phone.
- Server: unchanged. The scrub is counted on the client; the server's wash time floor (WashTimingRules, issue 3009) still refuses a scrub reported too fast.
- Trap: the cloud type check rejects `table.insert(t, cframe:PointToObjectSpace(v))` and `(model:GetBoundingBox()).Position` inline; put the value in a typed local first.
