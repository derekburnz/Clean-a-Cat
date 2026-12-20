# Studio check of day and night speed, hotel wall look and free pet stand (2026-12-20)

## Setup
- Place: a local Rojo build of main at 0fdc30c64 (holds 771f296, the dev publish), never saved or published. Studio closed after the run.
- Switches and seeds as in `../5e0db1ca9-2026-12-20/README.md`, plus the Bubble Wallpaper build owned. Desktop, play area 1502x812. Walks by qaWalk only.

## Results
| Item | Result | Numbers | Picture |
|---|---|---|---|
| Day and night speed, PR 3620 (skySlow) | Pass | Walked out of the spa into town (qaWalk, path, 12.3 s). Clock went 14.50 to 0.00 over 9.9 s (was 3 s), no jump. | none (motion) |
| Hotel wall look, PR 3624 (hotelLooks) | Pass | Wore the Bubble wall look through the wear remote. 12 outside skin parts on the hotel annex (23 in all), the annex's bands turned the look's blue c2e3f4 like the spa's. | hotel-annex-bubble-look (night, the town's sky) |
| Free pet stand, PR 3637 (freePetOpen, freePetCard) | Pass | Walk-up ring opened the card (qaWalk, 7.1 s). Two cards: Gift crate with +150 coins and every pet's chance under it (23/23/23/12/12/6/1 %), Claim; Royal Crate "Play 30 minutes", 30/30 bar, locked "After gift 1". Claim gave "You got a crate! Open it in Pets" over the crate's odds list. | free-pet-card, free-pet-claimed |

Console: no game errors (local DataStore and MemoryStore lines, asset 203785492 three times, as before).
