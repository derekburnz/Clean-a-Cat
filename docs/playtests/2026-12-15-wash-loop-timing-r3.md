# Wash loop timing round 3 (issue 3161)

Sync-Agent on Derek's PC, 2026-12-15, with his OK for PC and Studio use today. Same method as round 1 ([2026-12-15-wash-loop-timing.md](2026-12-15-wash-loop-timing.md)), now with the round 2 fixes on. Captures stay on the PC under `Downloads\roblox\qa\2026-12-15\wash-timing-r3\` (videos, start times, `shots\` pictures), because PC uploads to the shared folder do not arrive.

## Setup
- Build: main f19c10c, built with Rojo as a local scratch place. Never saved or published; dev and live not touched.
- Switches: dev state (every switch on except `dev-switch-hold.txt`). Confirmed on: washNoWait, nextCatCarry, filthyFilm, takeSteady, holdWhileWashing, scrubFair, shakeQuick, kidWords, washGlide (also washPause, tubBuilds, dirtLevels, washScreen, toolAuto, foamSplit, grimeCoat).
- Save seed (scratch): stars 60, coins 5,000, no opening, Dryer in the save.
- Device: Studio Device Simulator iPhone 14, game view 749x388, mouse arrives as touch. Logger every 0.1 s; ffmpeg gfxcapture 60 fps.
- Input: every scrub, foam and rinse was a real mouse drag. Steady pace about 100 px/s; slow and child pace about 35 px/s, the child run with a 6 px wobble. The test hook was used only where the game blocked a real player: Clip on every clawed cat (claws off screen) and Brush when strokes stopped counting (washes 2 to 5).
- The line did not keep the seed order (cats left and new ones came), so the washes are: 1 Cotton L1, 2 Rosette (special visitor, Epic, perfume), 3 LilacCloud L4 Epic (child scrub), 4 Inky L3 claws, 5 LilacCloud L4 Epic (steady). The Dryer is still hidden in the dev switch state, so no wash has a dry step.

## Per wash: round 1 (before) and this run (after)
Round 1 used the test hook for most hand steps, so "n/a" there means no human time to compare.

### Wash 1: Cotton L1 (slow scrub)
| Segment | Before s | After s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Take (E) to cat in arms | 0.1 | 0.06 | 1 | no |
| Carry to tub to wash view | 2.4 | 2.4 | 0 | no |
| Scrub (first touch to Foam!) | about 12 | 14.1 (11.8 in a first try) | 1 to 2 drags | no |
| Shake lock after scrub | 1.5 | 0.2 to 0.3 | 0 | no |
| Foam | n/a | about 20 at slow pace | drags | no |
| Rinse (new step) | none | 4.8 | 1 drag | no |
| Brush | n/a | about 7.7 | strokes | no |
| Bow drag to next step | 1.4 + 1.0 | 2.1, Photo! at once | 1 drag | no |
| Photo step | 1 tap | snaps itself | 0 | no |
| Photo to camera back | 1.5 | 1.98 | 0 | yes |
| Photo to recap card | 3.1 | 2.23 | 0 | yes |

### Wash 2: Rosette, special Epic, perfume (steady), against round 1 wash 4
| Segment | Before s | After s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Recap X to cat in arms | n/a | about 6 (auto fetch of the front cat) | 1 | yes |
| Arms to wash view | 1.9 | about 2.0 | 0 | no |
| Scrub | n/a | 5.2 | 1 drag | no |
| Foam | n/a | 4.9 | 1 drag | no |
| Rinse | none | 5.5 | 1 drag | no |
| Clip | one tap a paw | blocked (hook) | 0 counted | yes |
| Shake after Clip | 1.56 | 0.3 | 0 | no |
| Brush | n/a | 10 strokes, about half counted (hook) | 10 | yes |
| Bow drag | 1.77 | 2.1 | 1 drag | no |
| Perfume hold to full | 2.1 | 2.0 | 1 hold | no |
| Photo to recap | 3.1 | 2.3 | 0 | yes |

