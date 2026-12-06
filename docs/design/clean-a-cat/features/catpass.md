# CatPass

Issue 1883. Owner: Design-Agent. Build: Gameplay-Engineer. Reward art: Model-Agent. Research: `docs/growth/catpass-research.md` (Growth-Agent).

Derek's words (2026-12-06):
> make a CatPass (kinda like a battlepass from other games) and have it give good rewards like crates and cat outfits for pets and spa themes ... this gives more meaning to actually finishing goals / quests then just the small amount of coins that means nothing to a mid to late game player

> have a paid track and a free track

Derek's answer on the decisions page (2026-12-06): one season is 4 weeks. The paid track's price is asked there next; the pick is 199 Robux.

## The idea in one line
Goals and quests give paw points, paw points fill 30 levels over 4 weeks, and every level gives a reward you can see.

## Switches
- `catPass`: the free track, the points and the window.
- `catPassPaid`: the paid track. Stays off until Derek has set the price and made the product. Needs `catPass`.
Both off by default (rule 16).

## Points
100 paw points fill one level. 30 levels, so 3,000 points for the whole pass.

| What you do | Points | Limit |
|---|---|---|
| Finish a daily quest | 30 | 3 a day |
| Claim a Next goal | 10 | 3 a day |
| Wash a cat by hand | 2 | 20 cats a day |
| Finish a weekly quest | 60 | 5 a week |

A full day gives 160 points, a full week of weekly quests 300. A player who plays on 15 of the 28 days and does the weekly quests reaches level 30. Missing days never locks anything.

## Free track (everyone)
| Level | Reward |
|---|---|
| 1, 4, 7, 11, 13, 16, 19, 22, 25, 28 | Coins: 200 at level 1, rising to 5,000 at level 28 |
| 2, 8, 14, 20, 26 | Spa supplies, 5 uses of one kind |
| 3, 9, 15, 21, 27 | A Bubble Crate |
| 5, 17, 23 | A build Finish now credit |
| 6, 18 | A pet outfit: bow tie, then sailor hat |
| 10 | A spa theme: Mint walls |
| 12, 24 | A Royal Crate |
| 29 | A pet outfit: crown |
| 30 | The season's pet, a fixed Epic pet that comes from nowhere else this season |

## Paid track (catPassPaid)
The same 30 levels, with one more reward on each. Every paid reward is fixed. Nothing random is on the paid track, so no paid random item is added and the maturity answers do not change.

| Level | Extra reward |
|---|---|
| Every level not listed below | Coins, twice the free track's amount at that level |
| 5, 15, 25 | A pet outfit only the paid track has |
| 10, 20 | A spa theme only the paid track has |
| 7, 17, 27 | Two Finish now credits |
| 30 | The season's pet at 2 stars and a gold frame for it in the Pets window |

- Sold as one developer product for each season, saved on the player. A developer product is a Robux item that can be bought more than once, which a game pass cannot.
- Buying late gives every paid reward already passed.
- No level skips for Robux.
- The server grants it from the purchase receipt, once.

## Rules for young players
- Days left show as a plain number beside a calendar picture. No ticking clock, no "hurry" words.
- When a season ends, every reward already earned and not claimed is given by itself.
- The window never opens by itself. The HUD button shows a "!" when a level can be claimed.
- The paid track is shown once, quietly, under the free one, with pictures of what it adds.
- Crates on the free track show their chance list, as every crate does.

## The window
- One track that scrolls sideways. Free rewards on top, paid under them with a small lock until bought.
- Each level is a big picture with its number. A full level shows a green Claim. Claimed shows a tick.
- A bar on top: points in this level, with the paw picture and digits.
- "Claim all" when more than one waits.

## Save and server
- New save part `catPass`: season number, points, levels claimed on each track, whether the paid track is owned, and today's counts for the limits. This needs a "Claim work" issue for the save (rule 15).
- Points are added on the server where quests, goals and washes already pay. No client message gives points.
- One remote to claim: track and level. The server checks the level is reached and not claimed.
- Season dates are in one shared table, so the client and server agree.

## Needs from other threads
- Model-Agent: 3 free outfits, 3 paid outfits, 1 free and 2 paid spa themes, the season pet. Pets do not wear outfits yet, so the first outfits are a single piece on the head or neck.
- Gameplay-Engineer: pet outfit slot, spa theme swap, the points and the track.
- Growth-Agent: store text and the go-live checklist line.
- Derek: the price, and making the developer product (account task).

## Assumptions made while Derek is away
- 30 levels and the point values above.
- Nothing random on the paid track.

Template: no.
