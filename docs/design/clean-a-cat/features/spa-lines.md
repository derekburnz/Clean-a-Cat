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

Rooms stay single builds, each locked behind a line: Cat Hotel after the Third Tub, Garden after the Fourth Tub.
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
