---
name: wall-fill
description: Back wall mint patch from the walled-in VIP doorway (issue 3665, wallFill, PR 3667)
---
- Derek 2026-12-20 8:08 AM: "back of store still shows a little bit of the wall miss designed and not smooth all across like cat hotel colors sneaking in" (picture: teal wainscot patch with 4 grooves under the paw picture).
- Cause: CleanACat_Area_VipDoorFill (closes the old VIP doorway) is drawn by StationService in plot.Stations, not as a plot child, so SpaPlain (solidWalls) and SpaInside (looks) never painted it; its cream body also shows under a look (skins only cover plot `_Wall` parts).
- Fix PR 3667, switch wallFill (off): server/Util/SpaFill.luau finds it; SolidWallRules.fillPaint (inside paint only, never the pink band or the hotel wing lining on its back); SpaPlain paints it each redraw; SpaInside skins its body, paints faces even on the no-change key path, drops it from blockers.
- Thin vertical lines in the same picture are the back wall's 0.5 wide pilasters (_Shell_Decor), left as designed.
- Measuring method without Blender: parse assets/clean-a-cat/rbx/<model>.model.json part boxes (plot frame: Roblox x = -Blender x, z = Blender y; back wall inner face z 32 on the walk-in plot). Not seen in Studio.
