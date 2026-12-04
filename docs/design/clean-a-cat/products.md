# Spa supplies: items with uses (issue 1571)

Derek, 2026-12-03: "the idea behind having products that have uses might be a good idea also can help vary rewards we give for things like quests throughout the game". Our own cat spa items; nothing copied from any other game. Switch `spaSupplies`, off by default.

## The items

| item (picture) | one use does | uses in a pack | coin price of a pack | why |
|---|---|---|---|---|
| Bubble Shampoo (a pink bottle) | the next cat washed by hand pays +25% coins | 10 | 120 | The plain "more coins" item: about 4 coins a use at the early 16 a cat, about 12 at 50 a cat, so a pack pays back once cats pay more; early on it mostly comes as a reward |
| Speedy Soap (a blue bar with lines) | the next hand wash's steps go 30% quicker, on top of the caps for that wash only | 10 | 100 | A wash that feels fast, still a job (a level 4 cat at every cap is about 12 s) |
| Silk Ribbon (a gold bow) | the next bow put on pays ×2 | 5 | reward only | A bow pays 2 to 4 coins, so a bought pack would never pay back; it comes from quests and milestones |
| Catnip Bubble Bomb (a purple ball) | the next customer who walks in is Rare or better, picked by the normal roll among Rare, Epic and Legendary | 3 | 600 | A goal for the Cat Index; customers are earned, never sold, so this is not a paid random item |

## How it works

- A small **Supplies** button by the tool tray shows the items held, each a picture with its uses ("x7"). Tap one to have it ready: it glows, and the next wash (or bow, or customer) uses it. Tap again to put it away. Only one item is ready at a time, so the effects never stack.
- Nothing is used up until it does its job, and a ready item stays ready through a rejoin.
- Packs are bought in the Supplies window (its own side button) for coins. No Robux, and no random contents. If a Robux pack ever comes, it is a fixed pack with its contents shown, and it follows `monetization-policy`.
- The server keeps the uses in the save, checks every use (Rule 3: the client asks, the server decides) and rate limits the ready tap.

## As rewards

Quests, check in days and Index milestones give a few uses on top of their coins, never in place of them, so no reward pays less: the day's third daily quest (all three done) 2 Bubble Shampoo, the weekly crate (all weekly quests done) 3 Speedy Soap, check in day 5 one Catnip Bubble Bomb, the Common tab's half milestone 5 Silk Ribbons. Each reward says the item with its picture ("x2 Bubble Shampoo").

## Caps (tuning.md)

| key | value |
|---|---|
| `supply.max` | 99 uses of each item held; a reward past that is paid as coins at the pack's price per use |
| `supply.oneAtATime` | one ready item; its effect is added after the build, pet and Index bonuses and outside their caps |
| `supply.guardRail` | none of the four helps helpers, so section 7's sum is unchanged; Bubble Shampoo used on every cat lifts the bare hand washer from 0.93 to about 1.1 coins a second, ((13.75 × 1.25 + 4) / 19 s), only while uses last |

## Build issues

- Gameplay: the save (uses per item, the ready item), `RequestReadySupply(item?)` and `RequestBuySupply(item)`, the effects at wash, bow and customer time, rewards that give uses.
- Design-Agent (UI): the Supplies side button and window (built, PR 1653), the reward lines with pictures.
