# Hotel guests walk and play (issue 3688, switch hotelLife)

Derek, 2026-12-20, on the store video: "the cat hotel part is buggy the cat looks like the cat just teleports instead of walking/proper animation and just bounces up and down on spot, also its supposed to show multiple cats like one going through tunnel one sitting on cat tree one eating from food bowl smth like not exactly like that but that sort of vibe".

## Why it looked wrong (read from the code)
- The walk on legs (Effects/HotelStroll, switch hotelStroll) gave way to HotelController's plain walk when its switch was off (a Studio or fresh place reads its own switch store), past 8 moves at once or past 90 studs: the sitting model slid over in about a second with a hop in the middle. That reads as a teleport and a bounce.
- Between moves the guest was the still sitting model, which the idle poses (catIdles) lift and drop on its spot.
- Any redraw of the hotel (a pet got or fused, a stay over, the plot drawn again) made the guest models again on their spots at once: a guest mid walk popped to its end.
- 8 of the playroom's 25 spots are cat trees and the pick was random, so most guests sat on trees.

## With the switch on
- **Varied spots (server).** HotelService picks a guest's next spot with `HotelLifeRules.claim`: a free spot whose activity no other guest is doing and not the one it does now; failing that one no other guest is doing; failing that any free spot, but never the tunnel while someone runs it. Activities: tree, shelf, perch and condo are *perch*; bed is *doze*; bowl is *eat*; tunnel is *tunnel*; toy is *play*. Three guests are on three different things. Dwell times are longer (`HotelLifeRules.DWELL`, 9 to 26 s) so each activity is seen.
- **Always walking (client).** Every guest is HotelStroll's standing copy. It walks between spots on its legs, gets up only from a sitting activity and sits down only for one, and eases out of the pose it was in over 0.45 s. It takes the move with hotelStroll off too, up to 16 guests.
- **Activities (client).** On its spot the copy loops `HotelLifeRules.pose`: perch sits up, looks round, swishes its tail, licks a paw now and then; doze sits deep with its head down and breathes; eat stands head down chewing and looks up now and then; play crouches, wiggles its rear, pounces and bats a paw; tunnel walks through the tunnel along the spot's facing and back (from the inside spot to the far end, back out the near end and home; from the entrance spot right through and back).
- **Redraws.** A guest drawn again elsewhere within 1.5 s of its old model going walks over from where it was last shown.
- Reduced Motion keeps the plain walk, now on the floor with no hop unless it climbs.

## Not changed
Stays, pay, rewards, saves, the remotes and the room model. No new model or upload. Switch off: exactly as before.
