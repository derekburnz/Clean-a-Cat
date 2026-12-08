# Studio report: PR 1189 firstPreload recheck and the welcome stray, main 89c0497e (2026-11-29)

Setup: a fresh unsaved place with every OFF_BY_DEFAULT switch on except the six excluded, firstPreload included. I ran two real first sessions, one on iphone_7 and one on desktop, with the per-frame IsLoaded logger.

## PR 1189: PASS
1. No blank first frames. "Meet Suds!" was blank for 1 frame (0.004 to 0.005 s), down from 0.27 s and 0.22 s on 1184. The Starter pack picture was blank for 1 frame, down from 0.32 s and 0.22 s. That one frame is the logger reading on the frame the card turns visible.
2. Cat 2's recap was blank for 1 frame (0.006 s), down from 0.21 s on 1184.
3. No 1 px dot showed in zoomed top-left captures. PreloadWarm is a 1x1 ImageLabel at (0, -58) with ImageTransparency 0.99, and it was gone at 300.12 s.
4. No new console errors. The join timing was the same as before (truck at 0.37 to 0.39 s, first frame at about 1.6 s).

Pictures on the PC: Clean-a-Cat-captures\2026-11-29\pr1189-preload\

## Welcome stray (issue 1185, by design)
- The first cat after Suds goes to the display window. Cotton on iphone_7 and Muffin on desktop sat on the window cushion with their bows on the same frame as the payout.
- The cat pops in. There is no walk-out copy, hop or walk from the tub.
- The toast "<name> moved into your window" shows (295x40, opaque). On desktop it was visible from about 1.5 s after the photo and hid 2.96 s later. At the same time the Cat Index card shows "New in the Cat Index".
- The next customer is requested about 3 s later. No cat is lost.

Pictures on the PC: Clean-a-Cat-captures\2026-11-29\welcome-stray-window\
