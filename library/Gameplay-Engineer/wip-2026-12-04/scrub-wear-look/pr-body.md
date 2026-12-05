
Follow-up to #1691 (Sync-Agent's check of PR 1696 on dev `448b0bc`).

## Why

`scrubWear` works but is too faint. After one short slide (0.6 studs of the 2 a patch needs) the patch stood at 0.18 see-through. Sync: "On dark fur the patch is only a little lighter, so a player may not notice it."

## What

Under the same switch `scrubWear` (on in dev, off on live). Client only, no remote or save change, no new switch.

- **Stronger fade.** The first touch of the sponge takes a patch to 0.3 see-through at once, and it fades on to 0.8 just before it clears (it was 0 to 0.6). The same slide now reads 0.45.
- **It shrinks too.** A rubbed patch goes down to 0.7 of its size on the way (`ScrubRules.wearSize`), which shows on any fur colour. Each mud part keeps its full size in the attribute `ScrubWearSize`, so every pass shrinks from the full size.

`ScrubController` gets no new top-level locals. `ScrubRules` tests: 31 pass (3 new).

Not changed, and why:

- **A patch takes about 2 studs of sponge** (`washPace`, issue 865), so a 0.6 stud slide is not meant to clear one in two goes. A rub back and forth over it does.
- **The cat turning during a held press** is `mudTurnNow` (issue 1265, Derek: "it shouldn't wait for you to let go of mouse it should just do it when that side is fully clean"). `turnWait` only stops the turn on a lift.

## Test plan

- [x] `ScrubRules` tests, strict types, `prepush.sh`
- [ ] On dev, one short slide over a face patch: the patch is clearly lighter and a little smaller, on a dark cat too. More rubbing fades and shrinks it further, then it pops as before.
- [ ] A patch that pops, and the patches the shake clears, fade out as before with nothing left behind.

## Rollback

Turn `scrubWear` off on dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

