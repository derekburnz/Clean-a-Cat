---
name: soft-marks
description: World "!" over town gifts and stands (issue 3301, switch softMarks, PR 3444): rule, sizes, traps
---

- Derek 2026-12-16 9:04 AM ET: world red "!" on gifts around the map only while the player is outside their spa, less big and aggressive, "a nice bonus not something needed to go to".
- There are only two world "!" marks: town gifts (Effects/TownGiftFx, TownGiftRules.markerShown, TownGiftController) and town stands with a reward waiting (UI/ReadyBang, ReadyBangViewRules, WalkUpController survey: advent board, Event Booth, free cat stand). Every other "!" is on a HUD button or tab.
- softMarks on: hidden inside the own spa (48 studs from the plot pivot); gift mark 3 to 1.5 studs, stand mark 3 to 1.6, rose red F27D86, slow sway, no bounce or pulse, seen from 150 and 110 studs. Sizes are a first guess: Derek has not seen them in game yet. If still too loud, lower SOFT_STUDS and markLook(true).
- Derek 2026-12-17 6:53 PM ET: "!" should show right after going out the spa doors, not after leaving the whole property. Switch doorMarks (issue 3518, PR 3523): with softMarks, inside = own spa roof over the head (client/Spa/OwnRoof raycast), not the 48 stud radius. Needs softMarks on.
- giftNoWait (PR 3396) hides a gift's "!" at the day's limit; it is and-ed with markerShown in TownGiftController. Keep both.
- Trap: `prepush.sh --full` cannot finish in a cloud thread now. The UI gate ran over 77 minutes on the first 4 of 12 sizes and a background run is cut at 30 minutes by default (2 hours at most). Run the quick set and say so on the PR, or run named sizes with `node uigate.mjs --sizes`.
- Trap: table.freeze on a table typed as a record fails the strict type check (read-only fields).
- No game capture exists: world BillboardGuis do not show in the cloud gate and Studio is on hold. Picture is a to-scale drawing in the shared folder work/3301-soft-marks/.
