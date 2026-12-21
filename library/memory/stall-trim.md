---
name: stall-trim
description: Travelling Stall trimmed cards, Odds button, kit % off, prices in line (issue 3757, stallTrim)
---
- Derek 2026-12-21 9:41 AM ET: "way 2 much text and 2 big of text in traveling stall items and odds don't need to be shown"; "things like lucky kit that gives items cheaper show the % off like 30% off!"; 10:13 AM: "certain money bubbles not in line fix that".
- Built behind switch stallTrim (needs stallStock): card = picture, name, one short line (TownStallRules.short), price. Random items get a cream "Odds" pill on the picture's top left that opens an in-window odds list (picture, name, chance per prize, Back). Odds stay one tap away for rule 9.
- "% off!" is the true saving against Shop pack prices (SupplyRules.info with supplyShop), rounded down, shown only at 5% or more. At supplyShop prices: Lucky Kit 28%, Spa Kit 19%, Wash Kit none (its items cost 1,320 at the Shop, under its 1,500 price: overpriced). Coordinator went with the thread's pick 2026-12-21: switch washKitMore (issue 3820, PR 3823) makes it 25 Shampoo and 25 Soap (1,650 of items, 9% off) via TownStallRules.bundle.
- PRs: 3819 (stallTrim), 3823 (washKitMore).
- The old stock card's prices now line up on every card via a spacer row (not behind a switch, a layout fix).
- Gate traps: pill words need extra padding (pillfit), odds rows need a 4 px pad inside the scroll clip (strokeclip), the odds list is sized to its rows (emptyspace on a 1 row list). Scenes StallTrim, StallTrimOdds, StallTrimDecorAllBuilt.
