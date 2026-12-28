# Uploaded portraits

Portrait pictures that are uploaded to the group and shown by id in the game, kept here so the upload workflow has
a file to take (`.github/workflows/upload-asset.yml`).

| File | Shown as | Made by |
|---|---|---|
| `CleanACat_UI_Portrait_Suds.png` | `Portraits.luau`, `Suds`: Suds's face on the HUD and in his help bubble | `ui_renders.py --only portrait` then `ui_compose.py` (the `portrait_Suds_ink` picture, 512 px, see-through) |
| `CleanACat_UI_Portrait_<Cat>.png` (20 cats) | `Portraits.luau`, `<Cat>`: the Cat Index, recap, bench card when clean | the same renders, `portrait_<Cat>_ink` (#794) |
| `CleanACat_UI_Portrait_<Cat>_Dirty1.png` to `_Dirty4.png` (20 cats, 80 files) | `Portraits.luau`, `<Cat>_Dirty1` to `<Cat>_Dirty4`: the bench card at the cat's dirt level | `portrait_<Cat>_Dirty<n>_ink` from Model-Agent's `faces-dirt-2026-11-26` renders, after the tangle and fluff rework (#791, PR 831) |
| `CleanACat_UI_Portrait_Pet_<Name>.png` (8 crate pets: Clover, Ghost, Ooze, Glitch, Angler, Nebula, Dragon, Blaze) | `Portraits.luau`, keyed by the pet's name once `CrateRules` lists the new pets: the pets window and the crate reveal | `ui_renders.py --only portrait_Pet_` then `ui_compose.py`, `portrait_Pet_<Name>_ink` (#883): the head whole with its head piece, stars left off |
| `CleanACat_UI_Portrait_PetWhole_<Name>.png` (all 40 crate pets) | `Portraits.drawPet`, keyed `PetWhole_<Name>`: the Pets window's tiles and slots, switch petFit (#3511) | `ui_renders.py --only portrait_PetWhole_` then `ui_compose.py`: the whole pet framed on its own size and fitted inside the circle the card draws (outline included), so wings, fans and crowns are never cut. All 40 uploaded 2026-12-18 (gate PRs 3541, 3546); eight redrawn picture-only for the gate (`WHOLE_FIX`, `RETINT`) |
| `CleanACat_UI_Portrait_Staff_Jo.png`, `_Sam`, `_Lou` | the Helpers screen's rows and cards, one per helper (#1036) | `ui_renders.py --only portrait_Staff_` then `ui_compose.py`, `portrait_Staff_<Name>_ink`: the smooth busts of `staff_busts.py`, 512 px |

| `CleanACat_UI_Portrait_<Cat>.png` and `_Dirty1` to `_Dirty4` for the 20 moreCats cats (Biscuit to Cosmo, 100 files) | `Portraits.luau`, as for the first 20 (switch moreCats, #1274) | Model-Agent's `cat-portraits-2026-11-30` renders, `portrait_<Cat>[_Dirty<n>]_ink` (PR 1302's models) |
| `CleanACat_UI_Portrait_<Cat>.png` and `_Dirty1` to `_Dirty4` for the eight newCoats cats (Splash, Toadstool, Maple, Peppermint, Firefly, HarvestMoon, Pharaoh, Wisp; 40 files) | `Portraits.luau`, as for the others (switch newCoats, #1770, #1887) | `ui_renders.py --only portrait_<cat>` then `ui_compose.py`, `portrait_<Cat>[_Dirty<n>]_ink`, 2026-12-06. Not uploaded yet: they need allow-list lines and the group upload |

- Patches (all five) and `Pet_Nebula` were rendered again on 2026-11-30: Patches's face patch moved off the eye, and Nebula's face redone. Both need new ids.
- All four dirt levels were rendered again on 2026-11-26 after the tangle and fluff rework (#791); level 1 replaces the first upload and needs new ids.
- Rendered again on 2026-11-26 with the round cheeks (#771, #784). The first upload (2026-11-24) had the cheek bars.
- Render, don't edit by hand. Upload under the Creampuff Games group and check the picture loads in the dev game.
- All 108 `_Dirty4` portraits were rendered again on 2026-12-15 with the caked level 4 coat (#3128, #3136): `ui_renders.py --only portrait_<cat>_dirty4,...` then `ui_compose.py`, the `_ink` finals. Dirty1 to Dirty3 unchanged. They need new ids.
- All 108 `_Dirty4` portraits were rendered again on 2026-12-16 with the patch style level 4 coat (#3348, #3381): `ui_renders.py --only portrait_<cat>_dirty4,...` (four chunks in parallel, about 40 minutes), then `ui_compose.py`, the `_ink` finals. They need new ids.
- All 436 muddy portraits (`_Dirty1` to `_Dirty4` of 108 cats and Suds) were rendered again on 2026-12-28 with the mud in the true browns the game paints it (#4657, #4628): `ui_renders.py` draws a dirty cat with `palette.TRUE_BROWN`, and the seven brown cats (`palette.BROWN_FUR`) with `palette.DEEP_BROWN`, as the game does (#4899); the models keep their built shades. Mocha, Jade and Moonstag also moved a little, because their models changed since the last round. No grime film in the pictures, as before. Uploaded the same day (`library/areas/review-qa/upload-ids/upload-ids-2026-12-28-dirt.txt`). The whole round is about 95 minutes on 4 cores: one `ui_renders.py` process a core (`taskset -c <n>`), a quarter of the names each.