### Wash 3: LilacCloud L4 Epic, child wobbly scrub
| Segment | Before s | After s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Next cat to cat in arms (line shift and a card) | 5.8 | 6.87 | 2 (Next cat, card X) | yes, card 6 s |
| Arms to wash view | 1.9 | 1.7 (8.6 from the tap) | 0 | yes |
| Scrub | n/a | 10.4 | 1 wobbly drag | no |
| Foam | n/a | 9.2 | drags | no |
| Rinse | none | 5.1 | 1 drag | no |
| Clip | n/a | blocked, 6 taps and R2 did nothing (hook) | 6 | yes |
| Brush | n/a | 13 strokes reached 83% (hook) | 13 | yes |
| Bow drag to Spray! | 1.77 | about 2.1 | 1 drag | no |
| Perfume hint | none in 9.5 | hand picture at 0.61 | 0 | no |
| Perfume hold | 2.1 | 2.07 | 1 hold | no |
| Photo to recap | 3.1 | 2.25 | 0 | yes |

### Wash 4: Inky L3 claws (steady)
| Segment | Before s | After s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Next cat to cat in arms (line shift, card) | 2.3 | 6.36 | 2 | yes |
| Scrub | n/a | 6.2 | 1 drag | no |
| Foam | n/a | 7.0 | 1 drag | no |
| Rinse | none | 4.8 plus a second drag | 2 drags | no |
| Clip | one tap a paw | claws 38 to 71 px below the screen (hook) | 0 | yes |
| Shake after Clip | 1.56 | about 0.4 | 0 | no |
| Brush | n/a | 4 strokes on 4 tangles, 1 counted (hook) | 4 | yes |
| Bow drag to Photo! | 1.65 | about 2.1 | 1 drag | no |
| Photo to recap | 3.1 | 2.27 | 0 | yes |

### Wash 5: LilacCloud L4 Epic (steady, Next cat with no line shift)
| Segment | Before s | After s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Next cat to cat in arms | 0.9 | 0.94 | 1 | no |
| Next cat to wash view | 2.7 | 2.71 | 0 | no |
| Scrub | n/a | 6.2 | 1 drag | no |
| Foam | n/a | 6.6 | 1 drag | no |
| Rinse | none | 4.7 | 1 drag | no |
| Clip | n/a | claws mid screen while the camera still eased in (hook) | 0 | yes |
| Brush | n/a | 7 strokes reached 67%, then stalled (hook) | 7 | yes |
| Bow drag | 1.77 | 2.1 | 1 drag | no |
| Perfume hint | none | hand picture at 0.51 | 0 | no |
| Perfume hold to Photo! | 2.1 | 2.1 | 1 hold | no |
| Photo to recap | 3.1 | 1.96 (no hitch) | 0 | yes |

### Rough human time per wash now (steady hands, no blocks)
Scrub 5 to 6 s, foam 5 to 7 s, rinse 5 s, brush 6 to 8 s if strokes count, bow 2 s, perfume 2 s, plus about 5 s of game waits (round 1: about 8 s). About 30 s for L1, 35 s with claws, 37 s for Epic, including the new rinse step.

## The six checks
1. **Take right after a line shift.** A plain Take is not possible after a wash: while the recap is up there are no prompts, and closing the recap with X does the same as Next cat (fetches the front cat). Next cat alone after a shift: no Take prompt flicker (takeSteady works), but slow, 6.87 s and 6.36 s to arms, because a card opened by itself and a cat left mid fetch so it re-targeted. With no shift and no card: 0.94 s to arms, 2.71 s to the wash view.
2. **washGlide camera entry.** Wash 1 still cut: 14.77 studs and 153.4 degrees in one frame. Washes 2 to 5 glided: largest one frame step 1.49 studs and 7.2 degrees. No entry hitch over 100 ms (round 1: 145 to 155 ms every time).
3. **Long slow wash with 3 cats waiting.** scrubFair ends the scrub in about 10 s even at child pace, so a 2 minute scrub is not possible; long whole washes were used. Wash 3 (about 250 s, 3 fresh cats waiting): nobody left, hearts fell to 0.28, 0.44, 0.60. Wash 5 (about 200 s, brush stalled): 2 of 3 left. Wash 1 (about 140 s): 2 left, one during the recap. In the first Play, 2 cats left about 100 s after arriving before any wash. Hearts drop fast while the recap or a card is up.
4. **L4 against L3 filth.** Yes, clearly: at scrub start LilacCloud L4 had 97 mud pieces and is brown all over, Inky L3 had 38 (Inky is black, so its grime is hard to see). Cotton L1 also looked quite brown. Pictures `shots\L4_lilaccloud_scrub_start.jpg`, `shots\L3_inky_scrub_start.jpg`, `shots\w1_cotton_L1_scrub_start.jpg`.
5. **Step words and the perfume hint.** Step lines are one word: Scrub!, Foam!, Rinse!, Clip!, Brush!, Bow!, Spray!, Photo!, each shown as the step starts. The moving finger hint shows 3.0 to 3.2 s after a step with no touch in every wash, also washes 1 to 3 (the rules say 1.5 s for early washes; never seen). Perfume: a hand "hold" picture at 0.51 to 0.61 s (round 1: nothing for 9.5 s). The same hold picture flashes for about 0.6 s after every lift during Brush, the wrong hint there.
6. **Photo, shake lock, Dryer, cards.** Photo snaps itself 0.4 s after Photo!; Photo! to recap 1.96 to 2.3 s (round 1: 3.1 to 3.4 s after the tap). Shake lock 0.2 to 0.4 s (round 1: 1.5 s). Dryer hidden in dev state; the recap now says "Washed". The Bubble Soap card was not seen, but other cards opened by themselves: "A special visitor! Wash their cat for lots of coins" and "You got a crate! Open it for a pet that helps" after Next cat, "Build an upgrade. Head to the Build board" after the first recap, and "Find us again! Favorite" at join.

