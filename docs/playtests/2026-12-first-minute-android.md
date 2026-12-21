# First minute pass: small Android phone, sound off (issue 3685)

Studio stand-in for the "Jimmy test" (Masty notes points 6, 10, 12): a fresh save played as a new kid would, using only what the screen shows, with all game sound muted. Derek's own phone run (issue step 1) is still to come; this pass covers what Studio can show and the code check of step 4.

## Setup
| | |
|---|---|
| Build | main `32b49ca` (rojo build, local scratch place, never saved) |
| Device | Studio device simulator `samsung_galaxy_a06` (Android, view 705 x 338, the smallest Android preset) |
| Switches | as dev: every off-by-default switch on, except the lines in `tools/opencloud/dev-switch-hold.txt` and `split*` |
| Save | fresh (local place, no DataStore, no seeds) |
| Sound | muted: every Sound and SoundGroup volume held at 0 on the client |
| Input | mouse taps arrive as touch; E stands in for a tap on a world prompt pill (pill taps do not register in Studio); walks with the qaWalk helper; wash steps 1 and 2 finished with the `CleanACat_TestStep` hook; the photo and "Open the spa!" were real taps |
| Name | sign and head tag patched to "Tester Mia" |

Times are the game clock. Tool calls add idle seconds between actions (about 2 to 4 times a real kid's pace), so read the order and the gaps, not the totals.

## Timeline
| Game s | On screen | Kid action | Clear what to do? | Picture |
|---|---|---|---|---|
| 9 | Spawn by the street, box on the ground beside the player, words "Open the box", bobbing arrow and "!" over the box | walk to the box | yes: the box is in view with an arrow | `01-t009-open-the-box.jpg` |
| 55 | at the box, "Open!" pill | tap Open | yes | `02-t055-at-box.jpg` |
| 80 | kitten in the open box, "Pick him up" | tap Pick up | yes | `03-t080-pick-him-up.jpg` |
| 90 | carrying the kitten, "Take him to the tub", a yellow floor trail starting at the bottom left | ? | **now what?** The tub is 46 studs behind the camera (139 degrees off the view); only the near end of the trail shows | `04-t090-take-him-to-the-tub.jpg` |
| 105 | wash view: step list Scrub / Brush / Photo, bar, yellow arrow and ring on the cat | scrub | yes: picture list plus an arrow on the cat | `05-t105-wash-scrub.jpg` |
| 124 | Brush highlighted, arrow on the cat | brush | yes | `06-t124-wash-brush.jpg` |
| 150 | Photo highlighted, arrow on the camera | tap the camera | yes | `07-t150-wash-photo.jpg` |
| 165 | "Meet Suds!" recap, 5 stars, green "Open the spa!", red X; "Quick Wash 10m left" at the top | tap Open the spa | yes (green button) | `08-t165-meet-suds-recap.jpg` |
| 180 | spa: Shop, Upgrade, Index, Pets, 5 Robux, Starter buttons, goal card "Wash 4 cats 1/4 Go", three top icons (one with a red "!"), Quick Wash timer, words "Take the cat", a hand on the thumbstick | ? | **now what?** The counter cat is 19 studs behind the camera, off screen. No arrow or trail points at it (none in the workspace); only the words and the thumbstick hand | `09-t180-spa-open-take-the-cat.jpg` |
| 207 | the same, nothing new after 25 s | | still unclear | `10-t207-take-the-cat-counter-off-screen.jpg` |
| 222 | holding the customer's cat at the counter, "Put the cat in the tub", yellow arrow at the screen's lower right | walk to the tub | yes: an edge arrow points the way | `11-t222-put-the-cat-in-the-tub.jpg` |

## "Now what?" seconds
1. **About 90 s, "Take him to the tub".** The camera still faces the box and the street; the tub is behind it. The floor trail starts at the player's feet and runs off the bottom left, so a kid sees a stripe, not a goal.
2. **About 180 to 207 s, "Take the cat".** The first customer's cat is at the counter behind the camera. No world arrow or trail; the hint is words plus a hand on the thumbstick (move), which does not say where. In the next step ("Put the cat in the tub") an edge arrow does show the way, so the guide exists for that step but not this one.
3. **180 s, the spa opens all at once.** Six side buttons, a goal card, three top icons and a timer appear in the same second the kid is asked to find a cat. On the A06 the button row covers the top left third of the screen.

## Sound-only hints (step 4)
Code check of every `Audio.play` in `src/client` against the moment it fires. No arrow, ShowHow hand, card, menu unlock, timer or reminder in the first session relies on sound; most hint sounds are behind switches that are off by default anyway (`sudsVoice`, `sfxPass`, `uiSounds`, `buySound`, `tapSound`, `globeChime`).

| Cue | Fired at | Moment | Picture or motion | Verdict |
|---|---|---|---|---|
| sudsMeow (voice) | `Audio/SudsVoice.luau:30` | Suds bubble shows | bubble text plus popIn, `UI/SudsBubble.luau:390` | paired |
| boxRustle, meow | `Effects/OpeningScene.luau:814/816` | box waits to be opened | box rocks, bobbing arrow, Open pill | paired |
| truckHonk | `Effects/OpeningScene.luau:690` | truck arrives | the truck driving in | paired |
| stepChime | `Controllers/AudioController.luau:165` | wash step done | foam clears; shake only with `washMeter`, cheer only with WashPops; the step list moves on | paired in dev (thin with those switches off) |
| revealChime | `Controllers/AudioController.luau:105` | cat fully clean | shake and sparkle, `EffectsController:549` | paired |
| visitorChime | `Controllers/AudioController.luau:179`, `Effects/JoArrive.luau:165` | special visitor, first helper Jo | glow, sparkle, star; Jo's walk-in and burst | paired |
| boxThud, meow | `Effects/CounterCrate.luau:495/597` | crate reaches the counter | crate door and the cat walking out | paired |
| **heartLow** | `Controllers/AudioController.luau:188` (HeartController:50) | waiting cat's heart crosses 0.3 | none at that moment: only the slow grumpy pose and the bar colour | **sound-only** |
| **workerDone** | `Controllers/AudioController.luau:207` (WorkerController:198) | helper finished a cat | HelperPopup only with `helperPopups` and `helperPopFx` on; otherwise the cat just appears seated | **sound-only when those switches are off** |
| catLeave | `Controllers/AudioController.luau:191` | customer walks out | walk-off, `EffectsController:737` | paired |
| notYet | `Audio/BuySounds.luau:52`, `Effects/StepCues.luau:39` | refused ask, wrong tool | toast; tool wiggle | paired |

## Findings
| # | Finding | Suggested fix | Area |
|---|---|---|---|
| 1 | "Take the cat" after "Open the spa!": counter cat off screen behind the camera, no world arrow or trail, only words and a thumbstick hand (`09`, `10`) | show the same edge arrow or floor trail the next step uses ("Put the cat in the tub"), or turn the camera toward the counter when the spa opens | gameplay |
| 2 | "Take him to the tub" in the opening: tub 46 studs behind the camera, only the trail's near end shows (`04`) | turn the camera toward the tub when the kitten is picked up, or add an edge arrow while the tub is off screen | gameplay |
| 3 | The whole HUD (6 side buttons incl. 5 Robux and Starter, goal card, 3 top icons, Quick Wash timer) appears in one second at "Open the spa!", while the kid is being guided to the first customer (`09`) | reveal buttons one by one as the design says; hold the 5 Robux and Starter buttons until after the first customer wash (Masty point 5: no shop or ask in the first minutes) | ui (design to confirm) |
| 4 | World prompt pills are words only ("Open!", "Pick up", "Wash him", "Take", "Put in tub"); a non-reader gets no picture on the pill | add a small icon to each pill (hand, box, tub) | ui |
| 5 | heartLow is the only signal of the moment a waiting cat turns unhappy | a short pulse or icon on the counter card heart when it crosses 0.3 | vfx |
| 6 | workerDone is sound-only when `helperPopups` or `helperPopFx` is off | check dev has both on; if not, a small burst on the pad | vfx |

## Not covered
Real touch (pill taps, scrub and brush drags were replaced by E and the test hook), real phone speed and load time, and a real kid's pace. Derek's phone run (issue step 1) covers these.
