# Shop card pictures

Pictures for the Robux shop's cards (#1030), uploaded to the group and shown by id. Made by
`ui_renders.py --only shop_` then `ui_compose.py` (the `shop_<Item>_ink` picture, 512 px, see-through, trimmed with
the ink outline all round). Render, don't edit by hand.

| File | Card |
|---|---|
| `CleanACat_UI_Shop_Coins2x.png` | 2x coins: two stacks of gold coins with "2x" (#1122; was a heap). The coins carry a star, never a money sign (Review-QA's gate) |
| `CleanACat_UI_Shop_Coins3x.png` | 3x coins: a chest brimming with coins and "3x" (#1122; was the same heap, only bigger) |
| `CleanACat_UI_Shop_Coins4x.png` | 4x coins: a mint wagon on big wheels heaped high with coins and "4x" (#2368); waits for the image gate and its group upload |
| `CleanACat_UI_Shop_EveryPass.png` | Every Pass: a big gold crown on a lilac cushion with five coloured gems (#2475); waits for the image gate, then Derek puts it on the pass in Creator Hub |
| `CleanACat_UI_Shop_CatPass1.png` | CatPass Season 1 (the product CatPass1): a white pass ticket cut with cat ears, a pink rim, a big pink paw and a gold stub with a star (#2720; was a flat mint ticket, #2527). Also meant for the Shop's CatPass card and tab in place of the plain paw once uploaded |
| `CleanACat_UI_Shop_ThankYou.png` | Thank You (the product ThankYou): a gold heart set in a low mint cushion, the Shop card's gold heart (#2527) |
| `CleanACat_UI_Shop_Builder2.png` | the second builder: the builder with his toolbox and "+1" |
| `CleanACat_UI_Shop_GoldenSponge.png` | the golden sponge with sparkles |
| `CleanACat_UI_Shop_ExtraWorker.png` | the Extra Worker pass: Lou with "+1" (never Jo's picture, #1036); since #5175 the game and the buy prompt use `CleanACat_UI_ShopCard_ExtraWorker.png` |
| `CleanACat_UI_Shop_PetSlot2.png` | the second pet slot: two pets with "+1" |
| `CleanACat_UI_Shop_StarterPet.png` | the starter pack (#1090): Midas the golden pet, whole, wings out, with sparkles. Never a sponge (Derek) |

## The vibrant set for the one page Shop (#4753)

Derek, 2026-12-27: "Make the ui much more in your face and vibrant images also to help sell it". Fourteen glossy cartoon
pictures with a thick ink outline, `CleanACat_UI_ShopCard_<Name>.png`: `Coins2x`, `Coins3x`, `Coins4x`, `PetSlot2`,
`ExtraWorker`, `GoldenSponge`, `EveryPass`, `CatPass1`, `ThankYou`, `StarterPet`, `PackStylish`, `PackRoyal`,
`PackAdventure`, `PackDreamy`. They stand beside the `CleanACat_UI_Shop_` pictures above and do not replace them: today's
Shop keeps its pictures until the one page Shop (#4752) turns on behind its switch.
Uploaded to the group on 2026-12-28 (run 52225922465); their ids are `ShopCard<Name>` in `Icons.luau`.
`ExtraWorker` was drawn again on 2026-12-29 (#5175): a slim, cute girl with Lou's skin, side ponytail and uniform (run 52586498772).

Drawn by Google Flow (Nano Banana) from our own pictures above, so each shows what the pass gives, then cut out, brightened
and badged by `blender/shop_cutout.py`. Change one by drawing it again and running that script, never by hand. How to ask
Flow for one: `library/areas/model/traps/drawn-pictures.md`.

## One picture per thing to buy (#1122)

Derek, 2026-11-27: "I am seeing certain items to buy sharing same icon fix that". No two buyable things share a
picture, in the game or on Roblox. Made by `buy_art.py` through `ui_renders.py --only shop_Build,shop_Tool,shop_Bow,shop_Crate,shop_Finish,shop_Coins`.

| File | For |
|---|---|
| `CleanACat_UI_Shop_Build_<Id>.png` | each build of BuildRules: `BrushTable`, `Dryer`, `BubbleBath`, `Pawdicure` (the station), `SecondTub`, `ThirdTub`, `FourthTub` (that many tubs and the number), `Garden`, `CatHotel`, `HotelRoom3` (mint, Tux asleep), `HotelRoom4` (butter, Marble asleep) |
| `CleanACat_UI_Shop_Build_<Id>.png`, the Build catalogue (builds.py, switch buildCatalogue) | `FrontGarden`, `Counter1` to `Counter4` (a short stretch of that tier's counter and its number, the gold marble twinkling), `PottedPlants` (three plants, big to small), `BubbleWallpaper` (a papered corner and a roll), `FishTank` (its front water taken off so the fish show), `Chandelier`, `RugSet` (the rug with a tub on it), `SpaSign1` to `3` (the sign over a stretch of the shop front and its door, with its number), `Rinser1` to `4` (the tub, its foam left off, with that rinser on it and its number), `TowelRack`, `CafeCorner`, `GroomingRoom` |
| `CleanACat_UI_Shop_Tool_<Id>.png` | each tool of ToolRules: `BubbleSoap` (the bubble sponge), `ProBrush` (the fluffy brush), `DryerL2` and `DryerL3` (the turbo and the golden blow dryer, #4729) |
| `CleanACat_UI_Shop_Bow_<Tier>.png` | each bow sold: `Silk` (double bow), `Satin` (royal bow), `Golden`, stood up with the tails hanging (#2720: the worn view, tails laid back, read as glasses). The Ribbon, never sold, keeps the HUD's bow |
| `CleanACat_UI_Shop_Crate1.png`, `Crate5.png` | the products CrateOne (one crate) and CrateFive (a stack of five and "x5") |
| `CleanACat_UI_Shop_Finish1.png` to `Finish5.png` | the products FinishTier1 to 5: a stopwatch in the tier's colour with its time (5m, 30m, 2h, 8h, 8h+) |

A new buyable thing gets its own picture here before it ships; a tag alone on a shared picture does not count.

Every picture goes through Review-QA's image gate and `.github/upload-allow.txt` before `upload-asset.yml`.
