# Building, the Cat Hotel, expeditions and looks on live 118 (2026-12-25)

Issue 4436. Live 118's commit with live's exact switches, then main of tonight with dev's switches. The real server code ran in the cloud with test players who build, finish, leave, come back, send pets and change looks at random; every step was compared with a second, independent sum. No Studio, no real phone.

## Result
No build, coin, pet or look is lost, doubled or stuck. Two bugs, both fixed on dev behind switches and not in live 118.

| Bug | Issue | Switch |
|---|---|---|
| Hotel Rooms 3 and 4 cost 11,000 coins together and give nothing since expeditions took over the hotel: no part of the spa changes and no room can be booked | 4441 | `roomsGone` (rooms leave the list, coins come back once) |
| The Bubble Wallpaper from a Decor Crate says it is in your spa, but the walls stay plain | 4442 | `crateWalls` |

## What was checked
- **Building**, six long random runs up to the last level, with one and two builders: times match the time shown, prices are taken once, a start with every builder busy is refused, a build that ends while the player is away, in a menu or mid wash waits for its tap and is never lost. Finish now: paid, cancelled, paid after the build had already ended (kept for the next one) and the same receipt sent twice (counted once).
- **The Build window**, the real client with the real server on dev's code: a double tap builds and pays once, a build that ends with the window open turns to Ready and finishes from the strip.
- **Cat Hotel:** pets left from before expeditions came still pay and come home, also in rooms 3 and 4.
- **Expeditions**, about 800 trips: wins match the shown chance (514 against 525.7 expected), each trip pays once with the right prize, a trip collected after 40 days is fine, a pet that is away cannot be sent again (fusing or placing it: refused too, checked in issue 4426).
- **Looks**, about 500 changes: what is worn, what stands in the spa and what is saved agree after every buy, swap, build, level up and rejoin. The plot is clean after the player leaves.

## Small things, left as they are
- A build that is ready but not tapped yet does not count as built for the next one. The window locks those rows, so nobody meets it.
- A Decor Crate with nothing left to give pays 1,250 coins. That is how it is written.

## How it was run
Scripts and a README: project shared folder `work/4436-building-hotel-expeditions/`. They build on the harness of issues 4407 and 4426.
