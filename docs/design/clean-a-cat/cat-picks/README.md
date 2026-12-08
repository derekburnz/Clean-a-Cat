# Our cats beside Catch a Cat Cafe's: keep and upgrade picks (issue 2353)

Research for Derek's ask of 2026-12-08: "send an image with a list of all of our cats in our current game and their pictures ... a lot of the cats in the Catch-A-Cat game might be higher quality." The picks feed the model queue. Nothing here changes the game.

## The sheets

Every tile is drawn from the game's own Part model file (`assets/clean-a-cat/rbx/*.model.json`, and Cat Cafe's `assets/cat-cafe/rbx/`) with `assets/clean-a-cat/blender/rbx_render.py`: one camera, one light, one scale, walking pose. Full size PNGs are in the shared folder `notes/cat-contact-sheet/`.

1. [Every cat in our game](1-our-cats.jpg): 109 cats by rarity and 32 pets.
2. [Each of our cats beside the closest Cat Cafe cat](2-ours-beside-cat-cafe.jpg): the same name where both games have it (24 cats), else the nearest coat colours and pattern in a like rarity (`pairs.json` in the shared folder).
3. [Every Cat Cafe cat](3-cat-cafe-cats.jpg): 146 from the Cat Cafe repo and 8 more that only the Asset Library holds.

## What the sheets show

- **The body is the same.** Our `cats.py` is a port of Cat Cafe's, so head, legs and face match. No cat needs a redo from nothing.
- **Our Common and Uncommon cats are plain recolours.** 48 of 49 have no prop and one silhouette. Cat Cafe's Commons got a makeover (its issue 2739): a hip bag, hat, scarf or collar each, curled and thick tails, bigger eyes, and bodies of different builds (chubby, short legged, fluffy, fold ears).
- **Cat Cafe spends more parts per cat.** Average parts per walking cat, ours then Cat Cafe's nearest rarity: Common 37 and 52, Uncommon 40, Rare 46 and 66, Epic 55 and 70, Legendary 70 and 87, Special 98 and 87 to 109 (Mythical, Secret).
- **Options Cat Cafe's generator has and ours never uses:** `bag` (20 cats), `scale` (15 cats, a bigger or smaller cat), `short_legs`, `sphynx`, and `body_scale` on 28 cats where we use it on 3.
- **From Rare up we hold our own.** Most of our Rare, Epic, Legendary and Special cats have their own head and back pieces and read as well as Cat Cafe's. A few rare ones are smaller and plainer than their Cat Cafe twin.

## Picks

Upgrade means: take the Cat Cafe cat's parts or build (named after the arrow) and change them slightly, keeping our coat colours and name. Keep means leave as is. Judged from sheet 2 at sheet size, with five donors picked by eye from sheet 3 where the automatic match was poor; the model thread checks each close up before a swap.

| Rarity | Keep | Upgrade | Redo |
|---|---|---|---|
| Common (25) | 1 | 24 | 0 |
| Uncommon (24) | 0 | 24 | 0 |
| Rare (24) | 18 | 6 | 0 |
| Epic (12) | 11 | 1 | 0 |
| Legendary (12) | 7 | 5 | 0 |
| Special (12) | 9 | 3 | 0 |
| All (109) | 46 | 63 | 0 |

### Common: upgrade 24, keep Suds
Reason: plain recolours, no prop, one shape. Give each one small spa or coat themed piece and its own build, copied from the Cat Cafe cat named.
Acorn > Acorn, Bean > ForestCat, Biscuit > Biscuit, Button > Smoke, Cocoa > Torch, Cotton > Snowball, Dusty > Dusty, Freckle > Popcorn, Ginger > Ginger, Inky > Socks, Marshmallow > Marshmallow, Misty > Bubbles, Mittens > Mitten, Muffin > Tabby, Noodle > Pinwheel, Oatmeal > Cream, Pebble > Pebble, Pepper > Pepper, Pickle > Moss, Pumpkin > Tabby, Smudge > Mitten, Socks > Socks, Sooty > Smoke, Waffle > Acorn.
Keep: Suds (the mascot, already has his collar and is in the store art).

