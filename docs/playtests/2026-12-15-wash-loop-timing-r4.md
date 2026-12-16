# Wash loop timing round 4 (issue 3176)

Sync-Agent on Derek's PC, 2026-12-15, with his OK for PC and Studio use today. Same method as rounds 1 and 3 ([round 1](2026-12-15-wash-loop-timing.md), [round 3](2026-12-15-wash-loop-timing-r3.md)), now with the round 3 fixes on. Captures stay on the PC under `Downloads\roblox\qa\2026-12-15\wash-timing-r4\` (5 videos with start times, 2 logs, 12 pictures in `shots\`), because PC uploads to the shared folder do not arrive.

**Verdict: not clean yet.** The brush stall (with the wrong hold hand showing) and hard-to-see claws can confuse a child; Next cat to wash view and Photo to recap still wait over 1 s.

## Setup
- Build: main 7fd33a1, built with Rojo as a local scratch place. Never saved or published; dev and live not touched.
- Switches: dev state. Confirmed on: stepsFinish, calmCards, holdPauses, washUiFixes, washGlideAll, washNoWait, nextCatCarry, filthyFilm, takeSteady, holdWhileWashing, scrubFair, shakeQuick, kidWords, washGlide (also washPause).
- Play 1 (old save seed: stars 60, coins 5,000, no opening), line forced to Cotton L1, Muffin L2, Inky L3 claws, LilacCloud L4 Epic perfume, Cotton L1. Play 2: a fresh save with the opening (Suds), for the hint and first-wash camera checks.
- Device: Studio Device Simulator iPhone 14, game view 749x388, mouse arrives as touch. Logger every 0.1 s; ffmpeg gfxcapture 60 fps.
- Input: every scrub, foam, rinse and brush was a real mouse drag (steady: 30 px moves every 40 ms; slow: 10 px moves with a 6 px wobble). Clip by real taps and gamepad R2. No test hook this round. The test tool adds about 0.3 s per move and 20 to 50 s between calls, which the game counts as idle.
- The line drifted. Play 1 washes: 1 Cotton L1 (steady), 2 Inky L3 claws (slow), 3 Jade L4 special visitor with claws and perfume (steady), 4 Cotton L1 (steady), 5 Cocoa (slow). Play 2: opening Suds, Misty, Muffin, then Djinn (stopped at its Scrub! hint).
- The Studio MCP tool reset the camera type twice in wash 2 when a call ended mid camera handback; set back by hand. That is the tool, not the game.

## Per wash: round 3 beside round 4

### Wash 1: Cotton L1, steady (r3: Cotton L1, slow)
| Segment | r3 s | r4 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Take (E) to cat in arms | 0.06 | 0.16 | 1 | no |
| Arrive at tub to wash view | 2.4 (from take) | 0.85 | 0 | no |
| Scrub | 14.1 slow | 9.4 (drag also took foam to 93%) | 1 drag | no |
| Foam | about 20 slow | finished in the scrub drag | 0 | no |
| Rinse | 4.8 | 4.6 | 1 drag | no |
| Brush | about 7.7 (hook) | 7 strokes to full | 7 | no |
| Bow drag to next step | 2.1 | Photo! at once on release | 1 drag | no |
| Photo to recap card | 2.23 | 1.95 | 0 | yes |
| Photo to camera back | 1.98 | 2.36 | 0 | yes |

### Wash 2: Inky L3 claws, slow (r3: Inky L3, steady)
| Segment | r3 s | r4 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Recap X, walk, E at counter to arms | auto fetch about 6 | X only closed; walk and E took the cat | 2 | no |
| Scrub! to hint | 3.0 to 3.2 | 1.44 | 0 | no |
| Scrub | 6.2 | 15.7 slow | 1 drag | no |
| Foam | 7.0 | about 22.5 slow | drags | no |
| Rinse | 4.8 plus a second drag | about 6.4 | 1 drag | no |
| Clip | blocked (hook) | close-up 2.39 studs; touch snipped (1 miss), R2 snipped | about 9 | no |
| Brush | 4 strokes (hook) | stuck at 83% for 5 strokes, full after 10 (backstop) | 10 | yes |
| Photo to recap | 2.27 | 1.95 | 0 | yes |
| Next cat to arms / wash view | 6.36 / n/a | 1.75 / 3.5 | 1 | yes |

