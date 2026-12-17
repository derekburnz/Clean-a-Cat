---
name: cat-bubbles
description: Cat face bubbles over counter cats (issue 3286, tagAlways, PR 3374): design, limits
---

- Derek 2026-12-16 8:46 AM ET: "always show cat bubbles of what the cats are when in spa area but make them smaller further away you are also they seem a little too big up close". These are the world face tags over waiting counter cats (UI/RarityTag, RarityMarkRules, CounterCardController), not HUD faces (HUD cat bubbles stay gone, Derek 2026-11-26).
- Switch tagAlways (needs rarityMark): far distance 80 studs (was 32; my pick for "spa area", town stays clear), never mode "none", size by camera distance: 0.85 up to 16 studs, then 1/distance, floor 0.45. Numbers in RarityMarkRules (NEAR_SCALE, NEAR_STUDS, MIN_SCALE, SPA_FAR): tune there if Derek wants bigger or smaller.
- Limits: the heart bar still hides past 32 studs, so far off the face shows alone. Not seen in the game yet; only a drawn size sheet (shared folder work/3286-cat-bubbles/). The cloud UI gate cannot draw world BillboardGuis.
- Trap: prepush.sh --full dev-state UI gate ran over an hour on a cloud thread without finishing (2026-12-16); quick set passed.
- Star over special visitors (issue 3281, starOnly) is on the visitor, in Effects/VisitorArrival; no shared files with this.
