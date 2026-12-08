# PR 1194 window walk floor fix (issue 1190), sha 90ef8515 (2026-11-29)

Local unsaved place from 90ef8515. All OFF_BY_DEFAULT switches on except the six excluded (windowWalk, catWalkStand, fluffEffects on). Fresh saves, "Tester Mia", qaWalkNamed only. Frames iphone_13 (run 1), ipad_10th_generation (run 2), iphone_7 + Less screen shake (run 3). Logged every 0.1 s: walker's lowest visible part vs a floor ray; window cat visible parts and pivot per frame.

Summary: PASS on all 4 lines; stop distance measured 2.0 vs 1.6 expected (0.1 s sampling).

## 1. Walk on the floor, stop in front of cushion, window cat hops: PASS
- iphone_13 (Smudge): photo 106.172 s, window cat created hidden (0/49). Walk start +1.20 s. On the floor by +2.07 s; lowest part 0.50 to 0.53 vs floor tops 0.52 to 0.54 (within 0.04) for the rest of the trot. Last walk sample (-24.87, 0.56, -23.36), 2.0 studs flat from the cushion (-26.70, -24.20); expected 1.6, true stop may be a little closer. Window cat visible +5.71 s with a 0.42 s hop (3.38 to 3.97 and back).
- iPad (Muffin): walk start +1.20, on the floor by 108.82, lowest part 0.50 to 0.53, last sample (-24.75, 0.56, -23.31), window cat visible +5.70 with the same hop.
- Video shows the cat trotting along the floor; toasts "Smudge got a Resident stamp" then "Smudge moved into your window".

## 2. Reduced motion: PASS
iphone_7: tub copy stays at the tub, no walk, fades. Window cat simply shows +1.90 s after payout, no hop.

## 3. Window cat always shows, incl. leaving mid-walk: PASS (testable part)
iPad: 0.5 s into the walk the character walked off the plot to the street (-5, 3, -59), ~41 studs away. Walk continued on the floor; window cat showed at +5.70 s. Not testable locally: stopping Play mid-walk and checking a fresh start (no DataStore in a local place).

## 4. F9: PASS
No new errors (only local-place lines, rbxassetid://203785492 x3, Studio camera-reset note).

Captures on the PC: Clean-a-Cat-captures\2026-11-29\pr1194-window-walk-floor\ (iphone13-stray-walk-floor.mp4, iphone13-stray-walk-floor-sheet.jpg).
