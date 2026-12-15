# Wash loop timing round 5 (issue 3190)

Sync-Agent on Derek's PC, 2026-12-15, with his OK for PC and Studio use today. Same method as [round 4](2026-12-15-wash-loop-timing-r4.md), now with the round 4 fixes on, plus the level 4 card picture check for PR 3175. Captures stay on the PC under `Downloads\roblox\qa\2026-12-15\wash-timing-r5\` (videos p1a, p1b, p2newsave with start times, two logs, 14 pictures in `shots\`).

**Verdict: not clean yet, but nothing blocks a child.** Every step finishes, every claw tap hits, the camera is calm and the Next cat button holds still. Two checks fail: crate pop-ups flash during the Next cat walk, and Photo to recap takes 1.56 to 1.66 s against the 1.2 s target.

## Setup
- Build: main 4a4ae9b (PR 3175 merge), built with Rojo as a local scratch place. Never saved or published; dev and live not touched.
- Switches: dev state. Confirmed on: loopQuick, barsNeverStick, clawGlow, recapCalm, handDryer, calmCamera and every round 4 switch (stepsFinish, calmCards, holdPauses, washUiFixes, washGlideAll, washNoWait, nextCatCarry, filthyFilm, takeSteady, holdWhileWashing, scrubFair, shakeQuick, kidWords, washGlide).
- Play 1 (old save seed). Washes: 1 Cotton L1 steady, 2 Muffin L2 slow wobbly, 3 Inky L3 claws steady, 4 Sherbet L4 special (claws, perfume) at A06 size, 5 LilacCloud L4 Epic (claws, perfume) at A06 size, 6 Cotton L1, 7 Ginger L3 orange with claws, 8 Cotton L3 with claws.
- Play 2 (fresh save): the opening cat Suds, then the first customer Noodle, then Next cat.
- Devices: iPhone 14 (749x388); Galaxy A06 (705x338) for washes 4 and 5 and check 8. Logger every 0.1 s; ffmpeg gfxcapture 60 fps. Real mouse drags only (steady: 30 px moves every 40 ms; slow: 10 px with a wobble).
- Test tool notes: the Studio MCP tool resets the camera type at the end of each call (a QA guard set it back, marked in the log); pathfinding failed once, so the player was moved to the counter; Play 1 has no hint times (logger bug), Play 2 has them; the tidy HUD hides the waiting faces, which were made visible by hand for check 10.

## Per wash: round 4 beside round 5

### Wash 1: Cotton L1, steady (r4: Cotton L1, steady)
| Segment | r4 s | r5 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Arrive to wash view | 0.85 | 0.6 | 0 | no |
| Scrub | 9.4 | 3.7 | 1 drag | no |
| Foam | in the scrub drag | 6.9, same drag | 0 extra | no |
| Rinse | 4.6 | 4.7, same drag | 0 extra | no |
| Brush | 7 strokes | 11 strokes, each moved the bar | 11 | no |
| Dryer | none | about 1 | 0 | no |
| Photo to recap | 1.95 | 1.64 | 0 | yes |
| Photo to camera back | 2.36 | 2.5 | 0 | yes |
| Next cat to wash view | n/a | 1.96 | 1 | no |

### Wash 2: Muffin L2, slow (r4: Inky, slow)
| Segment | r4 s | r5 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Scrub | 15.7 | 4.2 | 1 | no |
| Foam | about 22.5 | stuck at 96% over 10 s, extra drag finished | 2 | yes |
| Rinse | about 6.4 | 1.9 | 1 | no |
| Brush | stalled at 83%, 10 strokes | 92% after the rinse drag, then 2 strokes | 2 | no |
| Photo to recap | 1.95 | 1.56 | 0 | yes |
| Next cat to wash view | 3.5 | 1.63 | 1 | no |

