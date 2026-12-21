---
name: paper-behind
description: Pattern wallpapers ragged and gappy, now run full height behind decor (issue 3745, paperBehind, PR 3758)
---
- Derek 2026-12-21 9:33 AM ET: "the wallpapers look kinda buggy and not fully filled now" (Candy stripes picture) and "make sure wall paper lines stay even with decor there just put it behind the decor instead of cutting it off".
- Cause: WallPatternRules built pieces only in cells clear of every wall blocker, so 0.5 wide pilasters (_Shell_Decor, 0.1 out) took whole stripes away (uneven spacing), brackets at y 15.7, wall art and shelves cut stripes short.
- Fix PR 3758, switch paperBehind (off): `pieces(..., behind)` lets a blocker cut only if it stands out less than the pattern face + 0.01; doors and windows still cut. All four pattern looks. PassWearService redraws on a flip.
- Trap: WallPatternRules `clear` tests only a band 0.05 to 0.13 out from the wall face (signed padding), so parts flush within 0.05 never blocked even before.
- Not seen in Studio.
- Same PR 3758, issue 3769, switch counterLooks (off): Derek 2026-12-21 9:48 AM "certain decor like gingerbread counter only show on one side it should change the entire look". Gingerbread model only has front-face fronts; built Counter tiers (CleanACat_Build_CounterWall1-4, blue body) and the counter's end/back/top kept their colours. CounterLookRules + server Util/CounterLook recolour every counter piece (light ones icing, rest biscuit), restored in clearTheme. Catalogue builds are named `<id>_<spot>` (Counter2_SpotCounterWall2).
