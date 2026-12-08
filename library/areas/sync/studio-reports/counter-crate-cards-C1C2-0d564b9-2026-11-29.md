# Studio report: C1 counter crate step-up and C2 counter cards (main 0d564b99, 2026-11-29)

Setup: unsaved local place CleanACat_q0d564b9.rbxl from rojo build. Every OFF_BY_DEFAULT switch on except toolCursor, streetLoadTest, exampleFeature, openingReplay, benchGrow and cameraClear. Seeds: playSeconds 700, coins 30000, stars 200, helpers Jo, Sam and Lou at level 1. Tester name "Tester Mia". Frames iphone_13 (749x388 view) and ipad_10th_generation (1179x819). Moved only with qaWalkNamed. PRs 785, 774, 1149, 1162, 1151 and 1160 are all on main.

Copy job: the PC folder store-page-uploads existed, and GATE-STATUS.txt there is replaced with the ALL PASS copy.

## C1 counter crate after a step-up: PASS
- Step-up between arrival and set: Bea was heading to place 3. The place 1 cat was taken and she stepped up to place 2 before setting down. At set+0.55 s her crate was on mat 2's spot (1.60, 3.30, -26.62) and her cat sat on cat spot 2 (1.60, 3.38, -24.90). Theo set on mat 3 at the same time. Two crates, two mats.
- Full line with no step-up: 9 newcomers, all set on mat 3 with the cat on cat spot 3.
- Short line straight to place 1: PASS for the join fill only. The server keeps the line full, so it could not be emptied mid-play.
- No mat held two crates in 6 minutes.
- Side notes: a newcomer (Theo) once vanished 3 s after appearing, before setting the crate; a helper took the cat while the customer was still walking. Cat y sometimes reads 3.15 instead of 3.38, probably the catIdles pose.
- Log on the PC: Clean-a-Cat-captures\2026-11-28\C1-counter-crate\README.txt

## C2 counter cards (counterCards): PASS except one FAIL
- Every newcomer's cat got a card: 15 of 15, each within 0.25 s.
- Rows alternate: place 2 is lifted (StudsOffset 4.2), places 1 and 3 sit at 2.3. On the phone: p1 x 475-559 y 156-182, p2 579-663 y 111-137, p3 686-770 y 170-196. No overlap.
- Size 84x26 px on iphone_13 and iPad, which is the target (read with counterSlim off; counterSlim gives a slim bar of 56 to 140 x 13 to 28 px).
- Readable on the phone.
- FAIL: the Starter Pack side ad still covers the counter's right end. Phone: the ad at GUI 583-733 x 81-226 covers place 3's card and cat. iPad: the ad at x 1049-1159 covers place 2's card. The ad hides only while Suds's bubble is up.
- screen_capture does not draw BillboardGuis, so the card pictures use a ScreenGui copy drawn at each card's projected spot.
- Pictures on the PC in Clean-a-Cat-captures\2026-11-28\C2-counter-cards\: iphone13-counter-suds-bubble-up-ad-hidden.jpg, iphone13-counter-starter-ad-covers-right-end.jpg, iphone13-cards-mirrored-place3-under-starter-ad.jpg, ipad10-cards-mirrored-place2-under-starter-ad.jpg

## Console
No new game errors. Local-place only: no DataStore and no MemoryStore (NotifyService line 58). "rbxassetid://203785492 failed: Asset type does not match requested type" appeared 3 times. Helper brush sounds and checkIn_1 played with IsLoaded false, which may be the local place.
