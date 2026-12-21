---
name: starter-hero
description: Starter Pack Featured Shop card shows items and saving (issue 3803, starterHero)
---
- Derek 2026-12-21 10:11 AM ET: "sell the starter pack in the banner better showing the savings and all it gives since its a long empty banner" (his screenshot: Shop Featured big card, Midas picture, "3 items", "Once per player", 99 Robux).
- Built behind starterHero (off): UI/StarterHero draws a tile per part (Second Builder +1, 3x Coins x3, 2nd pet slot +1, Midas Bonus) under the name in ShopLook's hero; green "Save N Robux" chip stands on the price button; "N Robux on their own" line on wide screens only. Big left picture gives way when tiles would be squeezed.
- Honesty: saving = passes' live Roblox prices minus pack price (StarterViewRules.saved), never struck, nothing while a price is missing. Decision logged 2026-12-21 in docs/decisions.md (keeps the 2026-12-09 starterTriple no-strike rule).
- Gate traps: badge stickers must be tag+8 tall with corner 8 (pillfit at dev sizes), and must not sit over the icon (coverpic); ShopLookFeatured at dev sizes also draws this card since dev turns new switches on. Run stylua from games/clean-a-cat or it reformats with default config.
