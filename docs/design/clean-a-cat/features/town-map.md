# Town map: six spas round Bubble Square

Spec: Design-Agent. Build: Gameplay-Engineer. Town model: Model-Agent. Effects: Motion-FX-Agent. Switches, each off by default (rule 16): `townRing` (the new layout), `townMap` (the map button and fast travel), `townBoards` (leaderboards), `townStall` (the travelling stall), `eventBooth` (the event booth, see christmas-bells.md).

Derek's words (2026-12-08):
> I want to have a better town layout for the 6 spa's with some sort of better map where people don't necessarily have to leave their spa and walk around but it does have stations that they might be able to see on the map in town like a leaderboard or a limited stock item/pet being sold or an event themed map / event booth ... end goal is a new map thats easier to navigate might be worth switching player of server size for this if needed also

## The call in one line
The six spas stand in a ring round one round square, every front door facing it, so from your own door you see every station and every other spa. A map button takes you to any station and back home in one tap, so nobody has to walk.

## Why a ring
Today the six plots stand in one line 84 studs apart, so the far spa is about 420 studs from the other end and there is no middle. Catch a Cat Cafe solved the same problem with a Town Square in the middle of the street (its town layout v3): every station in one place, at most 5.5 s from any door. A ring goes one step further for six spas: every door is the same distance from the middle, so no player gets the far plot.

## Server size: stays 6
- Six spas make a hexagon, the simplest ring, and keep each walk-in spa as big as it is now.
- Eight would need the ring 33 percent wider (each spa is about 70 studs across), so the square would be farther from every door, and the hotel wing and spa tiers grow the plots further.
- A soft launch has few players; a server of six fills sooner and feels busy.
- Roblox counts the max players as the experience setting. It stays 6, and `SpaLayout.PLOT_COUNT` stays 6. If the soft launch shows full servers and a wish to play with more friends, 8 can be a later issue with a bigger ring.

## Layout (north is up, numbers in studs)
- Bubble Square: a round plaza, radius 60, in the middle. Paved, a safe walk with no cats or customers crossing it.
- The fountain in the middle: a giant clawfoot bathtub overflowing with bubbles and a cat statue on the rim (radius 8). It is the landmark seen from every door.
- Six spas on a ring at radius 150 from the middle, one every 60 degrees, each turned to face the fountain. Spa 1 is south (nearest the camera at spawn), then clockwise. Each spa keeps its whole plot, yard and hotel wing behind it, so the ring grows outward, never into the square.
- Between each pair of spas, a short garden path (12 wide) runs from the square to the back gardens, with trees and lamps, so the spas do not touch.
- Six station spots on the square's edge, each in the gap between two spas, so no station stands in front of a door:

| Spot | Station | What it does |
|---|---|---|
| South west | Leaderboards | three boards, see below |
| West | Travelling Stall | limited stock, see below |
| North west | Event Booth | the event's shop and daily gift (christmas-bells.md); out of season it shows the next event's picture |
| North east | Codes Stall | from store-tabs.md |
| East | Street Board | what's new and thank you (street-board.md) |
| South east | Gift Stand | the free pet for joining the group, moved out of each spa so it has one home |

- Customers walk in from six paths between the spas, from the edge of the map, never across the square.
- The ground past the ring: low hills, trees and a soft wall of fog at radius 360, so the town reads as one round island. The backdrop (`worldBackdrop`) fills the rest.

## Spawning and the camera
- A player spawns at their own spa's front step facing in, not in the square. So the first thing a new player sees is their spa, with the square behind them when they turn.
- A visitor joining a friend spawns at the friend's front step.

## The map button
- A round button on the left side column with a folded map picture (`townMap`). A tap opens the map card. It never opens by itself.
- The card is a top down picture of the ring: six spa roofs, your own with your avatar's face and a gold ring, others with their owners' faces. Six station pins round the square, each its own picture.
- A pin shows a small red dot only when it has something new for this player: the stall restocked since the last look, a daily gift ready at the booth, a code never used. Never more than one dot per pin.
- A tap on a pin opens a small card above it: the station's picture, what it has now as pictures (the stall's three items, the top three faces of a board), and a big "Go" button with a running cat picture.
- "Go" moves the player in front of that station in one short fade (0.4 s). A "Home" button with a house picture then shows above the map button until the player is back on their own plot; a tap takes them to their front step.
- A tap on a spa roof does the same for that spa (visit). Your own roof is "Home".
- Carrying a cat: "Go" and "Home" are dimmed with a cat picture, so a cat is never dropped in the square.
- Server: one remote `TownTravel(spot)`, spot from a fixed list, rate limited to one each 2 s, refused while carrying, and the server moves the character. The client never sends a position.

