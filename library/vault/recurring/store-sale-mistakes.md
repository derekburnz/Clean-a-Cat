---
name: store-sale-mistakes
description: Store items put on sale too early or at the wrong price
tags: [vault, recurring, tools, growth]
areas: [tools, growth]
match: ["on sale", "off sale", "sale-prices", "sale price", "game pass", "developer product"]
---
# Store items put on sale too early or at the wrong price

**Area:** tools, growth

**Keeps happening:** Passes created on sale before their id is in the game; a sale-prices run without `only` halving CatPass and products; pass prices set while off sale.

**Seen:** PR 2490 (Every Pass on sale before ready); memory `store-and-live` trap.

**Check:** New passes and products are created with `isForSale=false` and go on sale only once the id is on main, published and the switch is on (live on Derek's word). Every `store-setup` sale-prices run passes `only`. Since issue 4243 the script refuses one that does not. Price numbers come from [game-and-store](../preferences/game-and-store.md).

**Who checks:** Author; Review-QA reviews every price and store text.

**Why it matters:** A pass bought from the Roblox site before it works is a refund and a bad review.

Back to [checks](../checks.md) · [vault home](../README.md)
