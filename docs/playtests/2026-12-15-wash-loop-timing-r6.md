# Wash loop timing round 6 (issue 3200)

Sync-Agent on Derek's PC, 2026-12-15, with his OK for Studio use today. Same method as [round 5](2026-12-15-wash-loop-timing-r5.md), now with washTrim, popsWait and recapPick on. Captures stay on the PC under `Downloads\roblox\qa\2026-12-15\wash-timing-r6\` (p1a.mp4 and p2newsave.mp4 with start times, two logs, `shots\` 01 to 14, photo strips 15-w1/w3/w5, crate-card-video.jpg).

**Verdict: not clean.** Two things block a child: the waiting cat faces never show on the wide recap card (every new save recap), and after one pick at A06 size the walk back to the tub stopped and left the player holding the cat. Waits over 1 s remain: photo to recap about 1.4 s and Next cat to Scrub! 1.7 to 2.85 s.

## Setup
- Build: main 7db384d, local scratch place built with Rojo. Never saved or published; dev and live not touched.
- Switches on: washTrim, popsWait, recapPick and every round 5 switch (loopQuick, barsNeverStick, clawGlow, recapCalm, handDryer, calmCamera, stepsFinish, calmCards, holdPauses, washUiFixes, washGlideAll, washNoWait, nextCatCarry, filthyFilm, takeSteady, holdWhileWashing, scrubFair, shakeQuick, kidWords, washGlide), plus clawSnip, brushParts, washMeter, queueWindow, queuePick, counterSeat.
- Play 1 (old save): 1 Inky claws steady, 2 Djinn special visitor with claws and perfume slow wobbly, 3 Ginger claws steady, 4 Cotton claws steady, 5 Cotton steady at A06 size. Play 2 (new save, all at A06): opening Suds, Noodle slow wobbly, Cotton steady, Ginger claws steady.
- Devices: iPhone 14 (749x388), Galaxy A06 (705x338). Logger every 0.1 s (hint logger fixed, both plays have hint times); ffmpeg gfxcapture 60 fps. Real mouse drags; clip by single taps. The tool's mouse moves take about 0.25 s, so step times within a drag follow that pace.
- Test artifact: after a teleport the player stood at z 3.6 by the tub, where touch auto jump stopped the Next cat walk after washes 1 and 2. From wash 3 the stand point was z 2.0, so washes 1 and 2 have no valid Next cat time.

## Per wash: round 5 beside round 6

### Wash 1: Inky claws, steady, iPhone
| Segment | r5 s | r6 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Scrub | 3.1 | 8.6 (one drag did scrub, foam and rinse) | 1 drag | no |
| Foam | 6.7 | 8.4 | same drag | no |
| Rinse | 2.0 | 5.6 | same drag | no |
| Clip | 8 holds | 8 of 8 taps | 8 | no |
| Brush | 10 strokes | 3 strokes | 3 | no |
| Photo to recap | 1.63 | 1.45 | 0 | yes |

### Wash 2: Djinn special, slow wobbly, iPhone (r5: Muffin)
| Segment | r5 s | r6 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Scrub | 4.2 | 10.5 | 1 drag | no |
| Foam | stuck at 96% | 6.7, no stick | 1 drag | no |
| Rinse | 1.9 | 5.1 | 1 drag | no |
| Clip | n/a | 7 of 8 plus 1 extra tap | 9 | no |
| Brush | 2 strokes after rinse | 3 strokes | 3 | no |
| Spray hold | about 2 | about 2 | 1 hold | no |
| Photo to recap | 1.56 | 1.41 | 0 | yes |

### Wash 3: Ginger claws, steady, iPhone
| Segment | r5 s | r6 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Scrub / foam / rinse | n/a | about 8 / 8 / 6 | drags | no |
| Clip | 8 of 8 | 7 of 8 plus 1 tap | 9 | no |
| Brush | 10 strokes | 3 strokes | 3 | no |
| Photo to recap | 1.65 | 1.43 | 0 | yes |
| Pick face to Scrub! | n/a | 1.38 | 1 | yes |

### Wash 4: Cotton claws, iPhone then A06
| Segment | r5 s | r6 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Clip | 8 of 8 | a slide over paw 1 snipped 4, over paw 2 snipped 2, then 2 taps | 2 slides, 2 taps | no |
| Brush | about 10 strokes | 3 strokes | 3 | no |
| Photo to recap | 1.65 | 1.42 | 0 | yes |
| Next cat to Scrub! (A06) | 1.65 | 2.82 | 1 | yes |

### Wash 5: Cotton, A06
| Segment | r5 s | r6 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Foam | 4.5 | 12 (drag partly off the cat) | drags | no |
| Rinse | 3.1 | 2 drags | 2 | no |
| Brush | 10 strokes | 85% in the rinse drag, then 1 stroke | 1 | no |
| Bow hint after brush lift | n/a | 3.7 | 0 | yes |
| Photo to recap | 1.64 | 1.41 | 0 | yes |
| Pick a face | n/a | Jade taken, then the walk to the tub stopped | 1 | blocked |

