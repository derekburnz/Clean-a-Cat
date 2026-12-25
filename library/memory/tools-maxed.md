---
name: tools-maxed
description: Bow row gone from the Tools tab (toolsMaxed, 4013) and steeper tool prices (toolSteep, 4014), PR 4040
---
- Derek 2026-12-22 5:28 PM ET: "bow upgrade in tools dissapeared ..." and "also make tools upgrades (later ones especially more expensive)". Two off switches, one PR 4040.
- Cause: builtGone hides every finished row not marked maxed; toolRows marked only the hand tools, so owning the Golden bow (bought or a gift) hid the bow row. Not checked against his save; read from code. The Brush had the same hole at level 2 with washPace off.
- Rule: a new row in the Tools tab must set `maxed` at its top level or it vanishes.
- Prices live in ToolRules.STEEP_PRICES and BowRules.STEEP_PRICES, read only through priceOf. Table and reasons in tuning.md 6a. All together 13,680 to 56,930 coins. Income used (about 8,400 to 12,000 coins an hour) is an estimate from tuning.md 24, not measured.
- Thread's picks: bows go up too (same tab); first Sponge buy stays 30.
- prepush --screens took about 17 min for a BuildWindow change (counts as WIDE).