## Leaderboards (`townBoards`)
Three boards side by side, each with a big picture over it, top 10 by display name, all time and this week (two tabs as two picture buttons: a star for all time, a calendar for this week).

| Board | Picture | Ranks |
|---|---|---|
| Washers | a sponge | cats washed by hand (this week resets Monday 00:00 UTC) |
| Collectors | the Index book | Cat Index entries found |
| Best spa | the spa front | coins a minute at the spa's best, as the HUD shows numbers |

- The player's own place shows at the foot of each board even if it is not in the top 10 ("You: 48th").
- The first place on each all time board wears a small gold crown over their head in game, the same crown on every board they lead.
- The server keeps them in OrderedDataStores, writes at most once a minute a player, reads every 2 minutes. Display names only, which Roblox already filters. No user id is shown.
- The map card shows the top three faces of each board.
- As built (issue 2049): Washers counts hand washes from the day `townBoards` goes on (older washes were never stored). Best spa counts spa earnings only (a hand wash's pay and tip, and helper washes) over the last 5 minutes as coins a minute; rewards such as the tip jar collect, hotel stays, codes, check-in, quests and the CatPass never count, so no reward or Robux buy can set a record. Stores are named `CleanACat_Board_v1_<board>_all` and `_w<week>`; old weeks are simply never read again. The map card's faces are not built yet (UI follow up).

## Travelling Stall (`townStall`)
A cart with a striped roof and a cat seller. Derek asked for a limited stock item or pet. For a young audience the stock is limited per player, not shared, so children never race each other for one pet.

- Three slots: a pet, a supply bundle and a spa decor piece. Each slot shows exactly what it sells. Nothing random.
- Stock: each player may buy each slot once until the next restock. The card shows "1 left" for you, then a tick.
- Restock every 3 hours on the server clock from 00:00 UTC, the same on every server, so friends see the same stall. The card shows the restock time as a clock picture and the time ("Next 15:00"), never a countdown and never "hurry".
- Prices in coins (and bells during the event), never Robux. Bells or coins can't be bought for Robux, so it stays out of paid random and paid currency rules.
- The pet slot picks from a pool of 12 pets: 6 crate pets at a fair coin price and 6 stall only pets that are found nowhere else (Model-Agent makes them later; until then the pool is crate pets only). A stall only pet comes round about once a day.
- Prices: pet by rarity Common 2,000, Uncommon 5,000, Rare 12,000, Epic 30,000 coins (no Legendary in the stall); supply bundle 1,500; decor 3,000 to 8,000.
- The rotation is seeded from the restock slot number, so every server shows the same and nothing is stored.

## Station looks (Model-Agent)
`CleanACat_Area_TownRing` (the square, fountain, paths and ground), `CleanACat_Prop_Leaderboards` (three boards with a `Screen` part each), `CleanACat_Prop_TravelStall`, `CleanACat_Prop_EventBooth` (with swap pieces for the Christmas dressing), and the codes stall from store-tabs.md. Spot attachments named `Spot_<Station>` and `Plot1` to `Plot6` with their facing. Street triangle budget as today (issue 1490), the fountain is the hero piece.

## Phones
- The map card fills at most 70 percent of a small phone's height; pins are at least 44 px.
- From the front step of any spa, the fountain and at least four stations are on screen with the default camera.

## First session
`townRing` changes where a new player stands, so it ships behind its switch with the first session unchanged in every other way: the tutorial steps happen inside the spa as now, and the map button appears only after the tutorial.

## Economy and retention answers
- Faucets: none new. Sinks: the stall (coins). The leaderboards pay nothing.
- Why come back: the stall restocks every 3 hours with a stall only pet now and then; the boards' week resets every Monday; the event booth's daily gift.
- Pressure: no countdown, no shared stock, nothing sold for Robux at any station.

## Tests
- `TownTravel` refuses an unknown spot, a carrying player and a second call within 2 s.
- The stall's three items are the same on two servers for the same slot, and a second buy of a slot in one restock is refused.
- With `townRing` off the line street is placed as today.

Template: yes for the ring, map and travel; no for the stall's items.
