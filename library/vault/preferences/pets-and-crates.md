---
name: pets-and-crates
description: Derek's calls on pets, pet rarity, Equip best, crate and gift rolls. Read before any pet, crate or roll work.
tags: [vault, preferences, gameplay, ui, pets]
areas: []
match: ["pet", "crate", "fuse", "fusing", "rarity", "equip best", "gift", "legendary", "prize", "reveal"]
---
# Pets, crates and rolls

How many buffs each rarity has: [game-and-store](game-and-store.md). What a random reward says: [ui-and-look](ui-and-look.md). The Snow Globe window: [menus-and-windows](menus-and-windows.md).

- **Rarer is always better:** each pet rarity beats the one below it, and a Legendary is clearly the best. "better rarities should have better stats then previous" (2026-12-21, issue 3761, switch `rarityLadder`)
- **Equip best always reads "Equip Best";** "Best on" shows only for a moment after a tap when the best are already on. (2026-12-21, issue 3773, switch `bestAlways`)
- **A roll starts smooth and lands smooth:** no hitch at the start, and it eases to a stop right on the prize, no slide back. "start of cat crate spin is a little laggy" (2026-12-21, issue 3741, switch `crateFlow`); "make it land smoothly like pet rolls" (2026-12-21, town gifts, issue 3810, switch `giftLand`)
- **The prize shows once:** one reveal after the landing, not two pops in a row ("almost repititive"), with good sound and effects, and better effects for rarer pets. (2026-12-21, issue 3741, switch `crateFlow`)
- **A gift opens as a gift:** finding one plays the real gift roll with its reward, not only a "You found your gift!" line. "make it actually open a gift" (2026-12-21, issue 3810, switch `goalGiftOpen`)
- **A roll works whenever its window is open,** also after the player has walked off the station: "make it always work" (2026-12-21, Snow Globe, issue 3774, switch `rollAnywhere`)
- **Every crate has the opening roll,** the Decor Crate too: "no animation for decor crate opening (like the rest of crates)" (2026-12-25, issue 4531)
- **The fuse all confirm is plain at a glance:** "make the fuse all menu better" (2026-12-23, issue 4196, switch `fuseAllClear`; one card per pet with what comes out is the thread's pick)
