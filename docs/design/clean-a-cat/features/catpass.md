# CatPass

Issue 1883. Owner: Design-Agent. Build: Gameplay-Engineer. Reward art: Model-Agent. Research: `docs/growth/catpass-research.md` (Growth-Agent).

Derek's words (2026-12-06):
> make a CatPass (kinda like a battlepass from other games) and have it give good rewards like crates and cat outfits for pets and spa themes ... this gives more meaning to actually finishing goals / quests then just the small amount of coins that means nothing to a mid to late game player

> have a paid track and a free track

Derek's answers on the decisions page (2026-12-06): one season is 4 weeks, and the paid track costs 199 Robux.

## The idea in one line
Goals and quests give paw points, paw points fill 30 levels over 4 weeks, and every level gives a reward you can see.

## Switches
- `catPass`: the free track, the points and the window.
- `catPassPaid`: the paid track, 199 Robux. Stays off until Derek has made the product. Needs `catPass`.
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

Order changed on 2026-12-07 (issue 1983, Derek: "show good rewards early on in the paid pass ... to help entice ppl to buy it"). The first card a player sees on the Paid row is an outfit, and no two coin cards sit side by side in the first eight levels.

| Level | Extra reward |
|---|---|
| 1, 8, 20 | A pet outfit only the paid track has (level 1: the Flower crown) |
| 2, 6, 12, 22, 27 | Two Finish now credits: the 1 hour size at 2 and 6, the 4 hour size at 12, 22 and 27 (switch `passPaidEarly`) |
| 4, 15 | A spa theme only the paid track has |
| 30 | The season's pet at 2 stars and a gold frame for it in the Pets window |
| Every other level | Coins: 1,000 at level 3, rising to 10,000 at level 29 |

The same things as before, moved forward, with two more Finish now cards in place of two coin cards. Nothing random is added.

- Sold as one developer product for each season, saved on the player. A developer product is a Robux item that can be bought more than once, which a game pass cannot.
- Buying late gives every paid reward already passed.
- No level skips for Robux.
- The server grants it from the purchase receipt, once.

## No build skips (issue 4736, switch `noSkipRewards`)
Derek, 2026-12-27: "Remove all build skip rewards and replace it with other stuff". While the switch is on, these stand where the Finish now credits stood. Every other level stays as it is.

2x coins is the check in card's Lucky Hour: every hand wash pays double. It counts play time only, adds to any time still running, and the clock on the HUD shows it.

**Paid track** (every reward fixed, nothing random)

| Level | Before | Worth | Now | Worth, new player to late |
|---|---|---|---|---|
| 2 | 2 Finish now, 1 hour | 600 coins | 30 min of 2x coins | 800 to 6,000 coins |
| 6 | 2 Finish now, 1 hour | 600 coins | 30 min of 2x coins | 800 to 6,000 coins |
| 12 | 2 Finish now, 4 hours | 1,200 coins | 60 min of 2x coins | 1,600 to 12,000 coins |
| 22 | 2 Finish now, 4 hours | 1,200 coins | 60 min of 2x coins | 1,600 to 12,000 coins |
| 27 | 2 Finish now, 4 hours | 1,200 coins | 60 min of 2x coins | 1,600 to 12,000 coins |

With `passPaidEarly` off the credits stood at 7, 17 and 27: those give 30, 60 and 60 minutes.

**Free track**

| Level | Before | Worth | Now | Worth, new player to late |
|---|---|---|---|---|
| 5 | 1 Finish now, 1 hour | 300 coins | 15 min of 2x coins | 400 to 3,000 coins |
| 17 | 1 Finish now, 4 hours | 600 coins | Royal Crate | a pet, never a Common |
| 23 | 1 Finish now, 4 hours | 600 coins | 30 min of 2x coins | 800 to 6,000 coins |

