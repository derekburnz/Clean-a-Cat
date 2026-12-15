# Wash loop timing, 5 customer washes (issue 3130)

Sync-Agent on Derek's PC, 2026-12-15, with his OK ("ok to all", "can use studio"). Captures stay on the PC under `Downloads\roblox\qa\2026-12-15\wash-timing\` (videos wash1 to wash5, logs, pictures), because PC uploads to the shared folder do not arrive.

## Setup
- Build: main 6c93daf, built with Rojo as a local scratch place. Never saved or published; dev and live not touched.
- Switches: dev state (every switch on except the ones in `dev-switch-hold.txt`), local scratch patch only.
- Save seed (scratch only): stars 60, coins 5,000, no opening. Customer kind and dirt level forced in arrival order.
- Device: Studio Device Simulator iPhone 14, game view 749x388. Mouse arrives as touch.
- Video: ffmpeg gfxcapture of the Studio window, 60 fps, no cursor. A client logger read the screen every 0.1 s (words on screen, prompts, camera jumps over 4 studs or 25 degrees in a frame, hitches over 100 ms, console warnings).
- Input: real mouse for the bow drag, perfume hold, photo tap, Next cat and two real scrub drags in wash 1. Other hand drags (scrub, foam, claws, brush) were finished by the test hook `CleanACat_TestStep` 1.0 s after each step showed, so those seconds are not human times. Game waits, bow, perfume, photo and Next cat are real.
- Washes: 1 Cotton level 1; 2 Muffin level 2; 3 Inky level 3 with claws; 4 LilacCloud level 4 Epic with perfume; 5 Cotton level 1 with the Blow Dryer built in the save.

## Big finding: no Blow Dryer in the dev switch state
With `tubBuilds` and `dirtLevels` on, BuildRules hides the Brush Table, Blow Dryer, Bubble Bath and Pawdicure (`hiddenWhen = OLD_STATION`). A save that built the Dryer is refunded once and the Dryer is not placed, so the dry step (`DRY_SECONDS` 2.5) never runs. Wash 5 ran the same as wash 1, yet the recap still says "Washed and dried".

## Wash 1: Cotton, level 1
| Segment | Seconds | Taps or input | Idle over 1 s |
|---|---|---|---|
| Take (E) to cat in arms | 0.1 | 1 | no |
| Carry to tub (auto put) and cut to wash view | 2.4 | 0 | no |
| Scrub the mud (tool auto picked) | real rub: 4 s gave 20%, 8 s gave 60%; full scrub about 12 s steady rubbing | 1 long drag | hint words only after 3.0 s |
| Shake after scrub, bar locked | 1.5 | 0 | yes |
| Foam up the cat (hook) | n/a | drag | hint after 0.5 s |
| Foam to brush | 0.1, no shake | 0 | no |
| Brush the fur (hook) | n/a | strokes | hint after 3.0 s |
| Bow step shows ("So fluffy!" 1.35 s) | hint words after 3.8 s | 0 | no |
| Bow drag | about 1.4 s drag, next step 1.0 s after drop | 1 drag | no |
| Take the photo | hint after 3.0 s | 1 tap | no |
| Photo tap to camera back on player (flash, print) | 1.5 | 0 | yes |
| Camera back to recap card | 1.6 (HUD only, no card) | 0 | yes |

## Wash 2: Muffin, level 2 (same steps; foamSplit gives every cat the foam step)
| Segment | Seconds | Taps | Idle over 1 s |
|---|---|---|---|
| Take to cat in arms | 0.16 | 1 | no |
| Carry to tub and wash view | 1.9 | 0 | no |
| Scrub (hook), shake to foam | about 1.5 | drag | yes, shake |
| Foam (hook) to brush, bar opens 0.5 s later | 0.5 | drag | no |
| Bow drag to photo step | 1.75 with drag | 1 drag | no |
| Photo tap to recap | 3.1 | 1 tap | yes |

## Wash 3: Inky, level 3 with claws
| Segment | Seconds | Taps | Idle over 1 s |
|---|---|---|---|
| Next cat tap to cat in arms | 2.3 | 1 | yes, about 1.5 s auto walk |
| Arms to wash view (auto put) | 1.1 | 0 | no |
| Scrub, foam (hook) | n/a | drags | shake 1.5 |
| Trim the claws: bar opens 0.5 s later, "Tap each claw" at 0.8 s | n/a | one tap per paw | no |
| Shake after claws, brush bar locked | 1.56 | 0 | yes |
| Brush (hook) to bow | n/a | strokes | hint after 1.7 s |
| Bow drag to photo step | 1.65 with drag | 1 drag | no |
| Photo tap to recap | 3.1 | 1 tap | yes |

## Wash 4: LilacCloud, level 4 Epic, perfume
| Segment | Seconds | Taps | Idle over 1 s |
|---|---|---|---|
| Next cat tap: guide card "Buy the Bubble Soap. It makes scrubs faster. Show me / X" opens by itself | 0 | 0 | covers the bottom of the screen |
| Take tap to cat in arms | 5.8 (Take prompt flickered 4 times) | 1 | yes |
| Arms to wash view | 1.9 | 0 | no |
| Scrub, foam, claws (hook), pop "x19" | n/a | drags, taps | shakes 1.5 and 1.7 |
| Brush (hook) to bow | n/a | strokes | hint after 1.7 s |
| Bow drag to "Spritz the perfume" | 1.77 with drag | 1 drag | no |
| Spritz the perfume: no hint words in 9.5 s, only the arrow ring | hold 2.1 s real | 1 hold | n/a |
| Photo tap to recap | 3.1 | 1 tap | yes |