### Wash 3: Inky L3 claws, steady
| Segment | r4 s | r5 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Scrub | 15.7 | 3.1 | 1 | no |
| Foam | about 22.5 | 6.7, one drag | 1 | no |
| Rinse | about 6.4 | 2.0 | 1 | no |
| Clip | about 9 taps, 1 miss | 8 of 8 holds hit | 8 | no |
| Brush | 10 strokes | 10 strokes, each moved the bar | 10 | no |
| Photo to recap | 1.95 | 1.63 | 0 | yes |
| Next cat to wash view | 3.5 | 1.7 | 1 | no |

### Wash 4: Sherbet L4 special, A06 size (r4: Jade special)
| Segment | r4 s | r5 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Scrub | 9.4 | about 4 | 1 | no |
| Foam | about 9.4 | 4.8 | 1 | no |
| Rinse | 7.4 | 4.5 | 1 | no |
| Clip | 9 taps, 1 miss | 8 of 8 | 8 | no |
| Brush | 8 strokes with a 3 s stall | 11 strokes | 11 | no |
| Spray | about 2.0 | about 2 | 1 hold | no |
| Photo to recap | 2.06 | 1.66 | 0 | yes |
| Next cat to wash view | 2.6 | 1.4 (crate pop-up flashed, check 9) | 1 | no |

### Wash 5: LilacCloud L4 Epic, A06 size (r4: Cocoa, slow)
| Segment | r4 s | r5 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Foam | about 25, stuck at 93% | 4.5 | 1 | no |
| Rinse | about 4.2 | 3.1 | 1 | no |
| Clip | n/a | 8 of 8 | 8 | no |
| Brush | 4 strokes | 10 strokes | 10 | no |
| Photo to recap | 1.96 | 1.64 | 0 | yes |
| Next cat to wash view | n/a | 1.6 | 1 | no |

### Washes 6 to 8 (r4: Cotton L1)
| Segment | r4 s | r5 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Brush | 7 strokes with a 3 s stall | 6 plus the rinse drag, 10, about 10 | 6 to 10 | no |
| Clip (washes 7, 8) | n/a | 8 of 8 each | 8 | no |
| Photo to recap | 1.95 | 1.65 each | 0 | yes |
| Next cat to wash view | 2.59 | 1.65, 1.66 | 1 | no |

### New save (Play 2)
| Segment | r4 | r5 | Taps | Idle over 1 s |
|---|---|---|---|---|
| First camera turn | 137 deg in 0.38 s, 7.1 deg end snap | 124.4 deg in 0.62 s, no snap | 0 | no |
| Photo to "Meet Suds!" | 1.84 | 1.63 | 0 | yes |
| "Open the spa!" to guide card | 4 | 4.0 | 1 | yes |
| Noodle: Scrub! to finger hint | 1.43 | 1.46 | 0 | no |
| Noodle: foam / rinse | about 10 / 11 | 5.7 / 4.8 | drags | no |
| Noodle: brush | 3 strokes | bar moved every stroke, 25% to 98% | strokes | no |
| Noodle: Photo to recap | 2.07 | 1.65 | 0 | yes |
| Noodle: Next cat to arms / wash view | 2.9 / 4.2 | 0.9 / 1.75 | 1 | no |