### Uncommon: upgrade 24
Reason: same as Common, and an Uncommon should read a step above a Common at a glance.
Bandit > Bubbles, Bramble > Bramble, Butterscotch > Tabby, Caramel > SnowBoots, Checkers > Calico, Cinnamon > Dune, Dapple > Tinsel, Domino > Calico, Fudge > Brownie, Hazel > Torch, Honeycomb > Cornstalk, Latte > Cream, Marmalade > Rusty, Nutmeg > Ski, Patches > Calico, Peaches > Pinwheel, Ripple > Puddle, Saffron > Rusty, Sandy > Sandy, Smoky > Pebble, Stormy > Rogue, Truffle > Mosaic, Tux > Tuxedo, Zigzag > Pipes.

### Rare: keep 18, upgrade 6
Keep (each has its own head or back piece that reads): Bluebell, Blueberry, Bubblegum, Cherry, Frosty, Jellybean, Lemondrop, Mintleaf, Mossy, Opal, Peacock, Plum, Rosebud, Sapphire, Seashell, Snowdrop, Sorbet, Sprinkles.
Upgrade (plain beside the rest of the row): Amber > Crumpet, Copper > Gingerbread, Coral > Taffy, Lavender > Persian, Marble > Tinsel, Toffee > Siamese.

### Epic: keep 11, upgrade 1
Keep: Aurora, Candyfloss, Firefly, Galaxy, Maple, Mocha, Peppermint, Seafoam, Splash, Tigerlily, Toadstool.
Upgrade: LilacCloud > Ragdoll (take the fluffy bigger build; ours is small for an Epic).

### Legendary: keep 7, upgrade 5
Keep: Comet, Ember, Pharaoh, Rainbow, Starcoat, Sunbeam, Wisp.
Upgrade: Glacier > Blizzard and Lullaby > Blizzard (the halo ring and bigger build), HarvestMoon > HarvestMoon (Cat Cafe's big moon disc), Cosmo > Midnight and Thunder > Rogue (dark coats with small pieces; they read as plain black cats at phone size).

### Special: keep 9, upgrade 3
Keep: Bathtile, Clockwork, Djinn, Lantern, Moonstag, Prism, Rosette, Sherbet, Stardust.
Upgrade: Phoenix > Phoenix (the ray fan and lit eyes), Jade > JadeGuardian (the bigger build and crown), WhiteTiger > WhiteTiger (the bigger build and cape).

### Pets (32)
Keep. They already carry the most pieces. Derek's separate ask ("make the pets in our game just a little bigger") is a number in code, not a model change.

## Rules for the upgrade work
- Every cat has five model files that must change together: walking, `_Sit`, `_Dirty`, `_Dirty_Sit` and the loaf models. Mud pieces are placed by rays on the built cat (`dirt.py`), so a new build or prop needs the dirty models rebuilt and checked.
- A new piece must leave the face clear and stay inside the tub view (style guide section 11).
- Part budget: a cat up to 50 parts today. The upgrades need the Common and Uncommon budget raised to about 55; the carrier cat stays light.
- Index portraits are rendered from the models, so each batch re-renders and re-uploads its portraits (group owned).
- Contact sheet before any swap, as issue 2353 asks: render the batch with the same tile script beside the old cat.

## Follow-up model issues (drafts for Sync-Agent to file)
All: area model, not simple, Blender skill package required (blender-core, blender-asset-qa, blender-game-optimization, blender-retopology-uv, blender-export-pipelines, blender-to-roblox, asset-pipeline), effort high. Files: `assets/clean-a-cat/blender/cats.py`, `props.py`, `dirt.py`, `loaf.py`, `ui_renders.py`, the cats' files in `assets/clean-a-cat/rbx/` and `exports/`, `docs/art/style-guide.md`. One at a time, in this order.
1. **Port Cat Cafe's cat makeover options to our generator.** Bring `bag`, `scale`, `short_legs` and the wider `body_scale` use from Cat Cafe's `cats.py` into ours, with spa themed bag contents. No cat changes yet. Done: one test cat built in all five files, gates pass.
2. **Upgrade the 24 Common cats** to the donors above. Depends on 1.
3. **Upgrade the 24 Uncommon cats** to the donors above. Depends on 1.
4. **Upgrade 7 Rare and Epic cats** (Amber, Copper, Coral, Lavender, Marble, Toffee, LilacCloud).
5. **Upgrade 8 Legendary and Special cats** (Glacier, Lullaby, HarvestMoon, Cosmo, Thunder, Phoenix, Jade, WhiteTiger).
Each: done means the new sheet beside the old, dirty and loaf models rebuilt, portraits re-rendered and uploaded, gates pass, no switch needed (a look change to cats already in the game).