Next cat already walks the player to the counter, takes the next cat and puts it in the tub. Measured alone after wash 5: Next cat to cat in arms 0.9 s, to put 2.2 s, to wash view 2.7 s, 1 tap. The scripted Take in washes 3 and 4 raced that walk, so the 5.8 s may partly be the test; the flickering Take prompt is real.

## Wash 5: Cotton, level 1, Blow Dryer built
| Segment | Seconds | Taps | Idle over 1 s |
|---|---|---|---|
| Take to arms | 0.13 | 1 | no |
| Carry to tub and wash view | 1.8 | 0 | no |
| Scrub start: "Hidden mark!" pop and big pink heart over the face | n/a | 0 | no |
| Scrub, foam, brush (hook) | n/a | drags | shake 1.5 |
| Dryer | none (see Big finding) | 0 | n/a |
| Photo tap to recap | 3.4 (hitches 247 and 270 ms) | 1 tap | yes |
| After recap: toast "New Index stamp: Cotton's hidden heart" | | | |

## Rough human time per wash
- Level 1 or 2: scrub about 12 s, foam 4 to 5 s, brush 4 to 5 s (WashPace target, not hand measured), bow 2.5 s, photo 1 s, plus about 8 s of game waits (2.7 s Next cat to wash, 1.5 s shake, about 1 s after the bow, 3.1 s photo to recap). About 35 s.
- Level 3 adds claws and a second 1.5 s shake: about 42 s.
- Level 4 Epic adds the perfume (2.1 s hold plus about 1.8 s wait): about 46 s.

## Camera jumps and pops
- Every cut into the wash view: camera jumps 9.4 to 13.9 studs and turns 103 to 104 degrees in one frame, with a 145 to 155 ms hitch (all 5 washes).
- Every photo tap: a 247 to 279 ms hitch (two in a row in wash 5).
- After the photo: camera cuts back to the player, 8.5 to 8.8 studs in one frame.
- Cards that open by themselves: "Buy the Bubble Soap" after Next cat (wash 4); "A gift for you! A free pet is waiting. Take a look!" at join.

## Words a 6 year old could not follow from the picture alone
- Step titles are long sentences ("Drag the bow to the yellow outline", "Foam up the cat", "Scrub the mud", "Trim the claws", "Spritz the perfume", "Take the photo"), and the bottom hints repeat them in other words.
- Perfume step: no hand or words hint at all, only the arrow ring; "Spritz" is a hard word.
- Hints wait 3.0 to 3.8 s; a new child gets no help in that time.
- Recap: "Washed and dried" (no drying), "Picked early", "Happy owner tip", "Big Tips Day", "Extra dirty", "Earned 2/5". The name shows "LilacCloud" with no space (CatRules.displayName not used there).
- Pops "x19", "x8", "x6", "Nearly there!", "Hidden mark!" land on the cat during the wash.
- Toasts "A special visitor brought Phoenix! Only you can wash them", "New Index stamp: Cotton's hidden heart", "2 quests done! +100 coins".

## Console
- `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` 3 times at every Play start. The id is not in the repo source (likely Studio or the avatar); worth one check.
- MemoryStoreService and DataStore notices: local place only, expected.
- No game errors during the 5 washes.

## Friction, worst first
1. Take can stall about 6 s (wash 4): the Take prompt flickered 4 times after a line shift. May be partly the test racing the auto walk; check with Next cat alone after a line shift.
2. Waiting cats leave during a slow wash: a child-speed scrub in wash 1 (about 2 min of tries) let all 3 waiting cats leave. Heart bars against a child's speed need a look.
3. 3.1 to 3.4 s dead time after every photo tap (1.5 s flash and print, 1.6 s plain HUD before the recap), plus a 250 ms hitch on every tap.
4. The Blow Dryer cannot be built in the dev switch state; the recap still says "dried".
5. A purchase guide card opens by itself right after Next cat ("Buy the Bubble Soap"): clashes with "no menu opens by itself" and no dark patterns.
6. About 1.5 s shake lock after scrub and after claws, 2 to 3 times a wash: the next step's name shows but the bar does not answer.
7. No hint for the perfume step for 9.5 s and more; other hints wait 3 to 3.8 s.
8. Camera hard cut and 150 ms hitch on every entry to the wash view.
9. Recap words: "dried", "Picked early", "Earned 2/5", "LilacCloud".
10. Pop words over the cat at scrub start hide the cat for a moment.

## Quests and window tabs at iPhone 14 size (same run)
- Quests first tap: no drop or move on screen. Tab changes log the card 15 px lower for one 8 ms layout frame, never drawn (60 fps clip shows nothing). Build, Settings and Pets body tabs: 0 px.
- Build and Supplies, Settings and Profile, Pets and Looks are separate windows: each switch replays the 0.25 s open grow (Build 595 to 700 wide). The Build Tub tab's last row is cut off at the bottom edge.
- Inside Looks, each sub-tab tap logs the card 91 px higher for one layout frame (5 of 5), not drawn.
- Pictures on the PC under `Downloads\roblox\qa\2026-12-15\quests-tab\`.
