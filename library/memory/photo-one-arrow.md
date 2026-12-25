---
name: photo-one-arrow
description: Two arrows on the photo camera step, now one (issue 4129, photoOneArrow, PR 4150)
---
- Derek 2026-12-23 5:47 PM ET, with a picture: "no need 2 arrows for the camera tutorial step".
- Cause: the arrow above (pointing down) is Spa/PhotoTap's TapArrow (photoTap, tapArrow). The one below (pointing up) is the show-how finger of UI/HUD/ShowHow: it draws the same Pointer picture turned up, and everyTip let it show on the photo while photoTap waits.
- Fix (switch photoOneArrow, off, client only): while PhotoTap.showing() the finger stays off stage "styled" (EveryTipRules.photoOne). Our pick, not Derek's word: keep the arrow over the camera, drop the finger.
- Gate scene PhotoOneArrow; it fails with the ShowHow change taken out. prepush --screens took about 25 minutes in the cloud this time, not 8.
- Trap: `script.Parent.Parent.Parent:WaitForChild` inside a function fails the type check (Instance?); cast to Instance.
- Not yet seen in Studio or on dev when written.
