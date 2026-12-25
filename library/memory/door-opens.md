---
name: door-opens
description: Cat Hotel finish takes the wall down and opens the door (issue 4299, doorOpens)
---
Derek 2026-12-24 9:58 AM ET: "the building animation for cat hotel shows the construction wall being put up for this case it should be taken down and open up door".

- Cause: finishEvery drops in a copy of whatever stands at the build's place at the tap. At the back door that is the building site (CleanACat_Area_BackDoorBuilding), so the closed door and tape went up.
- Fix: switch doorOpens (needs buildScene, sceneSure, sceneEach), Effects/BuildOpen.luau used by BuildScene. Site pieces come off top first, fall into the room and fade; the bare door swings 90 degrees to the hotel's side and fades. The server's open doorway is never hidden, so a skip, respawn or rejoin ends open.
- Thread's picks, not Derek's: falling pieces, swing towards the hotel, the leaf fades at the end (the open doorway has had no leaf since issue 3574).
- Other builds: finish check played all of them, none has the fault. Hotel rooms 3 and 4 have no model at their place, nothing goes up.
- Finish check: opensDoor in finishcheck.luau (whole, late, early, cut short twice, rejoin). A new build that opens a closed spot sets `opens` on its Subject and needs its own site and open models (openingFor reads the hotel's).
- Trap: running stylua by hand over tests/ reformats other specs that main keeps as they are; run it on your own files only.
- Not seen on dev when written.
