# Pet accessories (not hats)

Issues 2993 (claim), 2994 (models), 2995 (game), 2996 (pictures). Switches `petAccessories` and `accessoryPacks`, both off by default.

## Hook
Derek, 2026-12-13: "add more cat accessories/cosmetics that are not just hats". A pet can now wear a hat or collar, glasses and something on its back at the same time, so dressing up a pet has more to it than one hat.

## Slots
| Slot | Kind (PassWearRules) | Player attribute | Pet spot | Items |
|---|---|---|---|---|
| Head or neck (as before) | outfit | PetOutfit | OutfitHead, OutfitNeck | hats, collars, scarves |
| Chest (in the outfit slot) | outfit | PetOutfit | OutfitChest | Bandana, Bell collar |
| Face | face | PetFace | OutfitFace | Round glasses, Heart shades, Snow goggles |
| Back | back | PetBack | OutfitBack | Explorer pack, Fairy wings, Cozy cape |

Face and back pieces are made at cat size and sized by the pet's `OutfitScale`. A back piece takes the place of the pet's own back prop (`_Prop2`), as a hat takes the head prop. A pet without the spot wears nothing there.

## Where they come from
- Winter Bells: Snow goggles 700 bells, Cozy cape 900 bells in the booth shop (and as presents). While the snow globe runs they sit on its shard card at 100 and 150 shards. They are never in the roll pool, so the odds shown do not change. They count toward the collection bonus like other Winter Bells looks.
- Adventure Pack, 199 Robux: Explorer pack, Bandana, Round glasses.
- Dreamy Pack, 199 Robux: Fairy wings, Heart shades, Bell collar.
- Packs are developer products, bought once, looks only, never on sale, every item shown on the card before the buy. No luck, no coins.

## Screens
- Looks window: a third tab, Accessories, between Pet outfits and Spa decor, holding face and back tiles. Each tile wears in its own slot.
- Index: an Accessories chip after Outfits.
- Shop: the two packs on the Packs tab once `accessoryPacks` is on.

## Switches
- `petAccessories`: pets show face and back pieces, the Winter Bells pair is sold, the Looks tab and Index chip show. Off: none of that shows.
- `accessoryPacks`: the two packs are sold. Held on dev until their products and card pictures exist.

## Uploads Derek does
- Make the two products: store-setup.yml on dev (then live on his word).
- The accessory models are Part built and ship with Rojo (no upload). Only the Looks, Index and pack card pictures from issue 2996 go through the image upload gate; until then the tiles show their fallback glyphs.