### Wash 3: Jade L4 special, claws, perfume, steady (r3: Rosette special, steady)
| Segment | r3 s | r4 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Scrub! to hint | 3.0 to 3.2 | 1.49 | 0 | no |
| Scrub | 5.2 | 9.4 (97 mud pieces) | 1 drag | no |
| Foam | 4.9 | about 6.4 plus 3 in the scrub drag | drags | no |
| Rinse | 5.5 | 7.4 | 1 drag | no |
| Clip | blocked (hook) | touch snipped 7 of 8, retry worked | 9 | no |
| Brush | 10 strokes (hook) | 5 down strokes to 67%, then 3 across to full | 8 | yes, about 3 s |
| Spray hint / hold | 0.61 / 2.0 | 0.76 / about 2.0 | 1 hold | no |
| Photo to recap | 2.3 | 2.06 | 0 | yes |
| Next cat to arms / wash view | 6.87 / 8.6 | 0.72 / 2.6 | 1 | yes |

### Wash 4: Cotton L1, steady
| Segment | r3 s | r4 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Next cat to arms / wash view | 0.94 / 2.71 | 0.82 / 2.59 | 1 | yes |
| Scrub! to hint | 3.0 to 3.2 | 2.92 (4th wash, early hints over) | 0 | no |
| Scrub | 14.1 slow | 9.3 | 1 drag | no |
| Foam | about 20 slow | about 10 | drags | no |
| Rinse | 4.8 | 5.7 (jumped 46% to done) | 1 drag | no |
| Brush | about 7.7 | 7 strokes, stuck at 67% for a while | 7 | yes, about 3 s |
| Bow hint / drag | n/a / 2.1 | 3.1 / Photo! at once | 1 drag | no |
| Photo to recap | 2.23 | 1.95 | 0 | yes |

### Wash 5: Cocoa, slow wobbly (r3: LilacCloud L4, child pace)
| Segment | r3 s | r4 s | Taps | Idle over 1 s |
|---|---|---|---|---|
| Next cat to arms | 6.87 | under 1 | 1 | no |
| Scrub | 10.4 | 15.5 | 1 wobbly drag | no |
| Foam | 9.2 | about 25 (stuck at 93% until an extra drag) | drags | yes |
| Rinse | 5.1 | about 4.2 | 1 drag | no |
| Brush | 13 strokes to 83% (hook) | full in 4 slow strokes | 4 | no |
| Photo to recap | 2.25 | 1.96 | 0 | yes |

### New save (Play 2)
| Segment | s | Taps | Idle over 1 s |
|---|---|---|---|
| Opening: Scrub! to finger hint | 0.79 | 0 | no |
| Opening steps | Scrub, Brush, Bow, Photo (no foam, rinse) | drags | no |
| Opening: Photo to "Meet Suds!" card | 1.84 | 0 | yes |
| Wash 2 (Misty): Put in tub to Scrub! | 0.5 | 1 (E) | no |
| Wash 2: Scrub! to finger | 1.43 | 0 | no |
| Wash 2: scrub / foam / rinse / brush | about 9.2 / 10 / 11 / 3 strokes | drags | no |
| Wash 2: Bow hint | 1.6 | 0 | no |
| Wash 2: Photo to recap | 2.07 | 0 | yes |
| Wash 2: Next cat to arms / wash view | 2.9 / 4.2 | 1 | yes |
| Wash 3 (Muffin): Scrub! to finger | 1.42 | 0 | no |
| Wash 3: brush | 4 strokes to full | 4 | no |
| Wash 3: Photo to recap | 2.07 | 0 | yes |
| Wash 3: Next cat to arms / wash view | about 2.9 / 4.2 | 1 | yes |
| Wash 4 (Djinn): Scrub! to finger | 2.99 (early hints over) | 0 | no |

