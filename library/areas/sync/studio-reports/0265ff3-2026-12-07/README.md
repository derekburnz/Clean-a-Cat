# PR 1945 Studio check (2026-12-07)

Build: local Rojo build of main c80223d (holds PR 1945 merge 0265ff3; dev publish run 47768177081 green).
Switches: dev's 430 on and 21 off (tools/opencloud/dev-switch-hold.txt), by a test script in the unsaved local copy. waitLeft and waitSeats turned on for item 6 only.
Save: local new save seeded with 50,000 coins, 5 stars, 3 Bubble Shampoo, 3 Silk Ribbon. Item 5 used a local old save (playSeconds 100000, stars 5). Derek's save not touched, dev and live not joined.
Studio closed 08:05 UTC.

| Item | Result | Pictures |
|---|---|---|
| 1 rarityMark, iPhone 14 | PASS. From the tub: no tags (31.6 px between cats, under the 35 px gem cutoff). Midway: gems only, apart. At the counter: whole tags, apart (68.9 px). | `1945-rarityMark-iphone14-*` |
| 2 Portraits and perfume | PASS in a local build: all 8 new coat portraits and the perfume picture draw as real images. Not seen inside the dev experience itself. | `1945-newCoats-portraits-perfume.png`, `1945-perfume-step.png` |
| 3 supplyStack | PASS. Shampoo and ribbon both Ready at once; one wash with a bow took one use of each (3 to 2); recap shows "Spa supplies +7". | `1945-supplyStack-*` |
| 4 buildLines, new save | PASS. Tub upgrade and Wood Counter open; Hand Jug and Wood Spa Sign dark with a lock. | `1945-buildLines-*` |
| 5 Issue 1911, old save | PASS. Met steps filled at load, finger hidden, openSpa and firstCustomer marked shown, no delay patch. The only card was "A gift for you!" (the seeded save had an unclaimed gift). | `1945-issue1911-oldsave-join.png` |
| 6 waitLeft and waitSeats | Take: owner stepped back 2.6 and walked left along z -32 to (-18.5, -32.3), never nearer the line than 3.2 (at the start). Chairs built (200 coins, 45 s); next owner stood at (-20.1, -33.9), 1.5 in front of Seat1. Pickup: owner moved about 9 studs in 0.4 s toward the entrance (looks like a snap), then left; the recap card covered the screen. | `1945-waitLeft-*`, `1945-waitSeats-*` |