- **Worth of 2x coins:** washing by hand pays about 1,600 coins an hour in a player's first hour and up to 12,000 with late builds (`tuning.md` sections 6 and 11), and that is what an hour at 2x adds. So even a new player gets more than the skip was worth.
- **While Lucky Hour is switched off** a level pays 40 coins a minute, more than its skips were worth.
- **Claimed levels** stay claimed and are not paid again.
- **Skips still held** turn into coins once: 100, 300, 600, 1,200 or 2,000 each, by size. One bought with Robux counts the same.

## Christmas Pass (passChristmas, issue 2207)
**Ending (2026-12-27, issue 4742):** `cosmetic-crate.md`, "Cat Pass, this season", replaces the bells, rolls and event dates below.

While Winter Bells runs (christmasEvent and its dates, Dec 12 to Jan 4) and `passChristmas` is on, some levels give Christmas items. Same 30 levels, same points, same price. Coins, supplies, Finish now, Royal Crates and the season pet do not change. Claimed levels keep what they gave; only unclaimed levels change.

Free track:

| Level | Season reward | Christmas reward |
|---|---|---|
| 4 | 300 coins | 100 bells |
| 6 | Bow tie | Santa hat |
| 9 | Bubble Crate | 1 free snow globe roll |
| 10 | Mint walls | Wreath |
| 13 | 1,000 coins | 150 bells |
| 18 | Sailor hat | Knit scarf |
| 21 | Bubble Crate | 2 free snow globe rolls |
| 27 | Bubble Crate | 200 bells |
| 29 | Crown | Elf hat |

Bells on the free track: 450 (the 1 and 2 rolls are tokens, not bells), under a tenth of the 9,100 the shop costs. Pass bells are outside the 350 a day cap. The free items count for the collection luck (source `pass`).

Paid track: each outfit or walls level gives a Winter Bells item and its own item as well, so an owner gets more, never less. No bells and no rolls: nothing random and no event currency comes with Robux through the pass. The Winter Bells items from it are looks only (source `robux`, no collection luck).

| Season item | Christmas item given with it |
|---|---|
| Flower crown | Reindeer antlers |
| Scarf | Snowflake collar |
| Top hat | Lit tree |
| Peach walls | String lights |
| Lilac walls | Snowy roof |

What a player gets when things change:
- An item already owned, or a claim after the event ended, gives the level's season reward instead (the paid track: its own item).
- After Jan 4 the season rewards come back for every unclaimed level; the season ends Jan 7 and pays what is left as always.
- An owner of the paid track loses nothing: every paid level still gives its season item, coins and Finish now.
- Levels 9 and 21 give free snow globe roll tokens (issue 2243, PR 2444), spent as the x1 roll at the booth before any bells, with the odds shown on the card first. Tokens count for collection luck (source `pass`). If the snow globe is switched off, or the event is over, a roll gives its price in bells (100 each) or the level's season reward instead. Tokens left when the event ends turn into coins at 100 bells each. A player holds at most 10.

## Season 2: Starry Nights (issue 4803)
Jan 6 to Feb 3, 2027, both at 7 PM ET, 4 weeks at 199 Robux as season 1. A night sky for January: moon, stars, clouds and a rainbow, nothing of Christmas. Same levels and counts as season 1; only the looks and the pet change. In the code since issue 4769: `CatPassRules.SEASONS`, where each season lists its own looks.

**Free track**

| Level | Reward | Id | What it is |
|---|---|---|---|
| 6 | Moon collar | outfit `MoonCollar` | Neck: a gold crescent moon on a little cloud under the chin |
| 10 | Moonbeam walls | theme `Moonbeam` | Butter yellow walls, sky blue beams, a moon on the banners |
| 18 | Night cap | outfit `NightCap` | Head: a striped sleeping cap flopping over, a star on its tip |
| 29 | Shooting star | outfit `ShootingStar` | Head: a big gold star with a three colour tail |
| 30 | Snooze | pet `Snooze`, Epic | A sleepy moon cat with cloud wings, from nowhere else this season |

**Paid track** (every reward fixed, nothing random)

