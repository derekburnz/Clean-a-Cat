---
name: hotel-life
description: Hotel guests walk and do varied things (issue 3688, hotelLife, PR 3693): causes, design, traps
---
- Derek 2026-12-20 (store video feedback): hotel cats teleport and bounce in place; wants several cats doing different things at once (tunnel, cat tree, food bowl "sort of vibe").
- Causes found from code (no Studio): HotelStroll falls back to the plain slide (sitting model, hop in the middle) when hotelStroll is off (Studio reads its own switch store), past 8 moves or 90 studs; idle poses lift the still sitting guest; any hotel redraw makes new guest models on their spots (pop mid walk); 8 of 25 spots are trees so most guests sat on trees.
- Built (switch hotelLife, needs hotelPlay): shared/HotelLifeRules (activity per kind: tree/shelf/perch/condo perch, bed doze, bowl eat, tunnel run, toy play; varied claim; longer dwell; tunnel run along spot facing; poses; blend). HotelStroll keeps the copy on the spot doing the activity, takes moves with hotelStroll off, up to 16; redrawn guest walks over from where it was last seen. HotelStrollRules.plan gained optional rises/settles.
- Thread's picks, not Derek's: bed is a deep sit with head down (no lying pose, poses not seen in Studio yet); tunnel spot facing points into the tunnel (LookVector -X in the room), entrance spot found as another tunnel spot within 6 studs ahead.
- Trap: a spec key like "9" can clash with the loop's guest keys; HotelLifeRules.claim lets a guest stay in its own activity when every other one is busy.
- Not checked in Studio: needs Derek or Sync to watch 3+ guests on dev with hotelLife on.
