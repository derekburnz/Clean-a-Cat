---
name: decor-owned
description: Spa decor shows only owned decor, Shop tab for coin wallpapers (issue 3835, decorOwned)
---
- Derek 2026-12-21 12:51 PM ET: "i think using a decor system closer to catchacatcafe is good don't show locked decor items players dont have and only show ones you have".
- Built (switch decorOwned, client only, needs spaDecorTab): Spa decor groups list only on or owned looks (CosmeticsViewRules.tilesOf/tabsIn with ownedOnly); a group with nothing owned has no tab; no All/Mine chips in Spa decor; Looks window unchanged.
- Thread's pick: the coin pattern wallpapers (patternLooks) were sold only from this window, so unbought ones sit in a last "Shop" tab (coin picture, price pill). Alternative if Derek objects: move them to the Travelling Stall or Shop.
- Empty (no decor at all): RoomFill.note with the CatPass picture big and "No decor yet: get it from the CatPass and Decor Crates"; no tab row (an empty row was a blank band the gate's emptyspace caught on phones).
- Gate scenes DecorOwned, DecorOwnedEmpty; tablet one-row and empty-note bands allow-listed like SpaDecorTab.
- Trap: StyLua 2.1.0 is not idempotent on a long table.insert(out, { ... }); write it as table.insert(out, {\n ... \n}) by hand. Binary at /root/.cache/cleanacat-tools/stylua-2.1.0/stylua after one prepush.