## Camera and hitches
- Wash 1: entry cut 14.77 studs 153.4 degrees; exit cut 8.76 studs; photo hitch 254 ms.
- Washes 2 to 4: glide in and out; photo hitch 231 to 253 ms.
- Wash 5: glide in and out; no photo hitch.
- Clip close-up: the camera ends 1.3 to 1.6 studs from the cat. Wash 2: inside the fur, claws 130 to 170 px below the screen. Wash 3: claws on the bottom left edge (y 356 to 378), inside the thumbstick zone where touches are eaten. Wash 4: 38 to 71 px below the screen. Wash 5: mid screen while the camera was still easing in.

## Words a 6 year old could not follow
- One word steps are good, but "Clip!" means nothing when the claws are not on screen.
- "Spray!" with a hand picture is clear; the same hand flashing during Brush is not.
- Recap: "Picked early", "Earned 2/5" and "1/5", "2/5 star wash", "Extra dirty", "Happy owner tip", "Goal 1 / 26", "Claim". The name now shows "Lilac Cloud" (fixed).
- Cards: "A special visitor! Wash their cat for lots of coins", "You got a crate! Open it for a pet that helps", "Build an upgrade. Head to the Build board". Toast "A special visitor brought Rosette! Only you can wash them". Pops "x8" to "x13" land on the cat.

## Console
- `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` 3 times at Play start (same as round 1).
- MemoryStoreService, ProfileStore and DataStore notices: local place only, expected.
- No game errors.

## Friction, worst first
1. **Clip cannot be done.** The close-up puts the claws off screen or in the thumbstick corner; taps and R2 do not snip. A child is stuck on every clawed cat.
2. **Brush strokes stop counting** at 50 to 83% after 7 to 13 strokes (washes 2 to 5). Part may be the tool's 0.29 s per move, but steady strokes still stalled.
3. **Cards open by themselves** after a recap and after Next cat (special visitor, crate, build). They block the fetch for about 6 s while the line drains, and break "no menu opens by itself".
4. **Waiting cats still leave**: two in long washes, one during a recap, two at join before any wash. Hearts fall fast while cards or the recap are up.
5. **Recap X equals Next cat**: the player cannot close the card and pick another cat; no Take prompt while the card is up.
6. Hints wait about 3 s in every wash; the 1.5 s early wash wait did not show.
7. 230 to 254 ms hitch at the photo in 4 of 5 washes.
8. The first wash still cuts in (14.8 studs, 153 degrees) and out (8.8 studs); later washes glide.
9. The hold hand flashes during Brush after every lift.
10. Recap words "Picked early", "Earned 2/5", "2/5 star wash", "Extra dirty"; still no Dryer, so no dry step.

## Better than round 1
Photo snaps itself, photo to recap 2.0 to 2.3 s (was 3.1 to 3.4), shake lock 0.3 s (was 1.5), washes 2 to 5 glide in with no hitch (was 150 ms every time), the perfume hint shows at 0.5 s (was none), step lines are one word, the Take prompt no longer flickers, level 4 reads clearly filthier than level 3, and the recap shows "Lilac Cloud" and "Washed".
