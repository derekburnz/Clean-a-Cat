# Cosmetic Crate: where every Winter Bells item goes

2026-12-27, design, issue 4742. Status: agreed. Build: 4743 (crate and sources), 4744 (event out, swaps), 4745 (Index). It ends `christmas-bells.md`, `event-gacha.md` and `snow-crate.md`.

Derek's words (2026-12-27):
> remove bell event from game ... Everything from bell event / cosmetics make the cosmetic crates be easily obtainable either from quest rewards and other stuff in game etc and add all the cosmetics into those crates. old mentions of event cosmetics/cats just add them to normal index area

Since 2026-12-29 (issue 5171, switch `oneLookCrate`) this crate also holds the five Decor Crate pieces, and the Market sells it for coins in the Decor Crate's place. Where this page says 13 looks or "never sold", that switch changes it: `docs/decisions/2026-12-29-5171-oneLookCrate.md`.

## In short
- One new crate, the **Cosmetic Crate**, holds all 13 event looks. It never gives a look twice.
- The 9 event pets move into the **Bubble Crate**.
- A player who plays about 45 minutes a day gets about 3 Cosmetic Crates a day.
- The crate is earned only. It is never sold, and nothing bought with Robux gives one.

## Where each item goes
Chances are for a player who owns none of the looks yet.

| Item | What it is | Event source today | New home | Rarity | Chance |
|---|---|---|---|---|---|
| SantaHat | outfit, head | globe, presents, free pass level 6 | Cosmetic Crate | Rare | 10% |
| KnitScarf | outfit, neck | globe, presents, free pass level 18 | Cosmetic Crate | Rare | 10% |
| ReindeerAntlers | outfit, head | globe, presents, paid pass level 1 | Cosmetic Crate | Rare | 10% |
| SnowGoggles | accessory, face | 100 shards, presents | Cosmetic Crate | Rare | 10% |
| Wreath | spa look | globe, presents, free pass level 10 | Cosmetic Crate | Rare | 10% |
| StringLights | spa look | globe, presents, paid pass level 4 | Cosmetic Crate | Rare | 10% |
| SnowyRoof | spa look | globe, presents, paid pass level 15 | Cosmetic Crate | Rare | 10% |
| ElfHat | outfit, head | globe, presents, free pass level 29 | Cosmetic Crate | Epic | 6% |
| SnowflakeCollar | outfit, neck | globe, presents, paid pass level 8 | Cosmetic Crate | Epic | 6% |
| CozyCape | accessory, back | 150 shards, presents | Cosmetic Crate | Epic | 6% |
| LitTree | spa look | globe, 120 shards, presents, paid pass level 20 | Cosmetic Crate | Epic | 6% |
| GingerbreadCounter | spa look | globe, 300 shards, presents | Cosmetic Crate | Legendary | 3% |
| AdventStar | spa look | advent door 24 | Cosmetic Crate, shown as "Big star" | Legendary | 3% |
| Jingle | pet | globe, 300 shards, presents | Bubble Crate | Epic | 2.25% |
| Flurry, Mitten | pets | Snow Crate | Bubble Crate | Common | 10.5% each |
| Pom, Tassel | pets | Snow Crate | Bubble Crate | Uncommon | 7% each |
| Frost, Sleet | pets | Snow Crate | Bubble Crate | Rare | 4.5% each |
| Icicle | pet | Snow Crate | Bubble Crate | Epic | 2.25% |
| Snowball | pet | Snow Crate | Bubble Crate | Legendary | 1% |

- Looks: 7 at 10%, 4 at 6%, 2 at 3% = 70 + 24 + 6 = 100.
- No customer cat belongs to the event. "Event cats" are the pets above.
- Sign wreath, lights, icicles and pine still come with their spa look (`SignDecorRules.LOOKS`).
- Every other advent door gave coins, supplies or crates, which the game gives elsewhere. They need no new home.
- Season looks (Bow tie, Mint walls and the rest), looks packs and wallpapers stay where they are.

## The Cosmetic Crate
**Roll**
1. The server picks the rarity: Rare 70%, Epic 24%, Legendary 6%. These never change.
2. It picks one look of that rarity the player does not own, each with the same chance.
3. When every look of that rarity is owned, the crate pays coins: Rare 1,000, Epic 2,000, Legendary 5,000.

**Chance list**
- The list and the roll read one function, given what the player owns, so a shown chance is always the real one.
- An owned look has a tick and no chance. Its share goes to the others of its rarity: with 5 of 7 Rares owned, the last two show 35% each.
- A finished rarity shows one coin row, such as "1,000 coins 70%". Every state adds to 100.
- It shows on the card before every open, like every crate's.

**Luck counter**
- The 20th crate in a row with no Legendary gives one, as the Snow Globe did. The list says so in one line.
- It starts from the player's globe count (`bellsGacha.pity`), so nobody loses progress.
- It stops and hides once both Legendaries are owned.

