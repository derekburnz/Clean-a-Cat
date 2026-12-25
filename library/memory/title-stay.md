---
name: title-stay
description: Town stand names vanishing behind the HUD (issue 4171, titleStay, PR 4189): Derek's call, cause
---
- Derek 2026-12-23 8:48 and 8:54 PM ET: "titles from middle stations disappearing sometimes", "whenevr ui goes infront of the station titles they disappear". His call: a stand's name must not vanish because a HUD piece is in front of it.
- Which labels: the floating names over the town stands (UI/StationTitle), not spa stations.
- Cause: signClear (issue 3894, from a bug run finding, not Derek's words) hid a whole name whenever its box touched a HUD piece or the top of the screen. The names are world BillboardGuis, which Roblox draws under the HUD anyway.
- Fix: switch titleStay (client only). StationTitleViewRules.stepsAway(clear, stay); with it on the HUD check does not run. Kept: window names from signClear, and names stepping away while a menu is open (teleportSpa, issue 4005; that part was also not Derek's own ask, so drop it too if he reports names gone with a menu open).
- Do not bring back hiding or fading names for HUD overlap. If names behind the HUD look cluttered again (bug run finding 26), move or shrink the name, never hide it.
- Not tested with real camera movement in the cloud; only seen on dev.
