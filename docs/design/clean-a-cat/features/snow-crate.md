# Snow Crate

**Ending (2026-12-27, issue 4742):** `cosmetic-crate.md` says where every item here goes and what leftovers turn into. It wins where the two differ.

Issue 2637. Spec: design. Build: gameplay (crate kind, sources, the bells perk), ui (its card), model (eight pets and their portraits). Switch `snowCrate`, off by default (rule 16); it needs `christmasEvent` for its sources and `crateShelf` for its card. Odds rules: `monetization-policy`, `crate-types.md`, `crate-shelf.md`.

Derek's words (2026-12-09 12:47 PM ET):
> make more variety of crates

Derek, 2026-12-09 evening: "5 issues left get them done". So the spec lands now and the build ships behind `snowCrate` for the Winter Bells event (opens Sat 2026-12-12 15:00 UTC). The earlier "not before the event" note meant the crate is part of the winter season, not that the plan waits.

## The idea in one line
A winter crate earned during Winter Bells, with eight snowy pets whose bonus is more bells while a winter event runs and tips the rest of the year.

## The crate
- Kind `snow`, name "Snow Crate". Band colour snow white with an ice blue edge and a snowflake on the crate picture (no purple, distinct from the Bubble Crate's sky blue).
- Chances, the same as the Bubble and Garden Crates, and inside a rarity every pet has the same chance:

| Rarity | Rarity chance | Pets | Each pet |
|---|---|---|---|
| Common | 42% | Flurry, Mitten | 21% |
| Uncommon | 28% | Pom, Tassel | 14% |
| Rare | 18% | Frost, Sleet | 9% |
| Epic | 9% | Icicle | 9% |
| Legendary | 3% | Snowball | 3% |

Adds to 100 (42 + 28 + 18 + 9 + 3; per pet 21 + 21 + 14 + 14 + 9 + 9 + 9 + 3). The chance list and the card's "Epic+ 12%" read these same numbers from `CrateRules.TYPE_CHANCES.snow`.
- Luck counter: yes, as every crate type (`crateLuck.snow`): the 10th Snow Crate in a row with no Epic or better gives Epic 75%, Legendary 25%. The chance list says it in its one short line.
- No gold Snow Crate.

## The pets (names are ours and may change with the models)
| Pet | Rarity | Look |
|---|---|---|
| Flurry | Common | a white kitten in a snowflake knit coat |
| Mitten | Common | a grey kitten with red mittens on its front paws |
| Pom | Uncommon | a cream cat in fluffy pink earmuffs |
| Tassel | Uncommon | a ginger cat in a long striped scarf with tassels |
| Frost | Rare | an ice blue fox with frost tips on its tail and ears |
| Sleet | Rare | a small grey owl in a tiny bobble hat |
| Icicle | Epic | a pale blue cat in a sparkling snowflake coat with a crown of icicles |
| Snowball | Legendary | the snowman cat: three snowballs with cat ears, a carrot nose, a twig tail and a scarf; it hops |

Names checked against every pet and cat name in `src/` (Frosty, Cocoa, Muffin and Aurora are taken).

## The pets' bonus: Bells
| | Common | Uncommon | Rare | Epic | Legendary | Limit added together |
|---|---|---|---|---|---|---|
| More bells (while a winter event runs) | +10% | +12% | +15% | +20% | +25% | +40% |
| Tips (any other time) | as `pet.boost` for its rarity | | | | | as tips today |

- More bells multiplies the bells of every task in `ChristmasRules.EARN` (hand wash, quests, goals, hotel, friend wash). It never touches the daily booth gift or the presents, and the daily cap (350) stays: the bonus fills the bell bar sooner (at the +40% limit about 29 minutes instead of 40), it never makes a day pay more. That keeps the shop's grind and the end of event coin change as they are.
- Fractions are kept, not lost: the server keeps the part bell in the existing `bellsDay` table (key `part`) and adds a whole bell when it reaches one. No new top level save field.
- Out of the event (or with `christmasEvent` off) a Snow pet gives its rarity's tips boost, like a Bubble pet, so a pet is never dead weight. The pet card shows the bell picture with "+15%" during the event and the coin picture outside it.
- Like Luck pets, a Bells pet counts from any slot. Stars multiply it as they do today.
- Next winter event: the same perk works again with no change (it reads "a winter event is running").

## Where it comes from (earned only, never sold)
| Source | How many | Notes |
|---|---|---|
| A bells row in the Event Booth window | 500 bells each, at most 4 per event | a fixed price row with the chance list button beside it (odds before every buy). It sits in the Christmas Shop, or beside the shard buys while `eventGacha` closes that shop (`event-gacha.md`), so it is there either way |
| Advent door 12 | 1 on top of its prize | the event's first day, so every player meets it early |
| Advent door 22 | 1 on top of its 500 coins | nothing is taken off any door |

- At most 6 a player per event. 2,000 bells for all four shop crates is about 5 full bell days, so the crate never crowds out Jingle or the looks.
- Bells are never sold for Robux and no Robux path reaches a Snow Crate, so it is not a paid random item; it still shows its full chance list before every buy and every open, as every crate does.
- Not in the Robux crate shop, not for coins, not for shards, not in the snow globe roll. A Robux snow globe roll gives no bells, so it never reaches a Snow Crate either.
- Advent doors keep working without `snowCrate`: with it off, doors 12 and 22 give what they give today.

## The Crates window card (`crate-shelf.md`)
- Its place: after Royal, before Star and Gift.
- Shown while the event runs (faded with "500" and a bell picture when none is held, so the player sees where it comes from) and, after the event, only while one is held.
- Bonus picture and words: a bell, "More bells".
- Open, the odds button and the pet ring work as on every other card. The roll says "Opening Snow Crate".

## After the event
- Unopened Snow Crates stay in the save and open any time. Snow pets are kept forever.
- The shop row goes with the shop. Next winter the crate returns with the event (nothing truly limited), with the same pets plus any new ones a later spec adds.

## Save and server
- New: crate kind `snow` in `crates` and `crateLuck`; `part` (the part bell) inside the existing `bellsDay` table; one new optional field `bellsSnow: number?` (Snow Crates bought this event, 0 to 4) beside `bells` in `SaveSchema.luau`, so a claim on `SaveSchema.luau` comes first (rule 15).
- The server rolls, checks the event is running for a buy, checks bells and the count, and takes the bells before granting. The client sends only "buy a Snow Crate" with no arguments. Rate-limited like the shop's other buys.
- Pets save as their kind, like every crate pet.

## Young audience
- No timer on the shop row, no "last chance". The 4-per-event limit shows as "2 of 4" with crate pictures, never as pressure.
- Picture first everywhere: crate, bell, price, pet rings.

## Build issues (filed from this spec: model 2672, gameplay 2673, ui 2674)
1. model: the eight pets as `CleanACat_Pet_<Name>`, their portraits, the Snow Crate picture. Blender skill package (github.com/EL4CTEO/blender-skills) with `blender-asset-qa` and `blender-to-roblox`; uploads by Derek to the group. First.
2. gameplay: `CrateRules` kind `snow`, the Bells perk, the shop row, advent doors 12 and 22, save field, tests (chances add to 100, the cap holds with the perk, the count stops at 4, no buy outside the event). Switch `snowCrate` plus `docs/growth/go-live/snowCrate.md`.
3. ui: the Crates window card and the shop row (`ui-review`, `roblox-gui`). Depends on 2.

## Tests
- The Snow chances add to 100 and each pet's chance matches this table.
- A wash with a +40% Bells pet set pays more bells, the day still stops at 350, the gift stays 50.
- A fifth shop buy is refused; a buy after the event ends is refused; a buy without the bells is refused and takes nothing.
- With `snowCrate` off, advent doors 12 and 22 and the shop are as today.

Template: no.
