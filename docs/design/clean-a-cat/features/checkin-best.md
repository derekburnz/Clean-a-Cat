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

Template: no.
