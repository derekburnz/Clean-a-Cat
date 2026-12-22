# Walk-in spa and upgrade lines

Issues 1890 (walk-in spa) and 1864 (build menu redo). Owner: Design-Agent. Build: Gameplay-Engineer. Models: Model-Agent. Motion: Motion-FX-Agent.
Derek decided on 2026-12-06 that the walk-in spa is built before launch.

Derek's words (2026-12-06):
> expanding the entire spa area is a good idea and customers can actually walk into the shop (instead of doing it from outside) then have a counter inside for drop off and pickup of cats and chairs they can sit at then the upgrades for builds can be like upgrading seat types and amount inside for more meaningful upgrades instead of the huge amount of bloat it has right now

> have them mostly be locked at the start until things are met ... also make beginning builds really quick like 30seconds to 1min or max 5

> basically like linear upgrades as in you start with 3 front desk spots and can upgrade to 4 then 5 etc and tubs could start at like metal, then marble

## The idea in one line
The spa is one bigger room that customers walk into, and everything the player builds is a step on one of eight short lines, each step a real number going up.

## Switches
- `buildLines`: the menu, the lines, the locks and the new build times. Works in today's room. Ships first.
- `spaInside`: the bigger room, the inside counter, seats and the customers' walk. Needs `buildLines`.
Both off by default (rule 16). Both touch the first session.

## The room (spaInside)
From the street to the back wall:
1. Door. Customers walk through it. It never blocks the player.
2. Lobby. The counter runs across it. Left end is drop off (picture: cat with a down arrow). Right end is pickup (picture: clean cat with a sparkle).
3. Seats along the front wall, facing the tubs, so a waiting customer watches their cat get washed.
4. Wash floor behind the counter: tubs, rinser, brush table, dryer, bow table.
5. Doors at the back to the rooms: Cat Hotel, Garden.

Floor is about 1.6 times today's floor. The player's walk from counter to first tub stays as short as today.

## What a customer does
1. Walks in and goes to a free drop off place on the counter. The cat sits on the counter, as with `counterLine` today.
2. Walks to a free seat and sits. No free seat: waits standing by the door.
3. When the cat is done, stands up, walks to the pickup end, pays, the tip goes in the jar, and walks out.

Rules:
- Customers inside at once = counter places + seats. More seats and places mean a longer line can wait, which is what makes these upgrades matter.
- The player's steps do not change: take a cat from the counter, carry it to a tub, wash, carry it back to pickup.
- Server decides who sits where. The client only shows it.

## The eight lines (buildLines)
One row per line in the Build menu. A row shows only its next step. A step is locked until the step before it is built.

| Line | Start | Step 1 | Step 2 | Step 3 | Step 4 | What goes up |
|---|---|---|---|---|---|---|
| Counter | Worn counter, 3 places | Wood, 4 | Painted, 5 | Marble, 6 | Gold marble, 6 and tips +10% | Cats that can wait on the counter |
| Seats | none, owners stand | 2 seats, tips +10% | 3 seats, tips +15% | 4 seats, tips +20% | after launch | Owners who can wait (one more each step), and tips |
| More tubs | 1 tub | Second Tub | Third Tub | Fourth Tub | | Cats washed at once |
| Tub look | Tin | Wood, pay +10% | Porcelain, +15% | Marble, +20% | Gold, +30% | Coins for each wash, all tubs |
| Rinser | Hand Jug | Hose | Rain Shower | Spa Jets | | Rinse speed, as today |
| Stations | none | Brush Table | Blow Dryer | | | Pay bonus, as today |
| Sign | Worn sign | Wood | Neon | Gold | | What `doorSign` gives today; if nothing, customers arrive 10, 15 and 20% sooner |
| Decor | bare | Potted Plants | Rug Set | Bubble Wallpaper | Fish Tank, then Chandelier | What each item gives today |

Rooms stay single builds, each locked behind a line: Cat Hotel after the Third Tub, Garden after the Fourth Tub. With switch `hotelEarly` (issue 4000, Derek 2026-12-22) the Cat Hotel opens at Spa Level 2 with no tub first.
Parked until after launch, hidden from the menu: Front Garden, Warm Towel Rack, Grooming Room, Cat Cafe Corner, Rooftop Sun Deck. A save that already built one keeps it.