**The first one is a wallpaper** (issue 5200, switch `firstWalls`)
- For a player with no patterned wallpaper the next crate, from anywhere, holds Hearts, Clouds, Daisies and Grape checkers alone, 25% each. The card, the Market's odds and the roll read that same list.
- The luck count stands still for that crate and its line is hidden. Every crate after it is the usual one, also in one Open all.
- It is not put on by itself. The yellow arrow leads to the crate, then to Equip now, or to the tile in Upgrades, Spa decor when that was missed. Each part ends after 2 minutes. Once the wallpaper is on, the windows shut.

**Look and feel**
- Card right after Royal in the Crates window, always shown. With none held: "Quests and gifts".
- The crates' own roll, one prize pop-up, then the look can be worn at once. Open all includes it.
- Own picture: a coat hanger on the shared crate shell, in coral. No snow, no bell.

**How long it takes** (40,000 simulated players, from zero looks): 7 looks after 7 crates, 9 after 10, 12 after 20. All 13 take 26 crates on average; 9 in 10 players are done by 40.

## How players earn it
Each comes on top of what that place gives, except the two rows marked "in place of".

| Source | Crates | Active day (45 min) | Short day (15 min) |
|---|---|---|---|
| The third daily quest finished that day | 1 | 1.00 | 1.00 |
| Play gift at 20 minutes, in place of the Finish now that 4736 takes out | 1 | 1.00 | 0 |
| Daily card, days 6 and 7 | 1 each | 2 / 7 = 0.29 | 0.29 |
| All three weekly quests | 2 | 2 / 7 = 0.29 | 0 |
| Town gifts: a 10% row, in place of 10 of the 32 points of "150 coins" | 1 | 4 gifts x 0.1 = 0.40 | 0.10 |
| **Every day, added up** | | **2.98** | **1.39** |

Once only, on top:

| Source | Crates |
|---|---|
| Main Quest: quests 9 and 10 of the ten (`main-quest-ten.md`) | 2 |
| Main Quest: quest 6, for a player with no patterned wallpaper (switch `firstWalls`, below) | 1 |
| Trophies: tiers 3, 8, 13 and 18 of each of the 6 tracks | up to 24 |
| Cat Pass free track, this season (below) | 8 |

- 26 crates at 2.98 a day is about 9 days for an active player, less with the once only crates. At 1.39 a day it is about 19 days.
- Assumed, not measured: 4 town gifts on an active day, 1 on a short one, and all weekly quests done by active players.
- The new town gift row makes 22 + 14 + 18 + 18 + 10 + 6 + 2 + 10 = 100.
- With fewer than three daily quests in play, the last one gives the crate.
- If the Daily list from 4739 changes, the crate stays on days 6 and 7, so no day becomes worse than the one before.

**Town gifts stay.** Today they stop with the event. They run on `townGifts` and the town ring alone from now on, because they are a gift hunt and not part of the bells.

## The Bubble Crate with nine more pets
| Rarity | Chance | Pets | Each |
|---|---|---|---|
| Common | 42% | Clover, Ghost, Flurry, Mitten | 10.5% |
| Uncommon | 28% | Ooze, Glitch, Pom, Tassel | 7% |
| Rare | 18% | Angler, Nebula, Frost, Sleet | 4.5% |
| Epic | 9% | Dragon, Pearl, Icicle, Jingle | 2.25% |
| Legendary | 3% | Blaze, Halo, Snowball | 1% |

- Adds to 100. No rarity gets rarer. The luck counter stays.
- The Gold Bubble Crate holds the same Epics and Legendaries: 75 / 4 = 18.75% each and 25 / 3 = 8.33% each.
- Why Bubble: Snow pets give tips outside the event, as Bubble pets do. Garden pets speed up washes and Royal pets bring rarer cats.
- Cost: one given pet comes about half as often, so three of a kind to fuse takes longer.
- The Bubble Crate can be bought with Robux, so it is a paid random item. Its list must show the new pets before the buy from the moment the switch is on, and its PolicyService gate does not change.

**Snow Crates already held** stay and open with their own list. The card shows only while one is held and reads "More tips", not "More bells". Nothing gives a new one.

## What players hold when the event goes
One swap per save, at the first join with `bellsGone` on, with one pop-up that shows what came.

