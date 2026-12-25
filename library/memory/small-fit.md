---
name: small-fit
description: Small phone fixes in Gifts, Index, Quests, Shop, CatPass (issue 3888, smallFit)
---
- PR 3961 (2026-12-22), switch smallFit, client only. Where the code is: repo library/_shared/code-map/small-fit.md. Pictures: shared folder work/3888-small-fit/.
- Key finding, from the Studio captures: a UIScale does not scale UITextSizeConstraint, so Kit.minText words draw at 19 real px on a phone in Studio while the UI gate draws 14. A name can look whole in the gate and lose its second line in Studio. Check the boxes, or use Kit.shrinkToFit or SmallFit.keep.
- Index and Quests take the full height only on very short phones (under 470 design px high, so 705 x 338). At 667 x 375 and up they keep their height.
- Not yet looked at in Studio on the 705 x 338 device after the fix (as of 2026-12-22).
- Gate: a scene can move the event clock to the Christmas Pass by setting game.GameId to the dev id and ChristmasRules.SHIFT_ATTRIBUTE (scene file SmallFit.luau).
