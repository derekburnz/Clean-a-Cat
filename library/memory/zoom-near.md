---
name: zoom-near
description: Camera zoom out cap pulled in from 40 to 32 studs (issue 4164, zoomNear, PR 4174)
---
- Derek, bug run 2026-12-23 8:43 PM ET: "the zoom out distance should capped out a little bit further in". No number given; we picked 32 studs (was 40, switch zoomCap, issue 895).
- Switch zoomNear (needs zoomCap on): cap is CameraZoomController.MAX_ZOOM_NEAR = 32. Off: 40 again. One number to tune if he wants closer or further; the spec asks for 30 or more.
- Fit worked out from numbers only (FOV 70): at 32 the view at the character is about 45 studs tall, 80 wide on 16:9 PC, 97 wide on a phone; small spa 44 and big spa 56 fit across, the wide plot (84) does not quite on PC. Not seen in Studio.
- If he says still too far: try 28 behind the same switch (lower the spec's 30 floor with it).
