# Final short wash check (issue 3222)

Sync-Agent on Derek's PC, 2026-12-16, with his OK for Studio use. Only the round 6 fixes (issues 3212, 3213, 3214, 3217), after [round 6](2026-12-15-wash-loop-timing-r6.md). Captures stay on the PC under `Downloads\roblox\qa\2026-12-16\wash-final\` (p1 to p3 .mp4 with start times, two logs, `shots\` 01 to 11).

**Verdict: not clean, one item.** The "Bring the cat to the tub" card still opens by itself 4.3 s after "Open the spa!" (target 1 s) and closes itself 2.9 s later. Everything else passes: faces show on the wide recap, 20 of 20 picks and Next cat walks reach the tub, Next cat to Scrub! is 1.46 to 1.55 s, brush fills in 6 strokes, photo to recap is 1.10 to 1.18 s, and 8 of 8 claws snip with a still camera.

**One risk:** if a wash ends under 15 s after the cat goes in, the recap waits on the server (1.4 to 2.4 s). No hand-paced wash hit it.

## Setup
- Build: main 459744e, local scratch place built with Rojo. Never saved or published; dev and live not touched.
- Switches (dev state, read back in Play): recapPickWide, walkSteady, washFinal, takeOnSit, washTrim, popsWait, recapPick, loopQuick, barsNeverStick, clawGlow, recapCalm, handDryer, calmCamera, nextCatCarry, washNoWait, toolAuto, among others.
- Play 1 (old save): 28 washes (Inky, Cotton, Ginger and the special visitor Clockwork); washes 1 to 15 at iPhone 14 (749x388), 16 to 28 at Galaxy A06 (705x338). Play 2 (new save): the opening with Suds, the first customer Cotton (6 reward lines), then a pick.
- Input: real touch through the device simulator. Washes 1 and 2 by hand end to end; on the others scrub to brush finished through the Studio test hook. Bow, photo, recap, picks, Next cat and all walks were real. Logger every 0.1 s; ffmpeg gfxcapture 60 fps.

## Checks
1. **Wide recap faces, a tap takes that cat: PASS.** New save, first customer, 6 lines: one face (Inky) in the card's foot left of Next cat while the front cat was Ginger; the tap took Inky, Scrub! at 1.46 s. The old save wide card showed 2 faces. Shots 05, 06.
2. **Pick a cat of another kind than the front cat: PASS, 10 of 10.** Tap to Scrub!: iPhone 14 1.38, 1.40, 1.22, 1.19, 1.18 s; A06 1.22, 1.20, 1.09, 1.23, 1.22 s. The carried kind matched the face every time.
3. **During a game walk: PASS.** Jump: the walk went on to the tub. Stick: the walk ended the frame the stick left rest. Shop tap: the walk ended. Touch auto jump was off during each walk and back on as it ended.
4. **Hop looks whole: PASS.** At 30 fps: carry, white bubble wipe, then the wash view with one cat seated; the tub stays empty until the wipe. Shots 02, 04, 10, 11.
5. **Next cat to Scrub!: PASS.** iPhone 14 1.50, 1.51, 1.49, 1.50, 1.46 s; A06 1.47, 1.54, 1.52, 1.55, 1.53 s.
6. **Join: FAIL on the second half.** No "Build an upgrade" card at join or anywhere in the old save play. New save: the "Take the cat" finger hint came at 1.75 s, then the "Bring the cat to the tub" card at 4.33 s after "Open the spa!" (round 6: 4.3 s); it closed itself 2.9 s later with no tap.
7. **Brush: PASS.** iPhone 14: a rinse drag held 9.4 s into Brush counted 0%; full on stroke 6 (24, 43, 76, 93%). A06: rinse drag held 5.5 s counted 0%; full on stroke 6 (a swipe at the cat's edge added only 6%).
8. **Photo: PASS, but the print is small.** Snap to recap 1.10 to 1.18 s on all 19 hand-paced washes. Flash at 0.1 s; a card rises out of the camera top from about 0.2 to 1.0 s, about 15x20 px on a 749 px wide screen. Shots 01, 03, 08, 09.
9. **Clip: PASS.** The camera eased in for 0.48 s, then stayed still for the whole step; 8 taps snipped 8 claws, none moved.

## Other findings
1. **Server photo floor:** `SpaRules.MIN_VISIT_SECONDS` (15 s) holds PhotoPaid. Fast scripted washes (10 to 13 s) gave recaps at 1.42 to 2.38 s (the opening Suds wash 2.17 s); with 9 s more before the bow it went back to 1.10 to 1.18 s. A quick child on a clean cat could get near 15 s.
2. The tub guide card opens and shuts by itself while the "Take the cat" hint is already showing.
3. After a walk ended by opening the Shop, "You got a crate!" popped over the Shop 2.6 s later, and "Clockwork left you a crate!" right after it closed. A quick tap on the Shop X did not close it; a longer press did.
4. On a jump walk from far away, the player stood at the counter 1.08 s before the take.
5. Hard words on recaps: "Picked early", "2/5", "5/5 star wash", "Happy owner tip, doubled", "Grand opening gift", "Bow Day", "Common", "New!".

## Console
- `Failed to apply StyleRule property 'CornerRadius' from '>> .RoundedCorner8 ::UICorner': Unable to cast string to UDim` (4 times each play).
- `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (2 and 3 times).
- MemoryStoreService, DataStore and OrderedDataStore notices: local place only, expected.
- No game errors. One 492 ms hitch from the simulator device switch.

## Next
One fix left for a clean loop: the tub guide card should show within 1 s of "Open the spa!" or not open by itself. Worth a look too: the 15 s server floor on the photo, the small print on phones, and the crate pop over an open Shop.
