---
name: slots-fill
description: Pets slot list one row tall on a phone, helpers hidden (issue 3880, slotsFill, PR 3991)
---
- Bug run 2026-12-22, finding 4, 705 x 338 phone: "Only You is seen, and the helpers need a scroll nobody would guess". Not a call from Derek himself; the issue quotes his bug run ask.
- Cause: both Pets lists got one height, so the slot list also gave up the crates row and Fuse all heading, which stand only in the left column. And Window's placement changes ONE list (the tallest when it trims, the one with most rows hidden when it grows), never the slot list.
- Fix (switch slotsFill, off by default): slot list height = what stands over the pets list + pets list - what stands over the slots, clamped to one row and its own rows. It follows the pets list's Size signal; Window skips a list marked FollowsList (Window.FOLLOWS_ATTR) in windowRoom, windowBig, windowSteady. Trap line in library/areas/ui/CONTEXT.md.
- Proof: with the switch off the scenes give 8 findings at phone and smallphone (list 60 px, blank band 135 px). Five scenes in uigate-scenes/PetsSlotsFill.luau pass at all 18 sizes.
- Not checked in Studio. Left open: on phones with crates row and Fuse all showing, the pets list itself is short and a tile's Fuse pill needs a scroll.
- Method: a wide change (Window.luau) picks about 149 scenes; all at 18 sizes is hours in a cloud thread. The gate runs dev sizes first (notchdev, fire7dev, ipadminidev, a06dev: about 55 min for 141 scenes). Each child writes /tmp/game-uigate-<parent pid>-<size>.json at its end and the parent deletes it: hard link them to keep, then check with `uigate.mjs --merge <dir> --sizes ...` (files named <size>-1-of-1.json).
- Pictures: shared folder work/3880-slots-fill/.
