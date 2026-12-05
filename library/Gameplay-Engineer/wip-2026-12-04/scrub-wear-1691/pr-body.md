Closes #1691

## Why

Sync-Agent's scrub check on dev `577d805b` (three 5-step slides from beside the cat over a face patch):

| Slide | What the player saw | Readout |
|---|---|---|
| 1 | nothing, then the cat turned his back | `rub 79 studs 0.6` |
| 2 | nothing, then the cat turned back | `rub 311 studs 2.4` |
| 3 | three patches cleared at once, bar 0 to 17% | `rub 364 studs 4.3` |

The press is taken and it rubs (PR 1686), but the first two slides read as failures.

## What I found

- **A patch shows nothing until it pops.** With `scrubFeel` a patch takes about two passes of the sponge. Nothing on the cat changes during the first.
- **The cat turns away from mud being rubbed.** The turn on release (`scrubTurn`) fires whenever less mud faces the camera than the bar still needs. With three patches in view and more needed, every lift of the finger swung the part-rubbed patches round the back.

## What

Two switches, both off by default (they go on in dev by themselves). Client only, no remote or save change.

- **`scrubWear`**: a part-rubbed patch fades by its share of the rubbing it needs, up to 0.6 see-through just before it clears (`ScrubRules.wear`). Cleared, it fades out fully as before.
- **`turnWait`**: on release the cat stays while a patch that faces the camera has been rubbed and is not clear (`ScrubRules.workingOn`, the same facing test as the turn itself). He still turns the moment that side is clean (`mudTurnNow`), and still turns on release when nothing in view has been started, so mud that cannot be reached from here never holds him.

`ScrubController` gets no new top-level locals (it is near Luau's 200). 6 new `ScrubRules` tests.

## Test plan

- [x] 28 `ScrubRules` tests, strict types, `prepush.sh`
- [ ] On dev, wash a dirty cat. One slide over a face patch: the patch is visibly lighter. Lift the finger: the cat stays. A second slide clears it.
- [ ] Clear every patch in view: the cat turns at once to show the rest, as before.
- [ ] Lift the finger without having rubbed anything in view while most mud is round the back: the cat turns, as before.

## Rollback

Turn `scrubWear` or `turnWait` off on dev. Each stands alone.
