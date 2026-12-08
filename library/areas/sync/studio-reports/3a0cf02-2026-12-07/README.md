# 3a0cf02 (PR 1965 merge) Studio check, 2026-12-07

Local build of 3a0cf02 (rojo build), not the dev or live place. Nothing saved or published. No Robux, no live join.
Switches: dev's holds at 3a0cf02 except spaInside and waitSeats, which were on for this check (set in the local place only).
Save: local test save (SaveSchema seeded in Studio only): 50000 coins, 40 stars, stations SecondTub and CatHotel, jarTips 4, supplies 3/3/2/3. For the last check only: finishCredits 2 of each tier.

## Results

| Check | Result | Numbers | Capture |
|---|---|---|---|
| waitSeats: owner stands and walks to the pickup end, no jump | PASS | 2 pickups (Mo, Sunny): Seat1 (5.65, -24.25) to SpotPickup (-5.40, -13.40) in 2.5 s; largest frame step 0.22 studs over 905 log lines | owner-frame-log.txt, owner-pickup-moment.png |
| spaInside: the room places | PASS | Plot1 PrimaryPart is CleanACat_Area_SpaPlotInside | spa-inside-room.png, spa-inside-top.png |
| spaInside: customer walks in through the door | PASS | 8 arrivals, all cross the front wall (z -27) at x -9.91 to -10.00, the door's x is -10 | spa-inside-door.png, owner-frame-log.txt |
| spaInside: drop-off at the counter inside | PASS | counter cats at z -8.9, x -1.6 to 14.4; E at the counter took the cat | spa-inside-room.png |
| spaInside: owner sits on the lobby seats | PASS | with Waiting Chairs built the owner walks to Seat1 inside the room and sits (y 0.50 to 0.12) | owner-frame-log.txt |
| spaInside: a pickup works | PASS | 3 washes, recap shows Happy owner tip, owner leaves 0.6 s after the cat reaches them | recap-spa-supplies.png |
| 1963 rinse reaches 100% | PASS | Special cat Jade turned (washSides) with puffs on the far side: rinse went to the claws step, no stall. 2 more cats the same | foam-special-cat-turned.png, rinse-almost.png, rinse-done-next-step.png |
| 1957 Build row after a timer ends | PASS | after the 45 s timer the row and pill read Tap to finish; a tap finished it, coins stayed 49,800 | build-tap-to-finish.png, build-finished.png |
| 1964 Put back hidden at the tub | PASS | at the tub only "E Put in tub"; at the counter "Q Put back" is back | tub-put-in-only.png, counter-put-back-and-jar.png |
| hotelBig: four stays in two rows | PASS | 10 min, 30 min, 1 hour, 8 hours, two per row; the second row needs a scroll at this window size | hotel-card-row1.png, hotel-card-row2.png |
| hotelBig: chance lists show | PASS | every stay lists its chances, they add to 100% | hotel-card-row1.png, hotel-card-row2.png |
| hotelBig: checkout pays what the room showed | PASS | room showed Ready +225 and Collect all 225 coins; coins 50,273 to 50,498 (+225), "nothing extra" rolled | hotel-booked.png, hotel-ready-collect.png, hotel-checked-out.png |
| Finish now "Tap again to use it" readable | PASS | two clear lines "Tap again / to use it" for about 4 s (timer 38 s to 34 s), then back to "Finish now / Use saved"; credit not spent | finish-pill-use-saved.png, finish-pill-tap-again.png, finish-pill-tap-again-frames.png |
| supplyStack (1884) | PASS | 3 supplies Ready at once, Supplies button shows 3 badges, Use shows on every row; after one wash each went 3 to 2 and stayed Ready; recap line "Spa supplies +18" | supplies-three-ready.png, supplies-badges.png, supplies-after-wash.png, recap-spa-supplies.png |
| rarity ring (1923) | PASS | counter tags show the cat face in a coloured ring, no gem | rarity-rings-counter.png |
| jar on the pickup side (1867, 1870) | FAIL | jar drawn at (15.9, -10.6), the drop-off end, beside cat 6 (14.4) | counter-put-back-and-jar.png, rarity-rings-counter.png |

## The jar (FAIL)

The inside room's own SpotTipJar is at (-3.5, 3.3, -9), next to the pickup cat (-5.4, -8.9), so it is already on the pickup side.
With waitLeft on and SpaLayout.big() true, SpaLayout (about line 571) still adds WaitAreaRules.JAR_SHIFT (19.4, 0, -1.6) through WaitAreaRules.jarShift (line 105).
That shift was made for the big spa's layout. On the inside room it moves the jar from the pickup end to the drop-off end.
Likely fix: skip jarShift when SpaLayout.inside() is true.

## Also seen

- Hotel footer reads "Every guest leaves a thank-you gift." With hotelBig 80% of 10 minute stays roll "Just the coins", and the checkout said "nothing extra". The words may need a change.
- Owner wait: an owner who waits more than 300 s (OwnerPickup.WAIT_SECONDS) walks off before the wash ends. Seen once when I spent long on the build checks; expected.
- Console: only Studio-only DataStore and MemoryStore notices and one asset type warning (rbxassetid 203785492). No script errors.

Studio closed 13:12Z.
