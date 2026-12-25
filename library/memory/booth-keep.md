---
name: booth-keep
description: Winter Bells first open lag (boothKeep, 3897) and one tap Snow Globe rolls (rollNow, 3898), PR 3943
---
- Derek 2026-12-22 9:41 AM ET: "little bit of lag on winter bells first menu open". Read as the Event Booth window. Cause (from code, not measured in Studio): every open built all cards on the tap, pictures decoded on first draw.
- Fix boothKeep (client only, needs eventClear): cards built while shut and the event runs (layer attribute Offered), each kept by a content key (EventBoothWindow part/keyOf), pictures held at 1 px while the event runs. The Snow Globe window (GachaWindow) still builds on open: look there if he reports lag again.
- Derek 9:42 AM ET: "dont give a confirm for roll in snowglobe gacha just do it". rollNow: one tap on bell price or free roll; 0.6 s double tap guard over all sizes; Robux prompt and shard shop second tap kept.
- Gate trap: profiles ending in "dev" pin every switch on, so prove a scene fails with its switch off at `--profile phone`.
- Not yet seen on dev.
