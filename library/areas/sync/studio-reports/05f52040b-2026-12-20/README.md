# Studio check of the spa shell (PR 3616) (2026-12-20)

## Setup
- Place: a local Rojo build of main at 05f52040b, never saved or published. Studio closed after the run.
- Switches and seeds as in `../5e0db1ca9-2026-12-20/README.md`. Desktop, play area 1502x812.
- Outside views use a scripted camera with the HUD hidden and the owner head sign hidden (it shows the account name).

## Results
| Item | Result | Numbers | Picture |
|---|---|---|---|
| Spa ceiling | Pass | Ceiling board bottom at 16.40 studs (walls 16, was 12). SpotChandelier at height 16.47. Zoomed all the way out on the wash floor, the pendant lamps and beams stay over the camera; nothing blocks the view of the tub. | spa-ceiling-zoomed-out |
| Outer walls and hotel annex | Pass | Seen from behind, the hotel wing reads as a lower annex behind the taller spa; walls and the pink band reach the ground, no cream parapet. | outside-back-no-hedge |
| Back hedge | Pass | No long hedge behind the plot; only trees, with a green lawn edge along the slab. | outside-back-no-hedge |
| Front platform | Pass | The forecourt is promenade sand, only as wide as the plot; the cream walk runs to the spa's apron; green lawn banks on the sides. Spa sign shows the test name. | outside-front-platform |

## Note for the store page takes
The owner head sign over the spa (BillboardGui `OwnerHead`) shows the player's avatar picture and account name. In an outside shot of a dev or live session it shows Derek's real account name, so keep it out of frame or take the outside part from a test account.
