# Cat ideas from Catch a Cat Cafe: Epic and above (issue 1770)

Source: Derek's own game, repo derekburnz/Cat-Cafe, `games/cat-cafe/src/shared/Catalog.luau` and `assets/cat-cafe/rbx/`. Read on 2026-12-06. 56 cats are Epic or above: 25 Epic, 13 Legendary, 14 Mythical and 4 Secret.

Pictures: `cat-cafe-epic-plus-1.png` (alley, park, neighbourhood, woods) and `cat-cafe-epic-plus-2.png` (sewer to castle), drawn from the Cat Cafe model files with our renderer.

## What carries over

Clean a Cat's cats come from a generator that grew out of Cat Cafe's (`cats.py`), so a coat (fur colours, pattern, forehead mark, socks, tail tip, mane, ears) carries over as one spec entry and gets its clean, dirty, loaf and lite models from the build. A hat or a held prop does not: the bow sits on the head, mud sits on the fur and the wash camera is close, so a prop either hides the bow or needs its own mud rule. A cat known only by its prop needs a redraw as a coat.

Already in Clean a Cat from this list: Jade (Jade Guardian), WhiteTiger, Rosette (the Snow Leopard idea) and Bathtile (the Mosaic idea). Phoenix, Moonstag and Djinn also came from Cat Cafe, in issue 527.

## My picks, best first

| Pick | Cat Cafe cat | As a Clean a Cat coat | Work |
|---|---|---|---|
| 1 | Water Cat (Mythical, waterpark) | Clear sky blue fading to pale, cream bubbles on the flanks, a drop on the brow. The spa's own theme. | Spec only |
| 2 | Wisp (Mythical, woods) | White with a pastel rainbow mane and tail tip and a small butter horn: a unicorn cat. | Spec plus a small horn part, set forward of the bow |
| 3 | Peppermint Swirl (Secret) | White with red and mint stripes turn about, a swirl on the brow. | Spec only |
| 4 | Toadstool (Epic, woods) | Cream with a red crown and back patch dotted cream. | Spec only (patches and spots) |
| 5 | Firefly (Epic, woods) | Dark brown with a glowing butter tail tip and ear tips. | Spec only, the glow follows our Neon rule |
| 6 | Harvest Moon (Mythical) | Night blue with a big gold moon on the brow and gold socks. | Spec plus a moon mark |
| 7 | Maple Leaf (Legendary) | Orange fading to red with a gold leaf on the brow and a red tail tip. | Spec plus a leaf mark |
| 8 | Pharaoh Cat (Legendary, desert) | Black with gold and blue bands, gold cuffs. | Spec only |

Later, each needs new geometry and a mud rule: Dragon Knight (horns and wings), Golem Cat (stone plates; the plate code is already in `cats.py`), Fairy Cat (wings), Queen Cat (crown).

Not picked: cats that are a hat or a prop on a plain coat (Taxi, Bandit, Ninja, Jazz, Sleepy, Duckling, Balloon, Gardener, Postie, Gnome, Comet, DJ, Wizard, Fancy, Astro, Chonk, Marshmallow, Nutcracker, Gears, Glimmer, Bottlecap King, Clown, Water Gun, Coaster, Knight, Mage), and cats too close to one we have (Scarab and Eclipse to Jade; Ice and Blizzard to Water; Sugar Plum to LilacCloud; Northern Lights, Silent Night and Star Topper to Aurora and Stardust; Cranberry to Djinn; Mirage, Sphinx, Gargoyle, Mistletoe and Old Oak add little as coats).

Assumption while Derek is away: the eight picks above are the list. A new cat needs Design's name and rarity and Gameplay's catalogue row, so models are built when Design agrees the list.

## The full list

| Area | Rarity | Cat | Pattern | Parts | Already ours |
|---|---|---|---|---|---|
| alley | Epic | Taxi Cat | stripes | 113 |  |
| alley | Epic | Bandit Cat | stripes | 99 |  |
| alley | Legendary | Ninja Cat | solid | 86 |  |
| alley | Mythical | Jazz Cat | stripes | 96 |  |
| park | Epic | Sleepy Cat | points | 88 |  |
| park | Epic | Duckling Cat | patches | 88 |  |
| park | Legendary | Fairy Cat | patches | 171 |  |
| park | Mythical | Balloon Cat | patches | 89 |  |
| neighbourhood | Epic | Gardener Cat | patches | 115 |  |
| neighbourhood | Epic | Postie | solid | 91 |  |
| neighbourhood | Legendary | Gnome Cat | patches | 110 |  |
| neighbourhood | Mythical | Comet | solid | 142 |  |
| woods | Epic | Toadstool | spots | 125 |  |
| woods | Epic | Firefly | solid | 102 |  |
| woods | Legendary | Old Oak | solid | 125 |  |
| woods | Mythical | Wisp | solid | 87 |  |
| sewer | Epic | Gears | solid | 159 |  |
| sewer | Epic | Glimmer | solid | 89 |  |
| sewer | Legendary | Bottlecap King | solid | 118 |  |
| sewer | Mythical | Eclipse | solid | 117 |  |
| desert | Epic | Scarab Cat | gradient | 75 |  |
| desert | Epic | Mirage Cat | gradient | 86 |  |
| desert | Legendary | Pharaoh Cat | solid | 105 |  |
| desert | Mythical | Sphinx | solid | 94 |  |
| ruins | Epic | Gargoyle Cat | solid | 108 |  |
| ruins | Epic | Mosaic Cat | patches | 106 | Bathtile (same idea, our colours) |
| ruins | Legendary | Golem Cat | solid | 97 |  |
| ruins | Mythical | Jade Guardian | gradient | 99 | Jade |
| snowy | Epic | Snow Leopard Cat | spots | 134 | Rosette (same idea, our colours) |
| snowy | Epic | Ice Cat | gradient | 95 |  |
| snowy | Legendary | White Tiger Cat | stripes | 105 | WhiteTiger |
| snowy | Mythical | Blizzard Cat | gradient | 137 |  |
| waterpark | Epic | Clown Cat | spots | 84 |  |
| waterpark | Epic | Water Gun Cat | solid | 81 |  |
| waterpark | Legendary | Coaster Cat | stripes | 112 |  |
| waterpark | Mythical | Water Cat | gradient | 131 |  |
| castle | Epic | Knight Cat | points | 90 |  |
| castle | Epic | Mage Cat | gradient | 99 |  |
| castle | Legendary | Queen Cat | patches | 135 |  |
| castle | Mythical | Dragon Knight | solid | 141 |  |
| alley | Epic | DJ Cat | solid | 76 |  |
| alley | Mythical | Wizard Cat | solid | 123 |  |
| park | Epic | Fancy Cat | solid | 85 |  |
| park | Mythical | Astro Cat | gradient | 94 |  |
| neighbourhood | Epic | Chonk | solid | 96 |  |
| neighbourhood | Legendary | Marshmallow | solid | 99 |  |
| alley | Epic | Cranberry | spots | 92 |  |
| alley | Legendary | Maple Leaf | gradient | 138 |  |
| alley | Mythical | Harvest Moon | gradient | 140 |  |
| alley | Epic | Mistletoe | patches | 109 |  |
| alley | Legendary | Sugar Plum | gradient | 143 |  |
| alley | Mythical | Star Topper | gradient | 157 |  |
| alley | Secret | Peppermint Swirl | stripes | 164 |  |
| alley | Secret | Nutcracker | solid | 121 |  |
| alley | Secret | Northern Lights | gradient | 160 |  |
| alley | Secret | Silent Night | gradient | 176 |  |
