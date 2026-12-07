# Crate types and pet odds

Issue 1892. Owner: Design-Agent. Build: Gameplay-Engineer. Models: Model-Agent. Review-QA checks every chance table here before anything ships (rule 9, `monetization-policy`).

Derek's words (2026-12-06):
> add more rarer pets to crates/adjust raritys and bonuses nobody wants to rarely see a legendary or epic when spinning ... you wan't to give them some hope can buff rates if needed

> make it so there are different types of crates in the game so we have more variety and more variety of pets / what they can do

## The idea in one line
Three crates, each with its own pets and its own kind of bonus, better chances for Epic and Legendary, and a luck counter that shows when an Epic is sure.

## Switch
`crateTypes` (odds, luck counter, new pets) and `crateKinds` (the three crates and what their pets do), both off by default (rule 16).

## The three crates
| Crate | Was | Pets do | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|---|---|
| Bubble Crate | the normal crate | Tips: more coins | 42% | 28% | 18% | 9% | 3% |
| Garden Crate | new | Speed: washes go quicker | 42% | 28% | 18% | 9% | 3% |
| Royal Crate | the good crate | Luck: rarer cats visit more | 0% | 40% | 35% | 18% | 7% |

Today the normal crate is 50, 26, 16, 6, 2 and the good crate is 30, 30, 24, 12, 4.
Inside a rarity every pet has the same chance. The gift crate and the check in star crate keep their own lists.

## Luck counter
- Each crate type counts the crates opened since the last Epic or Legendary from it.
- The 10th crate in a row with no Epic or better gives an Epic or better (Epic 75%, Legendary 25%).
- The crate window shows it as a picture and a number: an Epic chip with "in 4".
- The chance list says it in one short line, so the shown odds stay true. The server keeps the count in the save.

## What pets do
| Bonus | Common | Uncommon | Rare | Epic | Legendary | Limit when added together |
|---|---|---|---|---|---|---|
| Tips (coins) | as today | as today | as today | as today | as today | as today |
| Speed (wash steps and helper washes quicker) | 3% | 5% | 8% | 12% | 16% | 30% |
| Luck (share moved from Common cats to rarer ones) | none | 2% | 4% | 6% | 10% | the rare cats limit the game already has: 20%, or 30% with `bigSteps` |

- Stars multiply a bonus as they do today.
- Luck changes which cats visit, so the cat chance board shows the numbers with the player's pets counted in.
- A pet card shows its bonus as one picture and one number, with the pictures those perks already use: coin for tips, sponge for wash speed, sparkle for rare cats.
- A Speed pet speeds whoever it sits beside: the player's own hand washes, or that one helper's washes. A Luck pet counts from any slot. Speed and Luck pets give no tips.

## Pets
Names are ours and may change with the models.

| Crate | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|
| Bubble | Clover, Ghost | Ooze, Glitch | Angler, Nebula | Dragon, Pearl (new) | Blaze, Halo (new) |
| Garden (all new) | Sprout, Twig | Petal, Bumble | Fern, Finn | Thorn, Lotus | Bloom, Solstice |
| Royal (all new) | none | Page, Duchess | Knight, Jester | Prince, Princess | King, Queen |

20 new pets. Order for Model-Agent: Pearl and Halo first (they fix the Bubble Crate at once), then Garden, then Royal. A crate type ships when its pets are in.

## Where crates come from
| Crate | Earned | Bought |
|---|---|---|
| Bubble | Quests, Next goals, CatPass, Cat Hotel stays | Robux, as today |
| Garden | The weekly quest crate, CatPass, long Cat Hotel stays | Not sold at launch |
| Royal | Everywhere the good crate comes from today (check in day 2, the play gift, the Cat Index crate), CatPass level 12 and 24, the 8 hour Cat Hotel stay | Robux, as the good crate today |

- Any crate bought with Robux, or with coins that Robux can buy, shows its full chance list before the purchase and goes through the PolicyService gate (`CrateShopService.readPolicy`).
- The quest book's crate banner shows which crate it is with its own picture.
- No Robux price changes here. No crate is sold for coins: the Garden Crate is earned only, so there is no new paid random path. A coin price can come later behind its own switch.
- Check in day 7 stays the Star crate with its own list.
- Cat Hotel stays roll Garden and Royal crates only with `hotelBig` and `crateKinds` both on.

## Save and server
- Saved pets keep their kinds. Crates a save already holds: normal becomes Bubble, good becomes Royal.
- New in the save: the luck counter for each crate type.
- The server rolls. The client never sends a result.

## Assumptions made while Derek is away
- Three types at launch, not more.
- The luck counter is 10 crates.
- Royal Crate has no Commons.
- 2026-12-07, with the build (Gameplay-Engineer's questions): the Garden Crate is not sold, Luck keeps the game's own rare cats limit, and day 7 of check in stays the Star crate.

Template: no.
