# a96ea1b (PR 1967 merge) Studio check, 2026-12-07

Local build of a96ea1b (rojo build), not the dev or live place. Nothing saved or published.
Switches: dev's holds (22 incl. catVariants) except waitLeft and waitSeats turned on for this check; washSides off for run 2 only.
Save: local test save (SaveSchema seeded in Studio only): 50000 coins, 40 stars, stations SecondTub and WaitSeats1, jarTips 5, helpers Jo and Sam.

## Results

| Check | Result | Numbers |
|---|---|---|
| jarFullFx wobble every 2.4 s | PASS | wobble starts at 0.03, 2.04, 4.44, 6.86, 9.28 s (gaps 2.40 to 2.42 s); peak tilt 6.3 deg |
| jarFullFx sparkle every 2.4 s | PASS | burst over the jar lid at 0.04, 2.46, 4.87, 7.27, 9.68 s |
| ownerSit: owner stops in front of the seat | PASS | walks the row and stops at (-20.1, -33.5), 1.5 studs in front of Seat1 (-20.15, -32.35); OwnerSeat attribute set |
| ownerSit: owner sits | PASS | 0.5 s after stopping the body slides back over the seat, legs swing to level (leg up.Y 0.92 to 0.09), hips at seat height; see owner-seated-chair1.png |
| owner stands and walks to pick up the cat | FAIL | stands up (leg up.Y back to 0.91 to 0.99), starts toward the entrance, then jumps 8.78 studs in one frame to (-10.0, -29.2) and walks off; seen in both runs |
| third owner beside two chairs stays standing | NOT LIVE | one player can only have two owners waiting at once (cat in the tub and cat in the arms), so a third never queues. Rules check: WaitAreaRules.most(2) = 3, third spot (-25.55, 0.5, -33.85) beside the chairs, seats[3] = nil so no OwnerSeat and no sit |

## The jump (FAIL)

Frame log of run 2 (owner Vivi; only frames that moved more than 0.6 studs):

    0.00   (0.58, 0.50, -32.00)  taken at the counter, walks to Seat1 and sits
    247.63 (-10.00, 0.48, -29.22)  step 8.78 studs in one frame, standing
    250.84 gone (walked off and faded)

Run 1 (owner Sunny, 0.25 s samples): 13.6 s at (-18.8, -32.9) standing, 13.9 s at (-10.0, -29.3).
Likely cause (not ownerSit's code): OwnerPickup.meet starts the owner's walk from the seat to WaitAreaRules.PICKUP_SPOT, and when CatWalkOut reaches the meet point first it calls stop() and put(owner.copy, stand), snapping them there (src/client/Spa/OwnerPickup.luau lines 573 to 577). The chairs sit about 9 studs from the entrance, so the cat always wins.
A single frame jump cannot show in a still, so the log is the capture.

## Also seen

- rinse-stalled-92pct.png: run 1 rinse stuck at 92% for over 5 minutes after the cat turned (washSides on). Two puffs (PH_Suds2, PH_Suds4) were left on the far side, 0.76 to 1.18 studs from the nearest point a tap can hit, so they never pop. Same stall as the Bathtile visitor earlier today. Run 1's owner gave up after 300 s.
- Perfume step (White Tiger visitor): a tap and a drag on the cat filled it. PASS.
- Console: only Studio-only DataStore and MemoryStore notices and one asset type warning (rbxassetid 203785492). No script errors from this PR.

Studio closed 09:42Z.