| Held | Becomes |
|---|---|
| Bells | 1 Cosmetic Crate for each full 100 (one globe roll's price), the rest at 10 coins a bell |
| Free globe rolls | 1 Cosmetic Crate each |
| Presents waiting at the booth | their bells (`ChristmasRules.presentsBells`), then as bells |
| Shards | 1 Cosmetic Crate for each 25, a part of 25 counts as a full one |
| More than 40 crates from all of these | 1,000 coins for each one over 40 |
| Looks, pets, Snow Crates | kept, worn as before |

- **Never worse than before:** 100 bells were worth 1,000 coins at the event's end. A crate pays at least 1,000.
- **Shards:** 100 bought one Rare look and now give 4 crates. 300 bought a Legendary and now give 12.
- **Example:** 1,240 bells, 1 free roll and 60 shards give 12 + 1 + 3 = 16 crates and 400 coins.
- **The event ends by itself on Jan 3 at 7 PM ET** and pays bells, rolls and presents in coins (`settleEnd`, `bellsEnded`). A save paid that way swaps only its shards.
- **After the swap** set bells, rolls and shards to 0 and `bellsEnded` to true. Bells that an older server adds later pay 10 coins each.
- **Paid shards** (`bellsGacha.paid`) pay 40 coins each and never a crate. Robux rolls were never on sale, so this should touch no one.

## Cat Pass, this season
The issue said the paid track gives bells and rolls. It does not: those are on the free track. The paid track gives five winter looks.

**Paid track:** a buyer keeps all of it. Levels 1, 4, 8, 15 and 20 go on giving the winter look and the season's own look, with no event date. A winter look already owned pays its rarity's coins (1,000 or 2,000), where today it pays nothing. No crate goes on this track, so nothing random is sold.

**Free track:**

| Level | During the event | From now on |
|---|---|---|
| 4 | 100 bells | 1 Cosmetic Crate |
| 9 | 1 globe roll | 1 Cosmetic Crate |
| 13 | 150 bells | 2 Cosmetic Crates |
| 21 | 2 globe rolls | 2 Cosmetic Crates |
| 27 | 200 bells | 2 Cosmetic Crates |
| 6, 10, 18, 29 | Santa hat, Wreath, Knit scarf, Elf hat | the season's own Bow tie, Mint walls, Sailor hat, Crown |

- Claimed levels stay claimed and are not paid again.
- The season ends on Jan 6 at 7 PM ET. What is earned and not claimed is then paid from these same lists.
- No season 2 is in the code, so the pass closes that evening unless one is added. That is its own issue.

## What bells paid for
Washes, daily and weekly quests, Main Quest steps, hotel stays and friend washes keep their coins and lose only the bells. The crates above are the replacement.

## For the builders
**Switches:** `cosmeticCrates` (4743) turns on the crate, its sources and the Bubble Crate's new pets. `bellsGone` (4744) needs it. 4745 uses `cosmeticCrates`.

**Save**
- `cosmeticCrates` (held, 0 to 99), `cosmeticLuck` (0 to 19) and `bellsSwapped` (true once): new top level fields. An older server keeps them untouched.
- A source that would pass 99 held pays 1,000 coins for each crate over.
- A look won goes into `bellsItems`, where the event kept them, so nothing moves and no owner loses one. Its source is `crate`; an older server reads that as bells, which counts the same.
- `AdventStar` in `bellsItems` needs `keepPaidItems` on, or an older server drops it.
- "Reset my game" clears the crates and the counter, as it does for other earned crates.

**Traps**
- Owned event looks show only while `christmasEvent` or `collectionBonus` is on (`PassWearService`, `SignDecorService`). They must show with the event off.
- The star of a player who opened door 24 is read from `adventOpened`. 4713 removes the calendar and must keep that reading, the star's model and `adventStar`.
- "Find your gift" in the Main Quest uses `TownGiftService.openFor`. It must still open.
- Crates in `TownGiftRules`, `CheckinRules` and `PlayGiftRules` rewards are pet crate kinds. The Cosmetic Crate is not one, as the Decor Crate is not.

**Collection luck:** looks from the crate count, as looks from bells did. The 10% limit stays. Looks from the paid track still do not count, and the crate does not give those again.

## Checks
**Economy:** a full collection turns 2.98 crates a day into 0.7 x 1,000 + 0.24 x 2,000 + 0.06 x 5,000 = 1,480 coins each, about 4,400 a day. No sink is needed for that.

**Young players:** no timer, no "last chance", no near miss. Every reward is a crate picture and a number.

**Coming back:** tomorrow's third daily quest and 20 minute gift. A missed day loses nothing.

**Measure:** `crate_earned` with the source, and `crate_opened` with the kind `cosmetic`. After a week, keep the rates if at least half of the players with 20 minutes in a day open one that day. If most owners have all 13 within a week, add looks before cutting a source.

**Tests:** every state of the list adds to 100; no look comes twice; the 20th crate; each source pays once; the swap runs once, also after `settleEnd`; a paid pass holds no crate.

## Not in this
Selling the crate, trading looks, new looks, season 2 of the pass, and the town's snow, trees and lights, which 4744 leaves up.

## Picks made
1. One new crate for looks, and pets in the Bubble Crate: one new thing to learn.
2. No look twice: a repeat feels bad and needs a second currency.
3. Many crates and fixed chances, not few crates: Derek asked for easy to get.
4. The advent star joins the crate. Players who opened door 24 already own it.
5. Leftover bells become crates, not only coins, because the event goes before its promised day.

Template: no.
