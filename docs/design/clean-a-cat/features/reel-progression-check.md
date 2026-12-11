# Progression check against a dev reel (issue 2914, 2026-12-11)

Derek shared an Instagram reel (2026-12-11): "go through this video to see where we can learn from it and make changes take whats useful". It is an 87 second talk by a Roblox developer over gameplay of a winter tycoon, ending in an ad for an asset market. Read in the browser, captions frame by frame. Its lessons, in our words:

1. **The progression loop is the secret.** Every action earns money, money buys upgrades, upgrades let the player do more and earn more.
2. **The first ten minutes must be frictionless.** The first one or two upgrades come almost at once; a level bar fills about once a minute through the first ten minutes.
3. **Each upgrade should open something new,** not only more of one number. A game where upgrades are only "more strength" or "more speed" loses players fast; new abilities, pets, areas and enemies give the feeling of finding things.
4. **Diversify the actions and the upgrade lines** (base, items, pets), so the player is never down to one way to earn.

## What Clean a Cat already does
- Loop (1): every wash pays coins, a tip and stars; coins buy tools, helpers, builds and bows; helpers and builds bring more cats.
- First ten minutes (2): the goal path (tuning.md section 11c) gives about ten goals in the first ten minutes, each with a picture, a count and coins: first wash, Jo at about 1:45 with the opening gift, a play gift at 2:00, Bubble Soap, the Second Tub, the check in, the special visitor at 4:00, a crate, a pet for Jo, then the Waiting Chairs and Wood Counter. The Getting Started card shows "Goal N / 26". This matches the reel; no change.
- New things (3): pets, special visitors, the Cat Index, spa tiers that open new build rows, the Cat Hotel.
- Several lines (4): tools, bows, helpers and their levels, builds, pets, Index bonuses, quests.

## Gaps
- **Minutes 10 to 30 open nothing new.** After the Wood Counter, the path asks "Wash 5 cats", "Wash a dirty cat" and "Claim a Cat Index reward" before Jo level 2 and Spa Tier 2 (30 to 60 minutes). These are the reel's "more of the same" stretch.
- **The tool line is nearly empty.** tuning.md section 6 plans Sponge, Brush, Tweezers, Shower, Dryer and Nail Clipper with two levels each, but `ToolRules.TOOLS` has only Bubble Soap and Pro Brush, and Pro Brush is held on dev. A player's cheapest, most frequent upgrade (the tool in their hand on every cat) ends after 30 coins. And a level that is only "15% quicker" is exactly the stat-only upgrade the reel warns about.

## Changes (one issue each)
| Issue | Area | What |
|---|---|---|
| #2915 | gameplay | Switch `toolLevels`: Brush, Shower and Nail Clipper levels 2 and 3 at section 6's prices (Bubble Soap stays the Sponge's level 2 at 30), each about 15% quicker (`tool.levelSpeed`). With it on, the goal "Wash 5 cats" becomes "Upgrade the Brush" (Brush level 2, 120 coins, pays 25) in the same place in PATH, so a saved goal index never moves and minutes 10 to 30 open a new tool |
| #2916 | model | Each tool level looks different in the hand and on the board (level 2 coloured trim, level 3 gold trim and a small shine), made with the Blender skill package, so an upgrade is something new to see |

Tweezers and Dryer wait: the wash today has no tweezers or drying step (StepWords stages: scrub, brush, bath, claws, perfume).

## Not taken
- A separate player level and XP bar: the goal card already does that job, and a second bar would crowd the HUD Derek trimmed on 2026-12-08 (hud-layout.md).
- New enemies or areas to fight in: out of scope (no fighting, gdd.md).
