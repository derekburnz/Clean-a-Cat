# Look check for issue 2459, part 2: leftovers (2026-12-09)

The four items not tested in [part 1](../2459-2026-12-09/README.md), because they needed a fresh save.

## Setup
- Place: local Rojo build of main at 71ddc1e1, not the dev place. Derek's save was not touched.
- Switches: dev's switch set (570 keys) was copied in by a local plugin, which was deleted after the run. trailLine, helperLooks, buildMoment, buildShow, buildDrop, builderRounds and cheerFx were all on.
- Saves:
  - Run 1 (2326): a fresh save, which starts the opening.
  - Run 2 (the other items): a seeded test save with 60000 coins, 700 s played and the opening done. The spa sign shows "Tester Mia".
- In the run 1 pictures, the spa name signs are covered with grey boxes, because they showed the account's name.
- Size: desktop 1486x745. Mouse clicks and keys only.
- Nothing was saved or published. Studio was closed after the run.

## Results
| Item | Result | Notes | Picture |
|---|---|---|---|
| Tutorial arrow 2326 | Fail | Run 1, step "Wash him". The line goes straight from the player to the tub. It passes through the spa's front wall left of the door, then through the counter. It does not go round through the door, so there is no corner to round. 7 of 42 line parts sit under the surface below them: the wall, the counter, the tub rim. The rest sit 0.1 to 1.5 studs above the floor. I could not stage a lower start: the path was flat. | 2326-line-starts, 2326-line-through-wall, 2326-line-through-wall-top |
| Helper pictures 2329 | Pass with a look note | Hired Jo, changed the apron to blue, then the look. The look card pictures, the Helpers row picture and Jo in the spa all followed at once. Look note: after a change, the row and card pictures switch from the drawn portraits to small full-body model shots. These are smaller, show tiny faces and no longer match the drawn style of the other rows. The card header shows a brush, not the helper. | 2329-1 to 2329-4 |
| Build finish drop 2277 | Fail | Built Waiting Chairs, then Wood Counter, and tapped "Tap to finish" in the Build window each time. No scene played: the window stayed open and the camera did not move in 12 s of logging. No blue outline, no dropping pieces, no builder. No console error. The build itself finished (the next upgrade unlocked). All four build switches were on. Note: the chairs stand outside the spa next to the sign. | 2277-1-tap-to-finish, 2277-2-after-tap-no-scene |
| Spa interior 2325 | Fail (look) | Starting spa (one tub). Big empty checker floor, bare walls with one paw picture, a flat ceiling with three lamps, and the locked back door taped over. From outside: a plain pink box with flat window bands. It does not reach the Cat Cafe bar the issue asks for. | 2325-1 to 2325-3 |

## Also seen
- During the rinse step, cats turn darker than their card. Button shows near-black; Biscuit shows tan. After the brush step they look right again. This is the same problem as issue 2489.
- The recap card's cat picture was blank in one still, taken about 3 s after the photo. In the second wash it loaded. That looks like timing, not a bug.

## Console
No errors from game code. Only the usual local-place lines: no DataStore, no MemoryStore, and one asset type mismatch.
