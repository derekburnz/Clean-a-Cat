---
name: pass-sell
description: CatPass unlock banner, Shop sales page, ticket icon, first-open lag (issues 3376, 3377, PR 3405)
---
- Derek 2026-12-16: paid unlock was a plain yellow button; make it cooler. Shop CatPass tab is one small card: make a sales page with pictures. Use the white cat-ear ticket (ShopCatPass) for the CatPass everywhere, not the old pink paw. Pass window laggy on first open.
- Built in PR 3405 behind passBanner (UI/PassBanner, ticket in window badge/head, Icons alias CatPassTicket to ShopCatPass), passSales (UI/PassSales via ShopLook ctx.sales, only the shopLook tab layout), passOpenFast (CatPassWindow: one draw per frame plus image preload).
- Lag cause is from reading code (up to 5 full redraws of 60 tiles on first open), not measured in Studio: ask Derek or Sync to confirm on dev.
- Traps: gate scene PassSell; sales Open button needs 44 px at window scale (Kit.screenScale); short screens put the banner in the head row at the old buy width.
