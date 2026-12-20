---
name: advent-look
description: Advent doors varied and bigger (issue 3506, adventLook, PR 3534): design, sizes, gate traps
---
- Derek 2026-12-17 6:47 PM ET: "the advent calendar rewards look repeating too much update them to look better and not nearly as small or the menu size".
- Switch adventLook (off, client only). AdventViewRules.look: coins as a heap of 1, 2 or 3 coin pictures (<=200, <400, >=400); two-prize doors get a second picture (12/23 soap, 12/22 Snow Crate with snowCrate, 24 coins); 5 festive colours for shut doors. Pictures 60% of a door. Short screen: the top line is a column beside the doors.
- Not used: ShopCoins2x/3x pictures print "2x"/"3x" (reads as a boost). No textless coin stack, bag or chest is uploaded; a real one would need a Blender render and an upload.
- Sizes: phone doors 46.5 to 69 px, A06/small phone 44 to 52/55 px.
- Traps: UIGridLayout wraps by width, not by the layout's columns: set FillDirectionMaxCells. The room reserve under 140 design px puts the X over the coin pill on `phone` without dev switches (closecoins). Gate SVG shows picture boxes as dashed rects; a preview with real PNGs swapped in by draw order is quick (assets/clean-a-cat/ui/icons/).
- Pictures: shared folder work/3506-advent-look/.