### Which rows are open at the start
Open: More tubs, Counter, Seats.
Locked, shown dark with a lock and a picture of what opens them:
- Rinser and Stations: after the Second Tub.
- Sign: after Counter step 1.
- Decor: after Seats step 1.
- Tub look: after the Third Tub.

### Prices and times
Existing ids keep their prices. New steps follow the same curve. Times are the change:

| Step on its line | Longest build time |
|---|---|
| 1 | 30 to 60 seconds |
| 2 | 5 minutes |
| 3 | 1 hour |
| 4 | 6 hours |
| 5 | 12 hours |

Nothing is ever over 24 hours. Second Tub stays 15 seconds. Third Tub drops from 30 minutes to 5 minutes. Fourth Tub drops from 4 hours to 1 hour.

New prices (coins): Seats 200, 1,200, 5,000 (Model-Agent's CleanACat_Build_WaitSeats1 to 3; times 45 seconds, 5 minutes, 1 hour). Tub look 800, 4,000, 12,000, 40,000. Counter keeps 300, 1,500, 6,000, 20,000. Sign keeps 800, 4,000, 15,000.

## The menu row
- Picture of the next step on the left.
- Pips for the line: filled for built, empty for to come.
- The number change in pictures and digits, not words: a seat picture with "2 → 3", a coin with "+5%".
- Price inside the button, as `buildPrice` draws it.
- A locked row is dark with a lock and the picture of the row that opens it. No sentence.

## Bonus sizes
Derek's rule from `bigSteps` (issue 1594) holds here: every bonus a build gives is 10% or more. The Seats' tips are added on top of the tips cap, as the Towel Rack's are, so no purchase is swallowed by the cap.

## Saves
- No id is removed or renamed. A line reads the ids a save owns to find its step.
- Counter1 to Counter4, SpaSign1 to SpaSign3, Rinser1 to Rinser4 and the tubs are the same ids on their lines.
- New ids: WaitSeats1 to WaitSeats3, TubLook1 to TubLook4. The save service change needs a "Claim work" issue (rule 15).

## Work list
Gameplay-Engineer
1. `buildLines`: lines table in BuildRules, the lock rule, the new times, the menu rows. No new models needed.
2. `spaInside`: customers walk in, drop off, sit, pick up and leave. Seats and places set how many wait.
3. Seats and Tub look steps with their bonuses. Server pays; odds are not touched.

Model-Agent
1. The bigger room shell with a door customers walk through.
2. The inside counter with a drop off end and a pickup end.
3. Seat tiers: WaitSeats1 to 3 are made (2, 3 and 4 seats). More tiers after launch.
4. Tub looks: tin, wood, porcelain, marble, gold. Sign: a worn one before wood.

Motion-FX-Agent
1. Sit down, sit idle, stand up, and the walk to pickup.

## Assumptions made while Derek is away
- Seats give tips and line size, not coins for each wash. Tub look gives the wash coins.
- Decor becomes one line. Five loose rooms are parked, not deleted.
- The Counter line starts at 3 places, as Derek said.

Template: no.

## Every build: keep, move or park (issue 1939)
Derek, 2026-12-06: "lots of old builds are now just floating / in wrong spot after spa/cat hotel reworks ... decide which don't fit the ideas behind building/upgrade progression that we had and which to keep / fix".

Rule: a build stays only if it is a step on one of the eight lines or a room. Everything else is parked: hidden from the menu and from the world, and a save that built one keeps it in the save so it can come back later.

| Build | Call | Where it goes |
|---|---|---|
| Second, Third, Fourth Tub | Keep | Wash floor, one row behind the counter, left to right |
| Counter1 to Counter4 | Keep | The inside counter; each step swaps the whole counter model |
| WaitSeats1 to 3 | Keep (new) | Front wall, facing the tubs |
| TubLook1 to 4 | Keep (new) | Swaps every tub's model |
| Rinser1 to Rinser4 | Keep, move | Fixed to the wall beside the first tub. Never free standing: the jugs in note 53 were floating mid floor |
| Brush Table, Blow Dryer | Keep, move | Right side of the wash floor, in wash order: tubs, brush, dryer, bow table |
| SpaSign1 to 3 | Keep | Over the door, outside |
| Potted Plants | Keep, move | The two corners by the door |
| Rug Set | Keep, move | Lobby floor in front of the seats |
| Bubble Wallpaper | Keep | Back wall |
| Fish Tank | Keep, move | Against the left wall of the lobby, never on the wash floor |
| Chandelier | Keep | Ceiling, middle of the lobby |
| Cat Hotel, Hotel Room 3 and 4 | Keep | Back left door (cat-hotel-2.md) |
| Garden | Keep | Back right door |
| VIP Room | Keep | Its door stays where it is |
| Second Builder | Keep | Not a world model |
| Warm Towel Rack | Park | The two racks in note 59 stand on the open floor |
| Garden, on a plot with the hotel wing (switch `hotelWing`) | Park | The wing covers the side yard. The row is hidden there; a save that already built it keeps both perks |
| Front Garden | Park | Clashes with the new door and the customers' walk |
| Grooming Room, Cat Cafe Corner, Rooftop Sun Deck | Park | No line; after launch |
| Bubble Bath, Pawdicure | Park | Already marked for later |

Parked builds that gave a bonus: a save that owns one keeps the bonus, shown as one line in the Build window ("Old builds: tips +10%"), so nothing bought is lost.

Switch: `buildPark`, off by default. With it on, parked ids leave the menu and their models are not placed. Model-Agent sets each kept build's anchor in the room file; Gameplay-Engineer reads anchors by id so nothing is placed by an old fixed offset.

## Spa tiers (issue 1989), the lean version for the first launch
Derek, 2026-12-07: "after every couple upgrades ... can then tier up spa with coins and that expands it making it bigger and look better on the outside ... players who join can look over and be like wow his spa is much better I want to get there" and "instead of showing locked behind an upgrade can show locked behind a tier".

Three tiers at launch. A tier up is one more build: it costs coins, takes time, uses a builder, and is the only thing that opens the next set of rows.

| Tier | To tier up you need built | Price | Time | What opens |
|---|---|---|---|---|
| 1, the start | nothing | | | Second Tub, Counter step 1, Seats step 1 |
| 2 | Second Tub, Counter step 1, Seats step 1 | 2,500 coins | 5 minutes | Third Tub, Counter step 2, Seats step 2, Brush Table, Dryer, Rinser steps 1 and 2, Spa Sign steps 1 and 2, Potted Plants, Rug Set, Cat Hotel |
| 3 | Third Tub, Counter step 2, Seats step 2, Brush Table | 20,000 coins | 1 hour | Fourth Tub, Counter steps 3 and 4, Seats step 3, Rinser steps 3 and 4, Spa Sign step 3, Bubble Wallpaper, Fish Tank, Chandelier, Garden |

Rule (as Gameplay-Engineer built it): a row that used to open behind a tier 1 build opens at tier 2, and a step never opens before its place on its line. A tier up needs only the builds that are in the game. A save's tier comes only from the tier ups it built, so an old save keeps later builds but must tier up to buy more. The show pieces of the starting spa come with the tiers: `Show_Tier2_Floor` and `Show_Tier2_Outside` at tier 2, `Show_Tier3_Walls` at tier 3 (issue 1993).
Tub look (switch `tubLook`, issue 1864) is split over two tiers: steps 1 and 2 (Wood 800, Porcelain 4,000) open with tier 2 (with `spaTiers` off they still wait for the Third Tub), steps 3 and 4 (Marble 12,000, Gold 40,000) at tier 3. It pays +10, +15, +20 and +30 percent of wash coins, best step only. Why the split: an 800 coin step must not sit behind the 20,000 coin tier up.

- The tier up row sits first in the Build tab with its own picture (the spa front at the next tier) and shows the things still needed as small pictures with ticks.
- A row from a later tier is dark with a tier badge: a shield with the digit 2 or 3. No picture of another upgrade and no sentence. This replaces the per row locks of `buildLines`; inside a tier the step before still has to be built.
- What changes outside, seen from the street by every player: tier 1 is a plain small front; tier 2 is wider with wood trim, an awning and a bigger sign; tier 3 is taller with a second storey front, marble, lights and a gold trim. Model-Agent makes the three fronts as swaps on the same footprint, so no plot gets bigger at launch. A growing floor is after launch.
- Inside, wall and floor looks follow the tier too (plain, painted, tiled), so the start is plain (issue 1993).
- Ids: SpaTier2, SpaTier3. The tier is read from the tier ups in the save's builds; no new save field.
- Switch `spaTiers`, off by default, needs `buildLines`. First session: tier 1 only shows four rows, which is the point.

Template: no.
