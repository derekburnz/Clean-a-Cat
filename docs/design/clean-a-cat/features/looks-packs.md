# Looks packs (issue 2361, switch looksPacks)

The Shop's top shelf (monetization deep dive, section 4 pick 7). Derek, 2026-12-09: "start it now and release it".

## What it is
Two packs, each bought once with Robux and kept for good. Each holds three looks worn in the two existing cosmetic slots (pet outfit, spa look). Looks only: no coins, no luck, no speed, no collection bonus (paid cosmetics give no luck, Derek 2026-12-08). Nothing random, so no odds.

| Pack | Price | Pet outfits | Spa look |
|---|---|---|---|
| Stylish Pack | 199 Robux | Cool cap (head: ink cap worn backwards, pink brim, gold star), Gold chain (neck: gold beads, big gold star with a pink gem) | Disco spa: night blue bunting and banners, silver trim, pink lights, a mirror ball in the middle |
| Royal Pack | 199 Robux | Tiara (head: silver points, pearls, berry gem), Pearl collar (neck: berry band, pearls, gold heart drop) | Royal spa: berry bunting, banners and beams, white trim, gold lights, a big gold crown in the middle |

Prices sit in the 199 to 799 band the study set, above everything else in the store (449 today). Never on the launch sale, no struck price, no clock, no "best value".

## Why developer products, not game passes
Every Pass promises "every game pass ... and every new pass". A pack is not part of that promise, so it is a developer product. The save records it (`save.packs`) in the same write as the receipt, so it is never lost and never sold twice.

## Where it shows
- Shop: a Packs tab right after Featured (only with the switch on). One card per pack: the pack picture showing all three looks, the name, one line naming what is in it, a gold "3 looks" tag, the price button. Bought: "Yours", moved to the end. Not on Featured. Nothing opens by itself.
- Looks window: a pack's looks appear only once owned; no luck chip. The first outfit and the spa look go on by themselves after a buy while nothing of their kind is on.
- Index: the looks list says "The Shop: the Stylish Pack" for where they come from.

## Pictures (all from the Blender generators, elect4eo skill package gates)
`CleanACat_UI_Shop_PackStylish`, `_PackRoyal`, `_OutfitCoolCap`, `_OutfitGoldChain`, `_OutfitTiara`, `_OutfitPearlCollar`, `_ThemeDisco`, `_ThemeRoyal` in `assets/clean-a-cat/ui/icons/shop/`. Until uploaded the UI draws stand-in glyphs.

## Off switch
`looksPacks` only closes the sale. A pack already bought stays wearable with it off.

## Not in scope
More packs, pets in packs, a pack on Featured. Add later only with Derek's word.
