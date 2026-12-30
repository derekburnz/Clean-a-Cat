---
name: pets-and-crates
description: Derek's calls on pets, pet rarity, Equip best, crate and gift rolls. Read before any pet, crate or roll work.
tags: [vault, preferences, gameplay, ui, pets]
areas: []
match: ["pet", "crate", "fuse", "fusing", "rarity", "equip best", "gift", "legendary", "prize", "reveal"]
---
# Pets, crates and rolls

One call per line, with its date. His exact words: [history](../history/pets-and-crates.md). Open that only to settle what a line means.

How many buffs each rarity has: [game-and-store](game-and-store.md). What a random reward says: [ui-and-look](ui-and-look.md). The Snow Globe window: [menus-and-windows](menus-and-windows.md).

- **Rarer is always better:** each pet rarity beats the one below it, and a Legendary is clearly the best. (2026-12-21, issue 3761, switch `rarityLadder`)
- **Equip best always reads "Equip Best";** "Best on" shows only for a moment after a tap when the best are already on. (2026-12-21, issue 3773, switch `bestAlways`)
- **A roll starts smooth and lands smooth:** no hitch at the start, and it eases to a stop right on the prize, no slide back. (2026-12-21, issue 3741, switch `crateFlow`) (2026-12-21, town gifts, issue 3810, switch `giftLand`)
- **The prize shows once:** one reveal after the landing, not two pops in a row ("almost repititive"), with good sound and effects, and better effects for rarer pets. (2026-12-21, issue 3741, switch `crateFlow`)
- **Every reward pop-up has one clean look and comes in with one smooth move,** never a twitch. (2026-12-27, issue 4757, switch `popSteady`)
- **A crate that comes never stops play:** a small note at the side says "+1" and the crate's name with its picture, needs no tap and goes by itself. (2026-12-29, issue 5137, switch `crateNotes`)
- **A gift opens as a gift:** finding one plays the real gift roll with its reward, not only a "You found your gift!" line. (2026-12-21, issue 3810, switch `goalGiftOpen`)
- **A roll works whenever its window is open,** also after the player has walked off the station: "make it always work" (2026-12-21, Snow Globe, issue 3774, switch `rollAnywhere`)
- **Every crate has the opening roll,** the Decor Crate too. (2026-12-25, issue 4531)
- **Looks and decor come from one crate,** the Cosmetic Crate; no second crate for the same kind of prize. (2026-12-29, issue 5171, switch `oneLookCrate`)
- **Crates the player holds come first,** and the crate row always opens on its first slots, with an arrow to go right. (2026-12-25, issue 4698)
- **The fuse all confirm is plain at a glance.** (2026-12-23, issue 4196, switch `fuseAllClear`; one card per pet with what comes out is the thread's pick)
