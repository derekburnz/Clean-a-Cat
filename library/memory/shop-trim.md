---
name: shop-trim
description: Shop without Boosts and Crates tabs (issue 3580, shopTrim, PR 3586)
---
- Derek 2026-12-19 7:43 PM ET: "remove boosts and crate section of store like tabs of the left they are juts not needed for now". Merged 2026-12-20 as switch shopTrim (dev on by publish, live on his word).
- With it on: tabs Featured, Packs, Passes, CatPass, Codes. Coin boosts (2x/3x/4x) join Passes; clean("Boosts") gives Passes so the coin boost button and coin offer open Passes. Crates still sell from the crate window.
- "For now": bringing the tabs back is turning shopTrim off.
- Gate trap: devstate sizes pin every dev switch on and a scene cannot turn one off; scenes that open the Crates tab (MenuLayouts ShopCardsCrates) return early when LiveFlag_shopTrim is on.
