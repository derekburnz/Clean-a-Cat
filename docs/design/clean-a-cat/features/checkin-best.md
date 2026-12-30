# Check in rewards and the Today card

Issue 1937. List and card: Design-Agent. Server rewards: Gameplay-Engineer. Crate pictures: Model-Agent (with issue 1892). Switch `checkinBest`, off by default (rule 16). It replaces the `checkinPlus` list while on.

Derek's words (2026-12-06):
> make the rewards better don't do next bow for cats becauese they might already be maxed, coins amounts are usually bad since coins are easy to get ... Also make it more obvious what day your on / what is your next day reward the ui coloring kinda blends together too much

## The seven days
| Day | Reward | Why |
|---|---|---|
| 1 | Cute crate | A pet on the first day back |
| 2 | 5 Bubble Shampoo and 5 Speedy Soap | Supplies cost coins three times over now, so a free pack is felt |
| 3 | Finish now credit, 30 minutes | Skips a real wait |
| 4 | 2 crates | Two pets |
| 5 | Lucky Hour, 15 minutes of play at double coins | As today |
| 6 | Finish now credit, 2 hours, and 3 Catnip Bubble Bombs | The biggest skip before the last day |
| 7 | Star crate and 1,000 coins | The only coin day. The coins still grow with the week count (1, 1.5, 2, 2.5) |

- No bow on any day. No plain coin day.
- Still days played, not days in a row. Missing a day never loses the card.
- Crates here are free gifts, never bought, and their chance list is still one tap away in the crate window.
- When crate types land (issue 1892), day 1 gives the Cute crate, day 4 two Normal crates and day 7 the Star crate, each with its own picture.

## New reward kinds for the server
- `supply = { id, count }`, more than one allowed on a day.
- `credit = tier` where the tier is a Finish now tier ("2" is 30 minutes, "3" is 2 hours).
Both use the stores that exist (SupplyService, the saved Finish now credits). No new save field.

## The card
- Today: 1.15 times the size of the others, yellow fill, gold edge 4 px, a small tag on top that says "Today", and the Claim button on it.
- Tomorrow: lilac edge 3 px and the tag "Next".
- Done days: dimmed to half, a green tick over the picture.
- Days to come: cream, ink edge, as now.
- Each card is a picture and a count ("x5", "30 min"). The day number is a digit in the corner.
- Day 7 is twice as wide as now, so the best reward is seen from the first day.
- Must pass the picture test: a child who cannot read sees which card is today and what comes next.

## Tests
- Every day pays what its card shows.
- A save with every bow owned gets the same list as any other.
- The week count changes only day 7's coins.

## The richer list (issue 4739, switch `dailyRich`)

Derek, 2026-12-27: "promise a really good reward for day 2 and update loot table no need to be stingy".

It takes the place of the table above, and of `checkinNoSkip` (issue 3288), while the switch is on. `CheckinRules.RICH_REWARDS`.

| Day | Before (`checkinNoSkip`) | Now | Worth | Why |
|---|---|---|---|---|
| 1 | Royal Crate | Royal Crate | 3.2 | The free first gift. A pet on the first day |
| 2 | 10 supplies | **a sure Epic pet, Dragon** | 4.7 | What the leaving screen promises a new player. The pet's own picture, so a child wants it without reading |
| 3 | 3 Bombs | 2 Royal Crates | 6.5 | Two pets, no Commons |
| 4 | 2 Bubble Crates | 2 Star Crates | 7.0 | Two pets, each Rare or better |
| 5 | Lucky Hour | 3 Royal Crates | 9.7 | Three pets: a fuse comes sooner |
| 6 | 2 Royal Crates | 3 Star Crates | 10.5 | Three pets, each Rare or better |
| 7 | Star Crate and 1,000 coins | **a sure Legendary pet, King,** and 2,000 coins | 14.0 and the coins | The prize to come back for all week. The coins still grow with the week count (up to 5,000) |

- **Worth:** a pet counts how many times rarer than a Common its rarity is in the Bubble Crate (Common 1, Uncommon 1.5, Rare 2.3, Epic 4.7, Legendary 14); a crate is the average of its chance list. No day is worth less than the day before it. The spec sums it from the live chance lists, so a changed crate that breaks the order fails.
- **Why a named pet and not a crate on day 2:** a Royal Crate is day 1's picture already, and "Epic or better" from a crate is a chance to explain. A pet is one picture, one promise, no odds.
- **Again next week:** the same two pets come again. Three of one pet fuse into a star higher, so a repeat is never wasted.
- **Free crates keep their chances** on the card's badge. Nothing here is sold.
- **Pets off:** day 2 pays 1,000 coins and day 7 pays 3,000 more.
- **Gone from this card:** supplies, Bombs and Lucky Hour. Play gifts, the Market and the group gift still give them.
- **Saves:** no new field. A card in the middle goes on at its day, and a day already taken is not paid again.

Template: no.

## Day 2 is sure (issue 5297, switch `dayTwoSure`)

- **What:** a player who never claimed a daily gift and comes back on a later day of their own calendar has days 1 and 2 waiting together. One claim pays the Royal Crate and the Epic Dragon, and the card stands at day 2 taken.
- **Why:** the pet is what a new player is promised for tomorrow, and most leave before they claim day 1 (issue 5162).
- **On screen:** both cards glow and say Claim, and a tap on either takes both. The leaving screen says "TOMORROW, FREE EPIC PET!" also while day 1 waits.
- **Once:** a save that has claimed any day is paid as before. No new save field.

Template: no.