## The ten checks
1. **Brush bar moves on every stroke: PASS.** No stalls, but a full brush from 0 now takes 10 or 11 strokes.
2. **One long drag finishes foam: PASS steady (6.7 s), FAIL slow** (stuck at 96% over 10 s until another drag).
3. **Claw glow on Inky, Cotton and an orange cat: PASS.** Yellow glow on every claw, the next claw brighter; clear on black, orange and white fur. Shots `check3_clawglow_inky_p1a_479s`, `check3_clawglow_ginger_orange_p1b_293s`, `check3_clawglow_cotton_p1b_425s`.
4. **Clip by touch at phone size: PASS.** 8 of 8 holds hit on 5 clawed cats, iPhone 14 and A06; clipping goes claw by claw.
5. **New save first camera turn: PASS.** 124.4 degrees in 0.62 s (peak about 385 deg/s), one slow 29 ms frame of 10.4 degrees, eases out with no end snap. Capture `p2newsave.mp4` (about 54 s).
6. **Next cat to wash view 2 s or less: PASS** (1.4 to 1.96 s). **Photo to recap about 1.2 s: FAIL** (1.56 to 1.66 s every wash).
7. **Hand dryer never covers the face or a button: PASS** (29 samples, 0 px overlap).
8. **Next cat button at A06 size: PASS.** Common, special and Epic recaps all place it at 479,218 (125x45): 0 px move (round 4: 9 px). Shots `a06_recap_common_inky`, `a06_recap_special_sherbet`.
9. **Held pop-up only after the walk back: FAIL.** After Next cat on the Sherbet recap, "You got a crate! Open it in Pets / Tap to close" then "Sherbet left you a crate! Tap to close" showed during the auto carry walk and closed themselves as the wash began. Noodle's walk in the new save showed none. Shots `check9_crate_pop_during_walk_p1b_0s`, `a06_lilac_scrub_after_crate_flash`.
10. **Level 4 card pictures (PR 3175): PASS.** All 108 Dirty4 ids preload in Edit. Who's next? showed Starcoat (Legendary), Jade (Special) and Comet (Legendary) with their level 4 pictures, no emoji stand-in. Catch: the tidy HUD hides the waiting faces, so a child rarely reaches these cards. Shots `check10_L4_cards_starcoat_jade_comet_p1b_576s`, `L4_whos_next_starcoat_jade_comet`. At Roblox, 54 of the 108 thumbnails were Completed and 54 still Pending at 18:47 UTC (generation still running).

## Camera and hitches
Every wash glides in and back with no jump; the camera returns 2.5 s after Photo!. Longest photo frame 13.3 ms. The only frames over 100 ms (362 and 355 ms) came from switching the simulator device.

## Words a 6 year old could not follow
- Recap: "Picked early", "Earned 2/5", "2/5 star wash", "3/5 star wash", "Extra dirty", "Happy owner tip", "Happy owner tip, doubled", "Ribbon bow", "Washed and dried", "Grand opening gift", "Special", "New!".
- Who's next?: "A special visitor is here · only you can wash their cat", "Up next", "Wash next", "5 steps", "Quick!", "100+".
- Pop-ups and toasts: "You got a crate! Open it in Pets", "Sherbet left you a crate! Tap to close", "CatPass level 1! A reward waits.", "Quest done: Wash 5 customer cats! +50 coins. +2 Bubble Shampoo", "Bring the cat to the tub. Pick it up and carry it there.".
- HUD: "Goal 1 / 26", "Lucky Day 12m left", "Quick Wash", "Claim", "8m left", the Starter Pack badge.

## Console
- `Failed to apply StyleRule property 'CornerRadius' from '>> .RoundedCorner8 ::UICorner': Unable to cast string to UDim` (4 times).
- `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (2 times).
- MemoryStoreService, DataStore and OrderedDataStore notices: local place only, expected.
- No game errors.

## Friction, worst first
1. **Crate pop-ups flash during the Next cat walk**: they say "Tap to close" but vanish before a child can read or tap them.
2. **Photo to recap 1.56 to 1.66 s** against the 1.2 s target: about 0.45 s over every wash.
3. **Brush needs 10 or 11 strokes from 0**: now the longest step.
4. **Slow wobbly foam sticks at 96%** for over 10 s and needs another drag.
5. **Clip needs 8 holds per clawed cat** (every hold hits).
6. The tidy HUD hides the Who's next? faces, so the level 4 cards are hard to reach.
7. "Find us again! Favorite" opens by itself at join.
8. The guide card "Bring the cat to the tub" comes 4 s after "Open the spa!".
9. The finger hint showed 0.12 s after a brush stroke ended at 85% (new save).
10. The recap and pop-up words above.

## Better than round 4
No brush stalls, claws glow and every hold hits, the first camera turn is calm with no snap, Next cat to wash view is 1.4 to 2 s (was 2.6 to 4.2), photo to recap dropped about 0.3 s, the hand dryer stays clear of the face and buttons, and the Next cat button no longer moves.
