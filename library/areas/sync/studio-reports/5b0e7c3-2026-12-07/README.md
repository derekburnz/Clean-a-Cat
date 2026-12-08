# 5b0e7c3 (PR 1976) Studio check, 2026-12-07

Sync-Agent Studio check of main 5b0e7c3 (includes this PR). Local Rojo build, not the dev or live place; nothing saved or published, no Robux. Switches on: hotelBig, hotelRooms, hotelRing, hotelRoll (and the rest as in dev). The big hotel was placed (Stations.Hotel Big true, sign spots SpotHotelSign1 to 6 found). Test save seeded in Studio only (hotel stays set in the save template).

| # | Check | Result | Numbers |
|---|---|---|---|
| 1 | Ring fills clockwise, then glows and bobs when done | PASS | booked a 10 min stay in room 3: 0 of 24 pieces lit, 1 after the first 25 s, 5 a few minutes on; room 1 seen at 20 of 24, lit clockwise from the top with the gap at the top left, counted up 21, 22, 23, then all lit with its PointLight on; a done ring bobs about ±0.12 studs (7.48 to 7.71), a running ring stays still at 7.60; a free room shows nothing |
| 2 | Claim: cat and suitcase hop out, board spins and stops on the reward in the notice | PASS | suitcase and the guest's sitting cat leave the bed, the suitcase pops at the room front about 0.7 s in and the cat stays beside the board; board shown at 0.64 s, centre tile changed 13 times, landed at 2.38 s on "Bubble Crate! +5000 coins" and the notice read "Domino checked out: 5000 coins and a crate"; scene gone at 3.6 s. A second claim landed on supplies with the notice "+3 Speedy Soap" |
| 3 | A tap skips the spin | PASS | tap on the board about 0.9 s in: the whole scene was gone by 1.18 s (3.6 s without a tap); coins paid as usual |

Notes
- After a tap the board does not hold on the result: `skipped` also ends the HOLD loop, so the landed card is destroyed at once and the reward shows only in the notice. Fine if intended; if the tap should only skip the spin, the hold could ignore taps made before the landing.
- When Claim is pressed in the Cat Hotel window the window stays open and covers most of the board (frames in the captures). Using the bed's Check out prompt shows it clearly.
- From the corridor, room 1's ring sits behind the round side-wall sign of room 5 (SpotHotelSign5 at x 11.9, z 30.85), so room 1's fill is hard to see from the desk side (capture 1-rings-corridor-view).
- The board is an AlwaysOnTop BillboardGui, which Studio's screenshot and recorder tools do not draw; the spin and landing numbers above were read from the board's tiles and text in Play.
- Console: only Studio-only notices and the known asset type warning (rbxassetid 203785492). No HotelRoll or HotelRing warnings, no script errors.

## Captures

- 1-ring-room1-20-of-24-clockwise.jpg
- 1-ring-room1-done-glow.jpg
- 1-ring-room2-done-glow-room3-first-piece.jpg
- 1-rings-corridor-view-room1-behind-disc.jpg
- 2-claim-board-landed-supplies.png
- 2-claim-board-spinning.png
- 2-claim-cat-hop-studio-recording-sheet.png
- 2-claim-cat-hop-studio-recording.mp4
- 2-claim-frames-sheet.png
- README.md

Studio closed 17:03Z.
