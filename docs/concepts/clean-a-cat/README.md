# Clean a Cat concept pictures

Pictures a guide points at: the style guide, the icon pages and the build scripts. `previews/` has one picture per model and the `sheet_*.png` files are the build's own contact sheets (`build_all.py --render`).

**What belongs here.** A check sheet, a before and after or a playtest capture for one issue goes in the shared folder `work/<issue>-<name>/`, or on the pull request. It comes here only when a guide page names it, and goes when nothing names it any more (issue 5012 took out the 234 that nothing named). Git history keeps every deleted picture: `git log --diff-filter=D --name-only -- docs/concepts`.

Most pictures are explained in the guide that names them (`git grep <file name>`). The rest, one line each: file, what it shows, date.

- `sheet_cats.png`: the ten Cat Index cats, each walking then sitting, Bubble Pastel coats on the library cat body. 2026-11-23.
- `previews/CleanACat_Cat_<Name>[_Sit].png`: one three-quarter preview per cat model from `build_all.py --render`. 2026-11-23.
- `sheet_dirty.png`: the ten cats dirty, walking then sitting: 20 mud blobs and 6 tangles each, as a customer brings them. 2026-11-23.
- `previews/CleanACat_Cat_<Name>_Dirty[_Sit].png`: one preview per dirty model. 2026-11-23.
- `sheet_spa.png` and `sheet_items.png`: the wash tub, and the hand tools and bows (three sponges, the brush, three bows). 2026-11-23.
- `2026-11-23-tub-scene.png`: dirty Smudge sitting in the wash tub at `ScaleTo(1.5)` with the starter sponge beside it, from about the player's camera. 2026-11-23.
- `2026-11-23-groom-sheet.png`: grooming at scale next to a stand-in avatar: the rinsed grey cat with its tangles (the brush beside it), fluffed after the brush, then with the pink, mint and sky bows. 2026-11-23.
- `2026-11-23-stations-sheet.png`: the #18 stations, each with an avatar beside it: the plain brush table with a tangled cat, the upgraded table (cushion and brush rack) with a fluffed cat, the hood dryer with a cat on its stool and the build pad with a stray watching. Cats at the stations' 1.5 scale. 2026-11-23.
- `2026-11-23-builder-kitten.png`: the builder kitten on a build pad, in its hard hat, with the hammer in its right paw and the toolbox beside it, and an avatar for scale. 2026-11-23.
- `2026-11-23-vip-locked.png`: the locked VIP Room seen from inside the graybox spa. An avatar stands at the closed door with its crown and sign, and the tarp over the scaffold rises above the back wall. 2026-11-23.
- `2026-11-23-vip-building.png`: the VIP Room while it is being built, seen from above the back yard. The tarp is pulled back on one side, showing the wooden frame and the half-built pink walls. 2026-11-23.
- `2026-11-23-cat-index-sheet.png`: the first Cat Index in its order. Each of the ten cats sits on a tile in its rarity colour (grey Common, green Uncommon, blue Rare, purple Epic, gold Legendary), clean in front and dirty behind, with dusty mud on the dark fur. Each column is about phone index card size. 2026-11-23.
- `2026-11-23-later-stations.png`: the #23 stations, each with an avatar beside it: the bubble bath with a cat in the foam under the spout, and the pawdicure with a cat on the cushion showing its long white claws. Cats at the stations' 1.5 scale. 2026-11-23.
- `2026-11-24-icon-blends.png`: the two HUD icon blends side by side on the phone HUD (844 x 390) with the six icons at 64 and 48 px: A, ours mixed with Phosphor two tone (flat), and B, ours mixed with Derek's library (3D renders). Derek picked B for now (#185). 2026-11-24.
- `sheet_pets.png`: the build's own contact sheet of the eight pets, each with all three stars on.
- `2026-11-26-menu-icons.png`: the check sheet for six more pictures in the HUD set (#527): Quests, Shop, Pets, the crate, the bow and Helpers, each at 256 px and at 64, 52, 48 and 36 px on cream, mint, pink and ink, then in a row with the pictures already in the game.
- `2026-12-09-counter-wall-2579.jpg`: the check sheet for #2579, the walk-in spa's wall counter (switch `counterWall`). The counter from the lobby and from the wash floor with no tier (3 places) and at Wood (4), Painted (5), Marble (6) and Gold Marble (6), customers and cats at the first and last place, and the room from above. Drawn from the Part models by `library/areas/model/tools/counter_wall_sheet.py`.
- `2026-12-22-expedition-guide.jpg`: the cat on the Expedition check-in before and after #3909 (switch `expeditionGuide`), a customer beside it for scale, then the new guide from the front, the side and behind. Drawn from the Part models. 2026-12-22.
