---
name: shard-fit
description: Snow Globe shard Buy? confirm fit at Largest text (issue 3852, shardFit) and GiftFirst gate leak
---
- Issue 3852, switch shardFit (client, off by default). Shard tiles are CLEAR.short 140 design px on phones (not 172). "Buy?" face draws 128 (PAD 22 + badge 48 + GAP 6 + word 52); SureButtonRules.width adds EDGE and OUTLINE (strokes drawn outside AbsoluteSize) plus SLACK 1.2, so it said 145 and dropped the word everywhere.
- Fix: SureButtonRules.faceWidth (face only, TILE_SLACK 1.1) via keepsWord(..., snug=true); GachaWindow passes c.tile, true. Word kept at normal size, dropped from Large up.
- Gate scene SureCleanGlobeShard now also fails if the word is lost at text scale 1 (Comfort.textScale).
- Local check: temp DEVSTATE profile comfortlargedev (textSize Largest) in uigate-checks.mjs, revert before commit.
- Order leak: GiftVerifyOwned leaves an owned gift; TabRowStillGiftFirst now calls h.UI.setGift unclaimed itself.
- Trap: --jobs default with 19 sizes OOMs; use --jobs 4. StyLua not on PATH in a fresh cloud box; prepush uses the pinned one.
