---
name: pass-info
description: Pack price 199 (issue 3389, PR 3446) and info buttons on passes and packs (issue 3388, passInfo, PR 3453)
---
- Derek 2026-12-16: Stylish and Royal packs 199 Robux each ("only cosmetics"). Dev price set 2026-12-16 16:07 UTC through store-setup regular-prices only StylishPack,RoyalPack (Stylish id 3742212147, Royal 3742212155). LIVE set 2026-12-18 00:10 UTC (run 50189032947, Stylish 3742212650, Royal 3742212659 now 199; verified by list run). Trap: the 12-17 live push (build 96) did not include store prices; a live code push never changes Roblox prices, store-setup on live is its own step. Adventure (399) and Dreamy (599) unchanged.
- passInfo (PR 3453): "i" on all passes, 4 packs and Every Pass; PassInfoRules holds lines and picture rows; pictures are existing uploaded item icons (Outfit*, Theme*, Shop*). Follow-up not done: Blender renders of looks worn on cats and a decorated spa, then upload.
- Traps: run stylua only on your own files (explicit tools/ paths get reformatted); ShopLook has its own dot conditions besides ShopWindow; gate renders icons as blank squares.
- PR 3435 (passGrid) was still open: merge newest main into 3453 if it lands first.
