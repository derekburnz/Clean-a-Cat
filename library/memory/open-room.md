---
name: open-room
description: Crate Open button clear of the "%" button (issue 4006, openRoom, PR 4039)
---
- Derek 2026-12-22 5:19 PM ET: "open button colliding with % in crates make it a little smaller" (Crates window card, UI/CrateShelf).
- Cause: Window.button's 4 px outline sits outside its size, so a row gap under 8 px makes two buttons touch. Leave 8 for the lines plus a clear strip.
- Traps: on small dev sizes the window draws under the 0.75 scale, so size gaps for about 0.64. In the UI gate an unknown switch name reads as on: to prove a scene fails with the switch off, replace the isOn call with false.