## The nine checks
1. **Clip by touch and gamepad R2 at phone size: PASS, with a catch.** The close-up frames the paws (2.39 studs from the cat); claws sit at the top under the progress bar, far from the thumbstick zone. Touch snipped them (one miss per clawed wash, retry worked); R2 snipped too. Catch: the camera looks down into the water and Inky's claws are black on black, so a child may not see what to tap. Captures `wash1b.mp4`, `wash2b.mp4`, `shots\w2_inky_clip_closeup.jpg`, `shots\w3_jade_clip_closeup.jpg`.
2. **Brush reaches full every wash: PASS, but it stalls.** Full in all washes (3 to 10 strokes), but in washes 2, 3 and 4 strokes stopped counting at 83% or 67% for up to 5 strokes; the backstop finished wash 2 after 10. Captures `wash1b.mp4`, `wash2b.mp4`, `wash4.mp4`, `shots\w2_brush_stuck_83.jpg`.
3. **Photo frame hitch: PASS.** No frame over 100 ms in any wash (round 3: 231 to 254 ms); longest 12.8 to 26.1 ms. Photo! to recap 1.84 to 2.07 s.
4. **First wash camera swing: glides, but fast.** Old save wash 1: no cut, largest step 2.47 studs and 18.8 degrees in one frame. New save opening: about 137 degrees in 0.38 s (about 360 degrees a second at peak), one 17 degree frame, a 7.1 degree snap at the end. Fine for a player who knows the game; a quick whip for a brand new child. About 0.7 s would feel calm. Captures `wash1.mp4` (about 40 s), `newsave.mp4` (about 51 s).
5. **Recap X, then take a counter cat by hand: PASS.** X only closed the card; walking to the counter and E took the cat. Capture `wash1b.mp4` (from about 44 s). One card opened at the counter while free: "Want a reminder? A ding when your build is done", with nothing being built (`shots\w2_card_reminder_at_counter.jpg`).
6. **Hints at 1.5 s in the first washes of a new save: PASS.** New save: 1.43 s and 1.42 s, back to 2.99 s on the 4th wash; the opening wash at 0.79 s. Play 1 washes 2 and 3: 1.44 and 1.49 s; wash 4: 2.92 s.
7. **No hold hand between Brush strokes: FAIL in Play 1, clean in the new save.** In Play 1 the hold hand (PressHint) flashed between strokes for 0.15 to 1.2 s in washes 1 to 4, and the finger 0.15 to 0.4 s in wash 2. Every flash came while the bar was stuck: the rule hides the hand only if the bar moved in the last 2.5 s, so a stalled brush shows the wrong "hold" picture while the child is still stroking.
8. **Guide cards wait until the player is free: PASS.** None mid wash or right after Next cat. While free: "Find us again! Favorite" at join (`shots\join_favorite_card.jpg`), the reminder card (check 5), and "Bring the cat to the tub" 4 s after "Open the spa!". "Jade left you a crate! Tap to close" sat over the Jade recap and ate the first tap (`shots\w3_jade_recap.jpg`).
9. **Waiting cats hold: PASS.** Recap: hearts held for 15 s and 10 s. Join: new save customers stayed at full for over 70 s. Slow wash 5: all 3 stayed full about 190 s. Two cats left during slow wash 2, while the test tool sat idle over 30 s (the hold stops after 30 s idle by design).

## Camera and hitches
| Wash | Entry | Exit | Photo hitch |
|---|---|---|---|
| Play 1 wash 1 | glide, top step 2.47 studs 18.8 deg | glide | none |
| Play 1 washes 2 to 5 | glide | glide | none |
| New save opening | glide, about 137 deg in 0.38 s, one 17 deg frame, 7 deg end snap | eased back | none (12.8 ms) |
| New save washes 2, 3 | glide | glide | none (26.1, 22.5 ms) |

## Words a 6 year old could not follow
- Recap: "Picked early", "Earned 2/5", "2/5 star wash", "Extra dirty", "Happy owner tip", "Happy owner tip, doubled", "Grand opening gift", "Bow Day", "Special", "New!".
- Cards and toasts: "Want a reminder? A ding when your build is done", "A special visitor brought Jade! Only you can wash them", "Jade left you a crate! Tap to close", "New Index stamp: Inky's hidden paw", "Find us again! Favorite", "Pick it up and carry it there".
- HUD: "Goal 1 / 26", "Claim", "Soon / in 5m", the Starter Pack badge (did not open by itself).
- One word steps are fine; "Clip!" works now that the claws are on screen.

## Console
- `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (both Plays, same as rounds 1 and 3).
- `Failed to apply StyleRule property 'CornerRadius' from '>> .RoundedCorner8 ::UICorner': Unable to cast string to UDim` 4 times in Edit before Play (source not found).
- MemoryStoreService, ProfileStore, DataStore and OrderedDataStore notices: local place only, expected.
- No game errors.

## Friction, worst first
1. **Brush stalls** at 67% or 83% for up to 5 strokes (washes 2 to 4), with the hold-hand picture flashing during the stall: the wrong hint, 3 to 10 s wasted.
2. **Clip claws are hard to see**: under the water, black on black on dark cats, at the top edge under the bar. One tap in 8 missed per clawed wash.
3. **Foam can stick at 93%** until an extra drag (wash 5, and wash 1 within the scrub drag).
4. **Next cat to wash view takes 2.6 to 3.5 s** in an old save and 4.2 s in a new save.
5. **Photo to recap 1.84 to 2.07 s** every wash: better than round 3, still over 1 s.
6. **Cards and pops while free**: Favorite card at join, a reminder card for a build that does not exist, the crate pop over the recap eats the first tap, the guide card 4 s after "Open the spa!".
7. **Opening camera turn is a fast whip** (about 137 degrees in 0.38 s, 7 degree end snap).
8. **Recap words** are not readable for a 6 year old; the stars and coins carry it.
9. **The Next cat button moves** between the common and special visitor recap cards, so the same tap spot missed once.

## Better than round 3
Clip can be done by touch and R2, no photo hitch, every wash glides in, early hints show at about 1.4 s, recap X just closes the card, guide cards wait until the player is free, waiting cats hold through the recap, join and slow washes, and Next cat to arms is under 1 s without a line shift.
