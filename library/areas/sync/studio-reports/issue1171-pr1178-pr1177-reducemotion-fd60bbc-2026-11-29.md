# Studio report on main fd60bbc8 (2026-11-29): issue 1171, PR 1178, PR 1177 and the Reduce Motion rerun

**Setup:** unsaved local place CleanACat_qfd60bbc.rbxl. Every OFF_BY_DEFAULT switch is on except the six excluded, so counterDirt, dirtLevels, counterLine, loafCarry, heldDirt, recapAfterWalk and catIdles are all on. Seeds: Jo, Sam and Lou. Frame: iphone_13. Movement: qaWalk only.

**Console:** no new errors in any of the four checks.

## Issue 1171 counter dirt (PR 1174): PASS
Counts are unique mud and tangle pieces, sampled every 0.25 s for 4 minutes.

1. **Counter cats show their own level.**
   - Level 1, 2, 3 and 4 show 5, 10, 18 and 26 pieces. These match the model thresholds.
   - Held copies use the loaf model, whose thresholds are 1, 5, 13 and 20.
   - Helper fetch copies match: level 1 gives 1, level 2 gives 5, level 4 gives 20.
   - Player takes: level 4 (26 on the counter) gives 20 held, which is correct. A level 1 take (5 on the counter) showed 20 held for the first 1.5 s. That is issue 1153, which PR 1179 is meant to fix.
2. **The newcomer at the back shows its own level after a helper takes a middle cat.** Mo was level 2 with 10, Juno level 1 with 5, Theo level 3 with 18. Each count was right from the moment its crate was set, and a step-up changed nothing.
3. **Carrier cats show their level:** 5, 10, 18 and 26 for levels 1 to 4.
4. **No new errors.**

## PR 1178 R6 hold: PASS on lines 1 to 3; line 4 not tested
1. **R6 hold with a level 1 Smudge.**
   - The cat's top is at 4.69, below the head centre at 4.99.
   - The cat's centre is 1.34 studs out from the root and 0.32 above it.
   - The cat's bottom is at 2.95, and the hands are at (±0.55, -0.74, -0.87), under the loaf.
   - Nothing floats, and the face is clear.
2. **Walk and drop:** during a 3.6 s walk the cat moves at most 0.21 studs (walk bob), and the tub drop works.
3. **R15 is unchanged:** top 4.94, bottom 3.09, centre 1.30 out.
4. **Second client view:** not tested.

Pictures are on the PC in `Clean-a-Cat-captures\2026-11-29\pr1178-r6-hold\`.

## PR 1177 recap after walk: PASS on lines 1, 2 and 4; line 3 partly tested
1. **Switch on, real hand wash:** the walk-out trots for 3.28 s, and the recap card appears on the frame it ends. The cat stays in view the whole time.
2. **Early taps:** 4 taps on Next cat before the card showed started no new cat.
3. **Cap at about 3 s:** the tub-to-door trot took 3.28 s including the 0.5 s hop. There was no longer path to test.
4. **Switch off:** the card shows 1.81 s after the walk-out starts, about 3 s after the photo as before, and covers the last 1.47 s of the trot.

Picture on the PC: `Clean-a-Cat-captures\2026-11-29\pr1177-recap\recap-card-after-walkout-switch-on.jpg`.

## Reduce Motion rerun (catIdles with Less screen shake on): PASS
- 5 counter cats were watched for 109 s.
- Sunny, Mo and Kit made 0 leg turns.
- Pip made one 93 degree turn 5.6 s after it was marked. That was its first pose, and it then held for 96 s.
- No turns happened while the mark stayed the same after a cat's first pose, and none happened at a step-up.
- The repeat changes seen on c4a3ffda are gone.
