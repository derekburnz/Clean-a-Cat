---
name: town-gifts
description: Town gift reveal ending (giftReveal, 3303) and gifts that would not open (giftNoWait, 3304): causes, traps
---
# Town gifts: reveal ending and pickup fixes (Derek 2026-12-16)

Derek's asks, 2026-12-16 about 9:05 to 9:15 AM ET:
- "make the ending bit of the random gift open animation better" (the town gift roll pop-up, UI/TownGiftRoll).
- "certain gifts I find around the map don't open immediately", "some crates just can't be picked up".
- A gift must vanish for everyone the moment someone steps on it; only one player may take it.
- At the day's limit: no ! for that player until the next day, and a "come back tomorrow" note when they touch one.

What was built (issues 3303 and 3304, one PR, one switch each, off by default):
- `giftReveal`: prize lifts out of the strip, pops and settles, glow and one ring in the rarity colour, five stars for rarity (1 Common to 5 Legendary), then name, rarity pill, tick; no tap closes before the tick is in. Timings in `shared/GiftRevealRules.luau`.
- `giftNoWait`: wait between pickups 1 s (was 20 s), pickup check every 0.1 s, a showing pop-up hurries for the next gift, Player attribute `TownGiftsLeft` hides the ! at the limit (`TownGiftRules.markerLeft`), "come back tomorrow" each time a gift is reached at the limit.

Sooner tick and tap to skip (Derek 2026-12-22, issue 3896, switch `giftTick`): "presents around map should pop up the checkmark to clear it faster", "making tapping/clicking in gift menu skip animation". Tick in 2.9 s after the pop-up starts (was 5.6 to 6: the 4.2 s roll was most of it); roll 2.2 s is our pick (`GiftRevealRules.TICK_ROLL`). A tap skips to the prize, the next closes. The goal gift uses the same pop-up; Play gifts use RewardPop, which any tap already closes.

Causes found:
- The gifts that stayed shut were the 20 s cooldown (silent) or the 12 a day cap (note at most once a minute). Gifts stand 30 studs apart, 2 s of walking.
- The server already destroyed the gift in the same step as the pickup and let only the first player take it. Nothing to fix there.
- Still possible: a player idle over 120 s who steps under 4 studs onto a gift is not "active" and cannot pick up. Not changed.

Traps:
- The UI gate's pictures are wireframes (no images, rays not turned). For a picture Derek can read, a drawn HTML preview from the code's timings was made: shared folder `work/3303-gift-reveal/`. Say it is not a game capture.
- `node uigate.mjs --scene` takes a scene's name (GiftRevealLegendary), not the scene file's name.
- Never run StyLua over `tools/cloudcheck/uigate-scenes/`: it reformats 18 other scene files. Format only your own files.
- The pop-up has no sound. A reveal chime needs a new moment in `Moments.luau` (gameplay's file): follow up issue.
- One branch per thread: a second small PR at the same time is not possible, so both issues went in one PR.
