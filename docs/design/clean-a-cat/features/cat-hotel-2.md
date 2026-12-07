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

## Spare pets stay at the hotel (issue 2001), the lean version
Derek, 2026-12-07: "maybe make hotel where you send your spare pets instead of random cats", "make rewards based on their rarity and time", "and also their star level from fusing".

Switch `hotelPets`, off by default, needs `hotelBig`. With it on, a room's guest is one of the player's own pets in place of a random cat.

- Who can go: any pet the player owns that is not in a slot (the player's or a helper's). A pet in the hotel cannot be put in a slot or fused until it is back.
- Nothing is lost: the pet comes back at checkout, always. Closing the game does not end or lose a stay.
- Picking: tap a free room, the pet list opens with the spare pets only, tap a pet, tap a stay length. Pictures and digits; the pay shows before the stay starts.
- Stay lengths are the ones above. A pet stay's base pay is a quarter of a cat stay's, rounded to the nearest 10: 10 minutes 40, 30 minutes 100, 1 hour 190, 8 hours 1,000. Why: a spare pet is free to send and never runs out, so the hotel stays a side income.
- Pay = pet base pay x rarity x stars. The checkout roll is unchanged.
- No spare pet: the player can book a guest cat as before, and it pays the pet base x 0.6 (the Common pet rate), so a spare pet is never worse than none. Once the player has a spare pet the list shows pets only. The desk never shows a dead end and never points at crates.
- The base is rounded to 10, the product is not (a Legendary 3 star pet on 10 minutes pays 96).
- Guard rail (tested): against the hand rate of 1,764 coins an hour (tuning section 7), four rooms of x1 pets rebooked on the shortest stay pay at most 0.55 of it (960), and on 8 hour stays at most 0.3 (500). No room pays over 2.4 times its pet base. Four Legendary 3 star pets rebooked every 10 minutes (about 2,300 an hour) may pass the hand rate; accepted, it takes the rarest pets and a tap every 10 minutes.

| Rarity | x | | Stars | x |
|---|---|---|---|---|
| Common | 0.6 | | 1 | 1 |
| Uncommon | 0.8 | | 2 | 1.25 |
| Rare | 1 | | 3 | 1.5 |
| Epic | 1.3 | | | |
| Legendary | 1.6 | | | |

- The most a room can pay is 2.4 times the base (a 3 star Legendary): 9,600 coins for 8 hours. The least is 0.6 times. Guard rail: with every room full of 3 star Legendaries the hotel still pays less an hour than washing by hand at the same point of the game; Gameplay-Engineer checks this in the spec test with the helper guard rail numbers.
- The reward roll at checkout stays as written above, with its chances shown. A rarer pet does not change the roll's chances at launch, so there is one chance list to show.
- Passes that change coins do not apply to hotel pay.
- Server decides everything: which pet, that it is spare, the times and the pay. One remote to start a stay (room, pet id, length) and the existing checkout.

Template: no.