| Level | Reward | Id | What it is |
|---|---|---|---|
| 1 | Rainbow cloud | back `RainbowCloud` | Back: a whole rainbow behind the head, a cloud at each end. The best one, so a buyer sees it first |
| 4 | Rainbow walls | theme `Rainbow` | Sky blue walls, lanterns in five colours, a rainbow over the middle of the room |
| 8 | Star shades | face `StarShades` | Face: gold star sunglasses |
| 15 | Starry night walls | theme `StarryNight` | Violet walls and beams, white trim, a lit gold moon with three stars over the middle |
| 20 | Stargazer hat | outfit `StargazerHat` | Head: a tall bent night blue hat with a moon and stars |
| 30 | Snooze at 2 stars and its gold frame | pet `Snooze`, frame `GoldSnooze` | As season 1's pet |

**Where they are worn.** Rainbow cloud is a Back piece and Star shades a Face piece, so both go on over a hat or a collar. Season 1's were all Head and Neck.

**Wall colours for the code** (the reward pictures are drawn with these):

| Theme | Walls | Trim | Ceiling | Beams |
|---|---|---|---|---|
| Moonbeam | 250, 226, 140 | 255, 249, 242 | 255, 245, 210 | 143, 211, 254 |
| Rainbow | 150, 212, 246 | 255, 249, 242 | 222, 241, 252 | 255, 150, 180 |
| StarryNight | 150, 140, 220 | 255, 249, 242 | 220, 215, 245 | 142, 124, 240 |

They go in `ThemeInsideRules` (`INSIDE`, `TRIM`, `CEILINGS`) and `ThemeOutsideRules.PALETTES`. Each look also has a roof of its own, so it needs a line in `RoofLookRules.ROOFS` with `own` true, as Mint has.

No gold in trim or beams: plain gold reads olive by day and brown at night (issue 4862). Outside, Moonbeam's roof is its sky blue and not a shade of its walls, which would be mustard.

**What a player sees of another season** (issue 4769). A season's looks and pet are listed in the Index, the Looks window and the pass's outfits page only while that season runs, or once owned. So Starry Nights stays a surprise until Jan 6, and nobody is shown a season 1 look they can no longer get.

**A star never sits in the moon's arms** on any of these: that is a flag's and a faith's sign.

Template: no.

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

### Window fixes (issue 1983, Derek 2026-12-07)
Gameplay-Engineer builds these; the window files are on that branch.
- The lower row is named "Paid", not "Plus".
- The two rows never touch: 12 design px of clear space between the Free cards and the Paid cards, and each card keeps its own outline all the way round.
- Each picture sits in the middle of its card, left to right, in the top 60% of the card; the words sit in the bottom 40%. Same picture size on both rows.
- Price and Buy: one Buy button in the window with Roblox's own price, read from the product, never a typed number. It shows while `catPassPaid` is on and the product has a price. If the product is on sale, the regular price sits before it, crossed out with a red line (the `redStrike` look). No "percent off" badge unless both prices come from Roblox.
- Every reward has its own picture. Until a picture exists the card shows the kind's picture (outfit, theme, crate), never an empty card.
- Rewards a player can wear or use open from the window: the equip page of `passWear`.

## Save and server
- New save part `catPass`: season number, points, levels claimed on each track, whether the paid track is owned, and today's counts for the limits. This needs a "Claim work" issue for the save (rule 15).
- Points are added on the server where quests, goals and washes already pay. No client message gives points.
- One remote to claim: track and level. The server checks the level is reached and not claimed.
- Season dates are in one shared table, so the client and server agree.

## Needs from other threads
- Model-Agent: 3 free outfits, 3 paid outfits, 1 free and 2 paid spa themes, the season pet. Pets do not wear outfits yet, so the first outfits are a single piece on the head or neck.
- Gameplay-Engineer: pet outfit slot, spa theme swap, the points and the track.
- Growth-Agent: store text and the go-live checklist line.
- Derek: making the developer product at 199 Robux (account task).

## Assumptions made while Derek is away
- 30 levels and the point values above.
- Nothing random on the paid track.

Template: no.
