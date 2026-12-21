---
name: wear-pictures
description: CatPass Outfits and themes page stand-in pictures (issue 3778, wearPictures, PR 3796)
---
- Derek 2026-12-21: "lots of decor images missing": CatPass wear page tiles drew the cat head (outfits) and hammer (walls).
- Audit: every outfit, wall and accessory already has an uploaded id in HUD/Icons.luau. Nothing to draw.
- Cause: CatPassViewRules iconOf searched the season's tracks as they are now; the Christmas Pass swaps those levels for Winter Bells items, so it missed and fell back to the row picture (Pets, Build). Owned pack and coin looks hit the same fallback.
- Fix, switch wearPictures: iconOf uses CosmeticsViewRules.icon (Looks window rule). wardrobe takes optional isOn for tests (cloud test shim has no SetAttribute, and LiveFlags.setOverride errors there).
- Lesson: before redrawing "missing" pictures, check the Icons id exists and how the window picks the name.
