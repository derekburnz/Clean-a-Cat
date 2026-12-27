# Event gacha (Snow Globe rolls)

**Ending (2026-12-27, issue 4742):** `cosmetic-crate.md` says where every item here goes and what leftovers turn into. It wins where the two differ.

Issue 2194. Asked by Derek on 2026-12-08 ("I think the skin gacha is the way I would like to do our event also"). Style references: ref-23 and ref-24 in the shared folder `references/town-circle-2026-12-08/` (style only, nothing copied).

## Hook
The Winter Bells cosmetics come from a snow globe roll at the Event Booth. One roll gives one Christmas cosmetic. The odds are on the card before every roll, and a full list shows every item's chance.

## The pool (11 items, look only)
Every item is one of the 11 Winter Bells items in `ChristmasRules.ITEMS`. None has its own buff here: owning more counts toward the collection bonus (issue 2191). The rarity and each item's chance live in `EventGachaRules.POOL`.

| Rarity | Items | Rarity chance | Each item |
|---|---|---|---|
| Rare | SantaHat, KnitScarf, Wreath, StringLights, ReindeerAntlers, SnowyRoof | 75% | 12.5% |
| Epic | ElfHat, SnowflakeCollar, LitTree | 20% | 6.6667% |
| Legendary | GingerbreadCounter, Jingle (pet) | 5% | 2.5% |

Adds up to 100%.

With the switch `jingleEpic` on (issue 2970), Jingle rolls as an Epic, the rarity it has everywhere else (its pet card, its perk, `CrateRules.GIFT_PETS`), so the odds page never calls it Legendary and then hands over an Epic pet. Its perk stays an Epic pet's: making it a Legendary pet instead would give a stronger pet out of a roll Robux can buy.

| Rarity (jingleEpic on) | Items | Rarity chance | Each item |
|---|---|---|---|
| Rare | SantaHat, KnitScarf, Wreath, StringLights, ReindeerAntlers, SnowyRoof | 75% | 12.5% |
| Epic | ElfHat, SnowflakeCollar, LitTree, Jingle (pet) | 20% | 5% |
| Legendary | GingerbreadCounter | 5% | 5% |

The pity then always gives the Gingerbread counter (shards when owned), a duplicate Jingle gives Epic shards (25), and Jingle's featured price stays 300 shards. Jingle's own chance goes from 2.5% to 5%, so nobody is worse off. The odds are the same for a bells roll and a Robux roll: there is one roll function and the payment never reaches it.

## Prices

| Roll | Bells | Robux (Derek sets it on Roblox) |
|---|---|---|
| x1 | 100 | 49 |
| x5 | 475 (5% off) | 229 (about 7% off) |
| x10 | 900 (10% off) | 449 (about 8% off) |

Bells: the event pays at most 350 a day plus the 50 bell daily gift, so a daily player gets about four rolls a day and about 90 over the event. That is enough for every item with the pity and shards below, without spending Robux. Robux prices follow the crate (49 for one); the buttons read the real price from Roblox.

## Pity (honest, kept on the server)
A Legendary is sure at least once every 20 rolls. The save keeps `pity`, the rolls since the last Legendary. On the roll where `pity` would reach 20, the roll is made from the Legendary list only (each Legendary even). Any Legendary, sure or lucky, sets it back to 0. The card says "Legendary sure in N" with N = 20 minus `pity`. The full list is each item's chance on a normal roll; the sure roll is a roll of its own, so with the switch `oddsNormalRoll` (issue 2999) the odds page's top line reads "Item chances on a normal roll" instead of "on every roll" (over many rolls the Legendary share is a little above the list and the others a little under). In a x10 the count runs roll by roll, so a x10 can hold the sure one. Bells and Robux rolls share one count.

## Duplicates and shards
A roll can give an item the player already owns. A duplicate becomes shards instead: Rare 10, Epic 25, Legendary 60. Jingle as a duplicate gives shards, never a second pet.

Shards buy the featured items at the booth, a player choice with no randomness: Jingle 300, GingerbreadCounter 300, LitTree 120. A featured item already owned can't be bought. Shards have no other use and are never sold. After the event, left over shards stay in the save (no conversion; there is nothing left to buy).

## What leaves and what stays (recommendation, Derek to confirm)
With `eventGacha` on, the fixed price bell shop for the 11 items closes (`BuyBellItem` refuses), so no item is both rolled and bought outright. The booth keeps the daily bell gift, the day 7, 14 and 21 presents (still a free pick of the cheapest items not owned) and the shard buys. Pick: ship it this way; the off switch brings back the old shop in a minute.

## Robux rolls
A Robux roll is a paid random item. It goes through the same PolicyService gate as the crates (`CrateShopService`): only a clear "not restricted" shows the Robux buttons, a failed read hides them, and the server checks again before the prompt and the receipt grant. It has its own switch `eventGachaRobux`, off by default, and stays off on live until Derek and the policy check say yes. Developer products `GachaOne`, `GachaFive`, `GachaTen` start at id 0, so nothing sells until they are made.

## Hard rules
- Odds on the card (the rarity row) and on a full page with every item, before any roll; identical for bells and Robux.
- No countdown pressure, no "last chance", nothing opens by itself; the window opens only from a tap on the booth or the bell pill.
- Works from pictures alone: each button shows the roll count as a number of globes and the bell or Robux picture.
- The server rolls and pays: one remote with the roll size (1, 5 or 10 only), rate limited, bells taken first and given back if a give fails.

## Maturity questionnaire
`docs/growth/maturity-questionnaire-answers.md` already answers "Paid random items: Yes" (the Robux crate) with PolicyService per player. The Robux roll is one more paid random item under the same answer, so no answer changes. Bells rolls are not paid random items (bells are never sold).

## Switches
- `eventGacha`: the bells roll, shards and the shard buys; needs `christmasEvent`. Off by default.
- `eventGachaRobux`: the Robux rolls; needs `eventGacha` and the three products made. Off by default; held off in dev until Review-QA passes the policy gate.

## Open questions
- Derek: keep the fixed price shop closed while the gacha is on (pick: yes, closed).
- Derek: Robux prices 49, 229, 449 (pick: these).
