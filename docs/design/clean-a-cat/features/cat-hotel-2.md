# Cat Hotel rework

Issue 1860. Owner: Design-Agent. Build: Gameplay-Engineer. Building: Model-Agent. Roll scene: Motion-FX-Agent.

Derek's words (2026-12-06):
> cat hotel needs a complete rework much bigger its way too cramped and a much cooler design, way more coins with chance of rare loot/rewards shown better ... have a animation/vfx scene with a roll for what you get when you claim them, the longer the stay the better the rewards chances don't make low amount of coins like 60/200/360 also maybe don't make the stays so long make it like 10 minutes, 30minutes, 1h, 8h ... Also the rooms in the cat menu are shown pretty poorly make it way more obvious

## Switch
`hotelBig`, off by default (rule 16). Needs `catHotel`.

## Stays and pay
| Stay | Coins | Today |
|---|---|---|
| 10 minutes | 150 | none |
| 30 minutes | 400 | none |
| 1 hour | 750 | 60 |
| 8 hours | 4,000 | 360 |

The cat's rarity multiplies the coins, as today. The 4 hour stay goes. A stay already running when the switch goes on ends and pays by the rules it started with.

## The roll at checkout
Every stay rolls one reward on top of its coins. The longer the stay, the better the list. The list for a stay is shown, with pictures and percents, on the stay's button before the player picks it.

| Reward | 10 min | 30 min | 1 hour | 8 hours |
|---|---|---|---|---|
| Coins again (pay twice) | 15% | 20% | 25% | 30% |
| 3 uses of a spa supply | 5% | 10% | 12% | 0% |
| Bubble Crate | 0% | 5% | 10% | 20% |
| Garden Crate | 0% | 0% | 3% | 12% |
| Royal Crate | 0% | 0% | 0% | 6% |
| Coins five times | 0% | 0% | 0% | 2% |
| Nothing extra | 80% | 65% | 50% | 30% |

- Stays cost nothing and cannot be bought or sped up with Robux, so this is not a paid random item. If a Robux skip is ever added, the PolicyService gate and `monetization-policy` apply first.
- Garden and Royal crates need `crateTypes`; while it is off their share goes to the Bubble Crate.
- The server rolls at checkout. The table lives in one shared module, so the shown percents are the rolled ones.

## The roll scene (Motion-FX-Agent)
About 3 seconds, at the room's door:
1. The door opens and the cat walks out with its suitcase.
2. The suitcase pops open and the stay's reward pictures spin past in a row.
3. The row stops on the reward with a burst in its colour, and the coins fly to the counter.
A tap skips it. With reduced motion it is one card with the reward and no spin. The reward is already saved before the scene plays.

## The building (Model-Agent)
- About twice the floor. A lobby with the desk, then the rooms in a row with open fronts, so each sleeping cat is seen from the lobby.
- Over each room: a sign with the cat's face and a ring that fills as the stay runs. A full ring glows and bobs.
- 4 rooms at launch, as today. Space left for rooms 5 and 6 later.
- Look: a small grand hotel. Warm lights, a carpet runner, a bell on the desk, a key board behind it.

## The window
- One big card for each room.
- A room in use: the cat's picture, the ring with the time left in digits, and the pictures of what this stay can win. When done, a big green Claim.
- An empty room: a "+" and the four stay buttons. Each button shows a clock with the time, a coin with the pay, and the best reward's picture with its percent. Tapping the reward pictures opens the stay's full list.
- A locked room: dark with a lock and its price in the button.
- "Claim all" when more than one room is done.

## Save and server
- A stay keeps its length in minutes, so the saved stay needs a new field or a new meaning for the old one. This needs a "Claim work" issue for the save (rule 15).
- The server checks the room is free, the stay length is one of the four, and at checkout that the time has passed.

## Assumptions made while Derek is away
- The coin numbers and percents above.
- Stays stay free.

Template: no.