### New save, A06
| Segment | r5 s | r6 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Photo to "Meet Suds!" | 1.63 | 1.34 | 0 | yes |
| "Open the spa!" to guide card | 4.0 | 4.3 | 1 | yes |
| Noodle (slow): Scrub! to finger | 1.46 | 1.55 | 0 | no |
| Noodle: scrub / foam / rinse | n/a / 5.7 / 4.8 | 8.9 / 7.5 / 7.2, no stick | drags | no |
| Noodle: brush | bar moved every stroke | 60% in the drag, then 1 stroke | 1 | no |
| Noodle: Photo to recap | 1.65 | 1.40 | 0 | yes |
| Noodle: Next cat to Scrub! | 1.75 | 1.89 | 1 | yes |
| Cotton (steady): scrub / foam / rinse / brush | n/a | 3.1 / 2.8 / 4.8 / 1.6, all one drag | 1 drag | no |
| Cotton: Photo to recap / Next cat | n/a | 1.39 / 1.74 | 1 | yes |
| Ginger: scrub / foam / rinse | n/a | 3.3 / 3.3 / 4.8 | drags | no |
| Ginger: Clip | n/a | 7 of 8 plus 1 tap | 9 | no |
| Ginger: brush | n/a | 3 strokes from 0 | 3 | no |
| Ginger: Photo to recap / Next cat | n/a | 1.43 / 2.85 (door walk 1.5) | 1 | yes |

## Checks
1. **Brush full in 5 or 6 strokes: FAIL, too few.** It fills in 3 strokes from 0 every time, and in 1 stroke after the rinse drag (round 5: 10 or 11). The strokes covered the whole cat.
2. **Slow wobbly foam with no stick: PASS.** Djinn 6.7 s, Noodle 7.5 s, both finished within the drag.
3. **Photo to recap about 1.2 s with the print seen: FAIL.** Every wash took 1.39 to 1.45 s (round 5: 1.56 to 1.66). About 0.3 s the camera flashes, about 0.9 s the cat goes into a bubble poof, then the card fades in with the photo on its left; no separate print was seen. Shots `15-photo-strip-w1`, `-w3`, `-w5`.
4. **Clip by single taps: PASS, with a catch.** Every tap on a claw snips it, but the claw camera drifts after Clip! starts, so 1 claw in 8 moved off its tap spot (Djinn, Ginger twice, Cotton). A slide over a paw also snips.
5. **No pop-up during the walk or a wash; crate cards wait: PASS.** No pop-ups on any real walk. The crate cards came 1.7 s after a Next cat tap while the player stood still (the stand point artifact) and stayed until tapped (57 s and 14 s). Toasts only on the recap. Shots `04`, `crate-card-video.jpg`.
6. **Favorite card only after the first wash: PASS.** Old save: join showed only "Build an upgrade"; the Favorite card came after the first wash ended. New save: no Favorite card in 4 washes (FavouriteAskRules: second visit or 10 cats).
7. **No hint right after a stroke: PASS.** Within a step the finger returns 1.51 to 1.63 s after a lift and PressHint at 2.5 s, none in the 0.75 s gaps between strokes. A new step's finger (Bow, Clip, Spray) shows 0.53 to 0.99 s after the lift.
8. **Pick waiting cats on the recap at both sizes: FAIL, partial.** Faces show only on the narrow card: wash 3 (iPhone) and wash 5 (A06) showed 2 faces of 49x49, and tapping face 2 took that cat both times. No faces on the wide two-column card (6 reward lines): wash 4 at both sizes and all 3 new save recaps. Shots `05`, `06`, `07`, `08`, `12` to `14`.

## Camera and hitches
Glide in, Scriptable during every step, Custom about 1 s after the recap, no jumps. One 474 ms hitch from switching the simulator device; none from the game. About 135 fps.

## Words a 6 year old could not follow
- Recap: "Picked early", "2/5", "3/5" and "5/5 star wash", "Extra dirty", "Happy owner tip, doubled", "Ribbon bow", "Washed and dried", "Grand opening gift", "Common", "Special", "New!", "Or pick!".
- Cards: "Build an upgrade. Head to the Build board.", "Find us again! Favorite the spa to find it fast next time.", "What a special visitor! If you enjoy the spa, a like helps other players find it!", "Bring the cat to the tub. Pick it up and carry it there.".
- Pop-ups and toasts: "You got a crate! Open it in Pets", "Djinn left you a crate!", "Tap to close", "A special visitor brought Djinn! Only you can wash them", "New special cat: Djinn (1 of 12)", "New Index stamp: Inky's hidden paw", quest toasts ("Take 2 cats early! +40 coins" and others).
- HUD: "Goal 1 / 26", "Lucky Day", "Speedy Day 3m left", "Soon in 5m", "Claim", the Starter Pack badge, "Drop".

## Console
- `Failed to apply StyleRule property 'CornerRadius' from '>> .RoundedCorner8 ::UICorner': Unable to cast string to UDim` (4 times).
- `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (3 times).
- MemoryStoreService, DataStore, OrderedDataStore and ProfileStore notices: local place only, expected.
- `[ShadowTrimService] shadowTrim on: 15554 dirt pieces...` (info).
- No game errors.

## Friction, worst first
1. **No pick faces on the wide recap card**, which is every new save recap.
2. **After the A06 pick the walk back to the tub stopped at once** (no test tool involved), leaving the child holding the cat. Likely touch auto jump near the tub.
3. **Next cat to Scrub! 1.7 to 2.85 s.**
4. **Photo to recap 1.39 to 1.45 s** against the 1.2 s target; no visible print.
5. **Brush fills in 3 strokes**, under the 5 or 6 target.
6. **Claw camera drift** costs about 1 extra tap per clawed cat.
7. Guide cards still open by themselves: "Build an upgrade" at join, "Bring the cat to the tub" 4.3 s after "Open the spa!".
8. Hard words on recaps and toasts.

## Better than round 5
Slow foam no longer sticks, no pop-ups during walks, the Favorite card waits until after the first wash, no hint nagging between strokes, photo to recap down about 0.2 s, and picking a face on the narrow recap takes the right cat.
