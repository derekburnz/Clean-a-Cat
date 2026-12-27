# Christmas event: Winter Bells

**Ending (2026-12-27, issue 4742):** `cosmetic-crate.md` says where every item here goes and what leftovers turn into. It wins where the two differ.

Spec: Design-Agent. Build: Gameplay-Engineer. Models: Model-Agent. Snow, lights and the bell burst: Motion-FX-Agent. Switch `christmasEvent`, off by default (rule 16), needs `eventBooth` (town-map.md). It replaces the earlier "no Christmas before launch" call (Derek, 2026-12-08).

Derek's words (2026-12-08):
> maybe have a temporary currency with a christmas event and make it so you can earn a Christmas themed currency like bells by doing lots of tasks you already would do in game to buy christmas themed cosmetics with small buffs that you can buy from a Christmas themed shop and equip cosmetics onto your pets / cosmetics to change the way spa looks etc... something that can be grinded towards and come back the next day for not just the game

## Dates
- Opens Sat 2026-12-12 15:00 UTC (10 AM ET; Derek 2026-12-08, moved from Dec 9). Closes Mon 2027-01-04 00:00 UTC. 23 UTC days, the first one partial.
- The dates live in one config row; the server's clock decides. If launch moves, the start moves with it by changing that row.

## Bells
A bell picture with a number on the HUD next to the coins, only while the event runs.

Earned only by playing, never bought:

| Task | Bells |
|---|---|
| A cat washed by hand | 3 |
| A daily quest done | 20 |
| A weekly quest done | 60 |
| A Next goal claimed | 10 |
| A hotel stay collected | 10 |
| The daily bell gift at the Event Booth (first visit each UTC day) | 50 |

- Hand washes and helper washes: only hand washes pay bells, so a player has to play, and helpers cannot farm them.
- Daily cap: 350 bells a UTC day from washes, quests, goals and hotel (the gift comes on top). A bell bar under the bell count fills to 350 and shows a moon picture when full, with no words: tomorrow fills it again. About 40 minutes of play fills it.
- Bells are server side only, in the save as `bells` (number) and `bellsDay` (day number and earned today). One new save field set, so a claim on `SaveSchema.luau` comes first.

## Daily return
- The daily bell gift (50) at the Event Booth, one tap. The booth's map pin shows a dot when it is ready.
- The daily bell bar.
- Day 7, 14 and 21 of play in the event (days played, not in a row): a free present at the booth with one shop item picked by the player from the cheapest three they do not own. Missing a day loses nothing.

## The Christmas Shop (at the Event Booth)
Fixed prices in bells. Nothing random. Nothing for Robux. Every item shows its picture, price and its small buff as an icon and a number ("+2%" over a coin).

Pet outfits (worn by every pet, through `passWear`'s outfit slot):

| Item | Bells | Buff while owned |
|---|---|---|
| Santa Hat | 400 | +1% wash coins |
| Knit Scarf | 400 | +1% wash coins |
| Reindeer Antlers | 700 | +2% helper speed |
| Elf Hat | 900 | +2% patience |
| Snowflake Collar | 1,000 | +2% rare customers |

Spa looks (each a piece that stands in the spa or changes a part of it, through `passWear`'s theme slot):

| Item | Bells | Buff while owned |
|---|---|---|
| Wreath on the door | 300 | +1% tips |
| String lights on the front | 600 | +1% tips |
| Snowy roof | 800 | +1% wash coins |
| Lit tree by the counter | 1,000 | +2% tips |
| Gingerbread counter | 1,000 | +2% wash coins |

The event pet:

| Item | Bells | |
|---|---|---|
| Jingle, an Epic pet: a white cat with a red knit jumper and a gold bell that rings when it hops | 2,000 | its perk is an Epic crate pet's, no more |

- Total for everything: 9,100 bells. A full day gives 400 (the bar and the gift) and the three presents cover about 1,100 of the cheapest items, so a player who plays every day buys it all in about 20 of the 23 days: a real grind with the event pet as the top goal. A player who plays half the days (about 4,400 bells) still gets Jingle and a few looks.
- Buffs are small and kept after the event. All Christmas buffs together are at most +5% wash coins, +4% tips, +2% helper speed, +2% patience, +2% rare customers, and they count inside the existing caps (pets and Index, tuning sections 10 and 16), so the guard rails hold.
- An outfit is worn by choice: owning gives the buff, wearing is only the look, so a child can keep any look they like.

## When it ends
- Items, Jingle and buffs are kept forever.
- Left over bells turn into coins at 10 coins a bell, shown once on the first join after the end with a bell flying into the coin count. Nothing is lost.
- The shop closes; the booth shows next event's picture.

## The town in the event
- Snow on the ground and roofs of the square, a lit tree beside the fountain, string lights between lamp posts, soft snowfall (Motion-FX, Reduced Motion keeps the snow on the ground and stops the falling flakes).
- The Event Booth wears its Christmas dressing: a red and white striped roof, a big bell and a cat in a Santa hat.
- Customers: four of the townsfolk wear scarves and hats (Model-Agent swaps on the existing figures).

## Young audience and money
- Bells are never sold and no item costs Robux, so there is no paid currency and no paid random item. A future paid bell boost would need its own spec and the monetization review.
- No countdown clocks on items, no "last chance" words. The end date shows only on the booth as a calendar picture with "Ends Jan 4".
- Everything is picture first: bell, item, price, buff icon.

## Economy and retention answers
- Faucet: bells only, capped per day; coins only at the end (at most about 92,000 for a player who saved everything, less than a day of a mid game spa).
- Sink: the whole shop, 9,100 bells.
- Why come back: the daily gift, the daily bar and the day 7, 14 and 21 presents.
- Pressure: none of the hurry kind.

## Models and art (Model-Agent)
Five outfits as `CleanACat_Outfit_<Id>`, five spa looks as `CleanACat_Theme_<Id>` pieces, the Jingle pet, the booth's Christmas dressing, snow covers for the square, the tree, the lights, four townsfolk swaps, and a picture of each for the shop. A bell icon for the HUD.

## Tests
- A wash by a helper pays no bells; the day cap holds; the gift pays once a UTC day.
- A buy needs the bells and the event to be running; a second buy of an owned item is refused.
- Christmas buffs never push any total past its cap.
- After the end, bells turn to coins once and the count is zero.

Template: no.
