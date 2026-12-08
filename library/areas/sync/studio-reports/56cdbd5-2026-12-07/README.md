# 56cdbd5 (PR 1974) Studio check, 2026-12-07

Sync-Agent Studio check of main 56cdbd5 (includes this PR and Model PR 1969). Local Rojo build, not the dev or live place; nothing saved or published, no Robux. All switches on as in dev (counterSteps, hotelRooms, hotelBig, spaInside, waitSeats, bowClear confirmed on). Test save seeded in Studio only (50,000 coins, SecondTub and CatHotel built).

| # | Check | Result | Numbers |
|---|---|---|---|
| 1 | Tip jar in the walk-in room at the pickup end (1867, 1870) | PASS | jar at (-3.5, 3.3, -9.0) on server and client, the room's SpotTipJar, next to the pickup mat (SpotPickup x -5.4); no shift |
| 2 | Counter places 3, then 4 after Counter1 | PASS | no Counter step: BenchSize 3, 3 cats on the counter; Wood Counter row reads "4 cats can wait · +10% tips"; after Tap to finish: BenchSize 4, 4 cats on the wood counter |
| 3 | Hotel window with hotelBig | PASS | desk row: guest face and 10m 150, 30m 400, 1h 750, 8h 4000 each with a reward picture and percent; cards seen asleep (face, 9m, bar), ready (+800, green Claim), free (+, the guest's room tinted), locked (lock, 8000); round odds button swaps in all four lists, each adds to 100%, crates are Bubble only; Claim on one card +800 (50,000 to 50,800); with two ready "Claim all · 950 coins" paid 950 (50,000 to 50,950) |
| 4 | Bigger hotel model stands | PASS | Stations.Hotel is CleanACat_Area_HotelBig (Big true, Rooms 4, 18.7 x 18.4 x 19.4); rooms 5 and 6 lock decor in place |
| 5 | bowClear (1958): step list clear of the bow on an Epic cat | PASS | Lilac Cloud (Epic) in the tub: at the bow step the card is gone, the pips sit under "Step 3 of 5", the ghost bow by the ear is fully visible; at the brush step the card is still shown |

Notes
- Booking a stay closes the window; tapping the desk again shows the new asleep card. Looks intended.
- Console: only Studio-only notices (DataStore, MemoryStore in NotifyService) and the known asset type warning (rbxassetid 203785492). No script errors.
- A stay seeded with `endsAt = now - 30` in the save template vanished at join: the template's `now` is 0 in Studio, so endsAt was negative and cleanStays dropped it. Test setup only; with os.time() both ready stays showed and paid.

## Captures

- 1-jar-pickup-end-3-waiting.jpg
- 2-build-row-4-cats-can-wait.jpg
- 2-counter-4-after-wood-counter.jpg
- 2-wood-counter-tap-to-finish.jpg
- 3-hotel-after-claim-all-950.jpg
- 3-hotel-claim-one-800.jpg
- 3-hotel-desk-ready-free-locked.jpg
- 3-hotel-four-card-states.jpg
- 3-hotel-odds-lists.jpg
- 3-hotel-two-ready-claim-all.jpg
- 4-hotel-big-inside.jpg
- 4-hotel-big-outside.jpg
- 5-bowClear-epic-bow-step.jpg
- 5-epic-brush-step-list-shown.jpg

Studio closed 14:23Z.
