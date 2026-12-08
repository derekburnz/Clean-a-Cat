# Studio report: leftovers on main c4a3ffda (2026-11-29)

**Setup:** the same unsaved local place as the 1167 and 1170 runs, with loafCarry, heldDirt and catIdles on. Seeds: Jo, Sam and Lou. Frame: iphone_13.

## (a) Level 1 player carry: FAIL
- I took Smudge at place 1 with a real RequestTakeCat. The server set CarryDirt = 1 on the character, and heldDirt was on.
- The held copy CleanACat_CarriedCat still showed 58 of 58 mud and tangle pieces 2 s later. That is the full coat, not paws plus the brow smudge.
- Helper fetch copies do trim, so only the player's carry is affected.
- Guess: CarryController reads CarryDirt while it builds the model, before the attribute arrives.
- Picture: Clean-a-Cat-captures\2026-11-29\leftovers\r15-held-smudge-carrydirt1-full-coat.jpg

## (b) Idle poses
- **Hotel:** not tested. The save had no Cat Hotel.
- **Lick paw:** not tested. There was no reference on the library's main branch.
- **Pick-up mid-pose: PASS.** It gives the normal held loaf.
- **Reduce Motion: FAIL, as far as tested.** I turned on Settings > Less screen shake by tap; Comfort counts this as reduced motion. I then sampled 15 cats for 74 s.
  - One counter cat changed pose twice (55.5 s and then 9.7 s apart, 94 degree turns).
  - A second counter cat changed 3 times in 7 s. That may be step-up re-seating.
  - Carrier and stand cats did not change.
  - Roblox's own ReducedMotionEnabled could not be toggled from a script.
- **Console:** no new errors.
