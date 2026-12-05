Part of #1606

## Why

Sync-Agent's Studio run on dev `3bdf1688`: with `scrubReach` on, a press about 104 px beside the cat that slid through the face patch did not clear it, twice, while a press right on it did.

## What I found

Sync-Agent's answers: the slide was a desktop mouse sent as a press, **four moves about 40 px apart**, and the release. In try 1 the cat was turning (the sponge waits while he turns, as built). In try 2 the patch had moved and the slide may only have reached its edge.

A slide's first sample on the cat only started the stroke: it rubbed nothing. With dozens of samples from a finger that is one lost sample. With four it is a third of the slide, and it is the one nearest the cat's edge, where a patch on the side of his face sits. A fast swipe on a slow phone sends few samples too (30 frames a second at swipe speed is about 50 px a sample), so this is not only the test.

Nothing told a press the UI took from a stroke that rubbed too little, so finding this took a question and an answer across two threads.

## What

1. **The step that slides the sponge onto the cat counts** (existing switch `scrubReach`, on in dev, off live). It rubs as far as the pointer came across the screen at his depth since its last sample off him, capped at `ScrubRules.ENTRY_RUB` (0.9 studs, the sponge's plain reach, less than a patch needs), so a pointer that jumps onto him from far away is no free clear. A press that starts on the cat is as before.
2. **A Studio-only readout**, no change to play: `ScrubController.note` keeps counts as the Workspace attribute `CleanACat_ScrubTrace`, for example `ui 1 button 0 off 0 beside 1 on 2 stroke 3 rub 14 studs 3.2 miss 5 turning 0`.

| Count | Meaning |
|---|---|
| `ui` | presses Roblox marked as taken by a button, the thumbstick or the jump button |
| `button` | presses that landed on a bow or the photo camera |
| `off` | presses beside the cat that were left alone |
| `beside` | presses taken beside the cat (`scrubReach`) |
| `on` | presses taken on the cat |
| `stroke` | strokes started |
| `rub`, `studs` | pointer steps that rubbed a mud patch, and the travel they counted |
| `miss` | pointer steps on the cat with no patch in the sponge's reach |
| `turning` | pointer steps skipped because the cat was turning |

`RunService:IsStudio()` gates it, as it does `CleanACat_TestStep`, so a published game never writes it. The counts are fields of the module, not locals, because the file is near Luau's limit of locals.

## Test plan

- [x] `tests/specs/ScrubRules.spec.luau` (2 new: the entry rub and its cap; never a clear by the entry step alone)
- [x] strict types, `prepush.sh`
- [ ] In Studio Play, the cat still (not turning): the same four-sample slide from beside the cat over the face patch, twice, clears it; `workspace:GetAttribute("CleanACat_ScrubTrace")` shows `beside` and `rub` going up. If it does not clear, the readout says why (`miss` up: out of reach; `turning` up: he was turning; `ui` up: the UI took the press).

## Rollback

Turn `scrubReach` off on dev (it also turns off the paw reach and the see-through water), or revert.


