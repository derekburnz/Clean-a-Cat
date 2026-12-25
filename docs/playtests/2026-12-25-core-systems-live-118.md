# Washing, pets and crates on live 118 (2026-12-25)

Issue 4426. Live 118's commit with live's exact switches, then main of tonight with dev's switches. The real server code ran in the cloud with a test player who washes, buys, gives up, puts back, fuses, opens and equips at random; every step was compared with a second, independent sum. No Studio, no real phone.

## Result
No save, pet, crate or coin total goes wrong. Four bugs, none that harms a save, fixed on dev behind switches and not in live 118.

| Bug | Issue | Switch |
|---|---|---|
| A cat taken after a Give up kept the last cat's wash clock, so a quick wash could score 3 of 5 stars. The first wash after buying a brush still took the old brush's strokes | 4428 | `washOwn` |
| A Pets window row beside a helper listed bonuses that count beside the player alone, and rows went past the most that counts | 4429 | `slotTrue` |
| Two quick taps on Open opened two crates, their rolls on top of each other | 4430 | `crateOneTap` |
| The photo of a wash under 15 seconds is held; when its timer ended a hair early by the clock (rounding) it never paid, and that wash could not be finished or given up. Seen in the cloud, about 1 wash in 15; not known if it happens on Roblox's servers, where a wait nearly always ends a little late | 4440 | `photoSure` |

## What was checked
- **Wash loop**, over 5 hours of game time on live and dev, with and without helpers, rich and poor, new and later spas: every dirt level, all supplies, tools bought in between, Give up at every step, put back, picks, special visitors. Coins on the recap add up to the coins paid, the time stars match the time in the tub, the recap's cat is the cat washed, every finished wash pays (with `photoSure`), the customers standing match the line.
- **Pets**, 1,900 random steps: a slot never holds two pets, an away pet is never placed or fused, a fuse keeps three for one, a slot never stays empty after a fuse while a spare pet is there, Equip Best reaches the best set in one ask, tips and helper pay equal the pets in the slots, once.
- **Crates**, over 650 opened: the pet shown is the pet given, it is on that crate's chance list, the luck counter is right and its sure crate gives Epic or better, asks sent too fast change nothing. Six in a row with skip: 1.7 to 1.9 seconds each, none missed.
- There is no full bag: pets and crates have no limit.

## Small things, left as they are
- A special visitor given up while the counter is full goes back all the same (only the player can wash them), so for a moment one more customer waits than has a place, and the last is not drawn until a place is free. Decided in 4170.
- The same cat taken again after a Give up keeps its clock. Decided in 3363.
- A 2 star Uncommon reads "+22%" in a row and "+22.5%" on its card. Rounding.
- A 3 star Legendary's own card can name more than the most that counts beside the player (Bloom: "+90% faster wash", at most 40% beside the player and 60% beside a helper). The rows say the real sum. The card is left for a balance pass.
- `catBack` and `backClear` shared one name in the code, so `catBack` alone could not be turned off. Fixed with 4428.

## How it was run
Scripts and a README: project shared folder `work/4426-core-systems/`. They build on the harness of issue 4407.
