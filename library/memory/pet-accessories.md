---
name: pet-accessories
description: Pet accessories (not hats): slots, switches, sources, products and pictures still to do
---

- Derek 2026-12-13: "add more cat accessories/cosmetics that are not just hats". Issues 2993 (claim), 2994 models (PR 3011), 2995 game (PR 3013), 2996 pictures (PR 3019). 3011 and 3013 merged.
- 8 accessories: face RoundSpecs, HeartShades, SnowGoggles; back ExplorerPack, FairyWings, CozyCape (no star since PR 3019); chest (outfit slot, Wear Chest) Bandana, BellCollar. Every pet model has OutfitFace, OutfitBack, OutfitChest and OutfitScale. Fit check: library/areas/model/tools/accessory_fit.py (all outfits by default since PR 3069, issue 3048: neck pieces tilted NECK_TILT -9 in outfits.py to stop chest flicker).
- Kinds face and back in PassWearRules (Player attributes PetFace, PetBack). Switches petAccessories and accessoryPacks (accessoryPacks off the dev hold list in PR 3019).
- Sources: SnowGoggles 700 bells or 100 shards, CozyCape 900 bells or 150 shards (never in the roll pool; count for collection). Adventure Pack 399 (ExplorerPack, Bandana, RoundSpecs), Dreamy Pack 599 (FairyWings, HeartShades, BellCollar), never on sale.
- Dev products made 2026-12-13: AdventurePack 3744656740, DreamyPack 3744656754. 9 pictures uploaded (ids in shared folder notes/upload-ids/upload-ids-2026-12-13.txt), wired in PR 3019. Cozy cape picture was redrawn worn on a pet because the first one failed the image gate as a flag. Left: gate, upload and Icons ids for OutfitCozyCape and BellsCozyCape. Then store-setup icons for both packs on dev.
- Live push: store-setup products on live (only=AdventurePack,DreamyPack, Derek's go-ahead), live ids into Products.luau, store-setup icons on live, then switches petAccessories and accessoryPacks on live.
