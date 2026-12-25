---
name: cat-bubbles
description: Cat face bubbles over counter cats (issue 3286, tagAlways, PR 3374): design, limits
---

- Derek 2026-12-16 8:46 AM ET: "always show cat bubbles of what the cats are when in spa area but make them smaller further away you are also they seem a little too big up close". These are the world face tags over waiting counter cats (UI/RarityTag, RarityMarkRules, CounterCardController), not HUD faces (HUD cat bubbles stay gone, Derek 2026-11-26).
- Switch tagAlways (needs rarityMark): far distance 80 studs (was 32; my pick for "spa area", town stays clear), never mode "none", size by camera distance: 0.85 up to 16 studs, then 1/distance, floor 0.45. Numbers in RarityMarkRules (NEAR_SCALE, NEAR_STUDS, MIN_SCALE, SPA_FAR): tune there if Derek wants bigger or smaller.
- Limits: the heart bar still hides past 32 studs, so far off the face shows alone. Not seen in the game yet; only a drawn size sheet (shared folder work/3286-cat-bubbles/). The cloud UI gate cannot draw world BillboardGuis.
- Trap: prepush.sh --full dev-state UI gate ran over an hour on a cloud thread without finishing (2026-12-16); quick set passed.
- Derek 2026-12-17 6:39 PM ET: "also make the bubbles at least 2x bigger". tagAlways is on live (v96), so a new switch tagBig (issue 3492, PR 3497, needs tagAlways): scaleAt(distance, big) times BIG_BY 2 (1.7 near, floor 0.9). Room check scales too, so close cats drop to the small face sooner.
- Derek 2026-12-21 9:33 AM ET: "dont move the circles up and down when cat stands/lies down". Switch tagSteady (issue 3743, PR 3755): card and tag hang from an invisible TagSteady part at the Body's rest place (CatMotion.rest), not the Body that idle poses lower.
- Derek 2026-12-21 10:02 AM ET: bubble over an empty counter mat after join. Cause read from code: CounterCrate.step keeps a "before" cat hidden while its customer is over 0.25 studs off WalkTo, but the card shows 20 s past ready (cardShows). Switch crateLateOut (issue 3784, same PR 3755) settles the cat then. Not reproduced in Studio.
- Star over special visitors (issue 3281, starOnly) is on the visitor, in Effects/VisitorArrival; no shared files with this.
- Derek 2026-12-22 9:38 AM ET: "cat bubbles show too far away outside spa". Switch tagInside (issue 3875, PR 3908): shown only under the own spa's roof (OwnRoof, as doorMarks), gone 0.4 s after leaving.
- Derek 2026-12-22 9:45 AM ET: "cat bubbles are still not all at the same height". Cause: CounterCardRules.slimLift raised every second counter place on purpose (not the pose, tagSteady was fine). Switch tagLevel (issue 3911, same PR 3908): no lift, bars get narrower where cats are close on screen. Neither seen in the game yet.
