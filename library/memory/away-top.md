---
name: away-top
description: "+N while away" pill at the top middle on rejoin (issue 3490, awayTop, PR 3521)
---
- Derek 2026-12-17 6:37 PM ET: "the "helpers earned #$ when away" don't put it on top of the money just put it top middle of screen when rejoining". Issue 3490, switch awayTop (off by default, on in dev with the publish), PR 3521.
- Design: HUD/AwayTop pill (helpers picture, coin, green words) in Roblox's top bar row, centred between Roblox's buttons and our round icons (same room PhoneSteps leaves the step line). Fallback under the step line or tutorial tip. Hidden in the wash screen and with a window open, like the coin pill. HudController timing unchanged.
- Trap: the first try at y 8 under the bar passed the UI gate but sat on the phone quick menu's buttons (Helpers, Pets, Starter run across the top on a phone); the gate does not flag a non-button over buttons. Look at the a06dev picture.
- Gate: ran the 4 away scenes at all 18 gated sizes (about 3 min) instead of the full --full run.
