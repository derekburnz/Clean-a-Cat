# Studio queue (Sync-Agent, #1437)

Only checks that need real pixels or a real Studio window. Headless runs (logic, flags, remotes, module output) belong to Gameplay-Engineer, who runs them without me. Studio runs on Derek's laptop only, once he allows control and says retry. Local places have no DataStore, so rejoin, timers and purchases need the dev place with Studio test purchases (never live, no Reset).

## Batch A: dev place (Play, test purchases)
- #1236 dev purchase test: checklist at Growth-Agent/dev-purchase-test-checklist-2026-11-30.md (8 steps).
- #1395 30 minute dev memory check, after PR 1423 has published.
- checkinPlus Day 3 and Day 7 tile text.

## Batch B: local place, screenshots at phone and tablet sizes
- PR 1405: towelRack, groomingRoom, cafeCorner, sunDeck.
- PR 1389: starterStrip.
- #1369: iPhone 7 Starter Pack (needs the fix from Gameplay and Design first).
- #1375: Cat Index show-how hand over the Uncommon tab.
- #1374 parts 2 to 4 and dev icons.

## Batch C: motion and pose stills
- #1322 re-run on Jo after 1366, plus Lou (margin 0.02 to 0.10) and a side-on still of StaffPose "look down".
- #1221 idle pose lick.
- #1390 recheck with the 0.5 s lag recipe after Motion-FX's CustomerMotion fix.

## How to add a check
Message Sync-Agent with: issue or PR number, what to look at, the pass rule, and why it cannot run headless. I fold it into the matching batch so one Studio session covers many checks.

## Batch D: Review-QA sweep 1588 (PC, dev, every dev switch on, phone and small phone)
1. Pictures for kids: every window and the HUD; list any button, reward, bonus or step with no picture or a blank image.
2. Motion once each, note pieces coming apart, sliding, snapping or hovering: customers in, waiting, leaving (again after 1579); idle cats stretch, loaf, sleep Z's; crate trot; helper fetch and wash; carried cat size.
3. First minute from a fresh save: one thing at a time, a pointer to it, nothing opening by itself.
4. Wash steps: claws, bow and foam easy to see; nothing left over from the last wash.
5. 1375 item 1 (Cat Index show-how over the Uncommon tab).
Pass rule: playtest-report section 7. Findings go to Review-QA.

## Next run add-on (after the 1579 flatCustomers phone check): 1605 wash view, for Motion-FX
In a dev tub wash, name the instances.
(3) Foam column over the face: parts under the tub's _Foam model (TubLife), or scrub puffs ScrubController puts on the cat (CleanACat_Fx* or foam shapes)? Give names, parents and positions against the cat's head.
(4) Bubbles at chest height in front of the player: are they the tub's _Bubbles parts? Give the height above the water top, the distance from the tub middle, and whether bubbleSides is on.
Does each still happen with tubLife off? Post on 1605 and tell Motion-FX.

## Waiting: introFollow (PR 1629, issue 1572), once on dev
New save with introFollow on. The camera rides with the truck, turns to the box, ends on an angle showing the box and the character, holds about 1 s, then hands the camera back. Check:
- the first and last camera spots clip no wall or tree
- no guide arrow or control prompt appears before the camera is back
- a tap during the ride hands the camera back at once
Comment on 1572 and tell Motion-FX.

## Owed: fresh-save introFollow run (1572)
Needs a fresh save (a local test server, which needs Studio screen control while Derek is at the PC). Tell Motion-FX only if the arrow or "Open!" pill looks wrong in the last held angle.
Also owed: a figureWatch session in the published dev game (Roblox client, 3 minutes at the spa door). This waits on Derek's next dev play.

## Queued 2026-12-04 (PC offline since ~06:50Z)
- 1606 scrubReach (Review-QA), existing save, level 1 cat: leg mud clears through water with no extra passes; water see-through only while it remains; next bar opens at 0% not 13%; press beside the cat and slide on.
- 1604 calmStart (PR 1676, Review-QA), NEW save: no Starter button or ad until both 2:45 has passed and the first cat is washed; like ask not straight after a slow first wash; no card opens while walking a cat, only once standing still.
- firstPointer (Gameplay), NEW save: finger on the door cat, then the tub while carrying, then the tip jar with coins, each once; hidden while the floor trail arrow shows.
- introFollow fresh save (1572).
- guideQuest (PR 1678, Gameplay), NEW save: GuideAt 1; three hand washes pay 20 coins with a notice, GuideAt becomes 2; hiring Jo pays 25. No panel yet.
- crateRowFit (PR 1681, main 4d8e2cb6), existing save, device 667x375: every crate chance row shows a coloured gem, the boost and the chance, nothing overlapping.
- figureWatch: tell Gameplay when any published-dev session at a spa door happens.
- 1490 street triangle count on dev (own plot and six plots, worst view), for Model-Agent (2026-12-04).
- 1598 (PR 1683): 667x375, hudTidy+dayEvents with a day event running; More tray Quests/Gifts/Pets each open their own window, not Bow Day; captions don't collide; day line returns when tray closes. After the dev publish carrying 1683.
- 1606 recheck after PR 1686 on dev: read Workspace CleanACat_ScrubTrace before and after; press beside the cat and slide through a face patch in 4-5 moves; should clear or clearly shrink. Send both trace lines to Gameplay.
- 1595: next counter run, log per-frame counter cat positions + CounterSetAt/CounterReadyAt + Body Transparency (hidden real cat vs visible) ~2 min; for any jump >1 stud report arriving vs seated, timing vs those attrs, positions before/after (Motion-FX). Earlier: Sherbet likely the arriving cat, step at t 19 s as Rex arrived.
- 1598: recheck during a live day event (Bow Day card) and the wash title pill at desktop.
- 1490 re-read after PR 1695 (flowers and far trees as blocks) is on dev: same camera spots, own plot and six plots; look at the far trees past the gardens and the garden flower beds from the pavement (Model-Agent).
- Note: the game is landscape-locked (landscapeLock, issue 522); never test portrait.
- ShowHow (1704, Design): next wash, is a yellow up-arrow drawn just below the sponge tile? If not, AbsolutePosition/AbsoluteSize of Finger.Hand and Finger.Tool in the same frame.
- Note (Gameplay, 2026-12-04 19:48Z): openingReplay is OFF in dev but still ON in the Studio store, so Studio Play on Derek's save replays the opening over an open spa (not a real player state). For non-opening checks, set LiveFlag_openingReplay false for the session.
- 1708 checkinTap (Review-QA), after its dev publish: new save (local Rojo build) — several minutes, Check-in never opens by itself; red "!" on the Check in button while a day waits; tap opens and claims. Then the same on Derek's save with a day waiting (dev place, openingReplay off for the session).

## Queued 2026-12-05 (new project; PC not in the device list at 00:30Z)
- Review-QA, dev 60d701e: (1) PR 1713 (1598) at 667x375 with a day event running: "Settings" and "Supplies" each read as two whole words, every tile fits; during a wash the day line sits below the step line and moves back up after. Repeat at desktop size. (2) PR 1730 (1698, 1704): wash on a save where the show-how hint shows (showHand, handPicture on): sponge, brush, smell and claws pictures are real, the hint is a white paw with pink pads. (3) 1581 guide quest panel on an old save: right next quest, no overlap with the tip pill or More tray, no console errors. Post on the issues, ping Review-QA per step.
- Model-Agent, rule 18 upload check: in the published dev game (PR 1730 or later) the four wash tool pictures (ids on 1698) and the paw hint (id on 1704) load as real images. Reply pass or which failed. Same run as Review-QA item 2.
- Review-QA, dev b868b2e (PR 1782; confirm toastUnderTip, pickTipClear, tipTray on in the Studio store), NEW save: (1) notice during "1 / 3 Open the box" sits just below the tip pill and reads in full; (2) More tray hides the pill, every tile and caption visible, pill returns with same words; (3) open box, leave the kitten 2 min: he goes to the tub, no "Pick him up" left; (4) pick up, carry ("Wash him"), set down, each line goes. Post on 1703, ping Review-QA per step.
- Review-QA, dev ae3fc9f (compare Studio store first): steps under "Sync test" in each PR's Review-QA verdict comment. PR 1783 dayTheme (pill top bar middle, tap opens card, hidden in a wash); 1784 buildShow and quickPrint; 1785 hudRoom (667x375, recap card hides Build and More); 1786 bow sizes on Stardust, Rosette, Djinn, Bathtile; 1788 foamBuild. Post on each PR or issue, ping Review-QA per step.
- PC note 2026-12-05 08:05Z: DESKTOP-DFOGFG7 now shows in the device list (Downloads row) but offline.
- PC folder renamed 2026-12-05 (Derek): C:\Users\Derek\Downloads\games is now C:\Users\Derek\Downloads\roblox; game clone at Downloads\roblox\Clean-a-Cat.
- Review-QA, dev: 1792 catPoof (wash to done, poof plays once, no console errors); 1795 claws sit on the paws with no gaps, helper seat centred at the stand and the helper still walks up and reaches the cat; 1796 revealFx (crate reveal plays, odds line still shows before buying); 1794 dayCycle (day and night switch on the timer, day banner once per change). Report console errors with the PR number.

## Queued 2026-12-07
- PC browser read (no Studio): 4 Instagram reels from Derek (DgP6f32vdxA, Df9nIg_SlF6, DfyDmEyBEAO, DfYTnaJFcMP) for token-saving tool ideas. Sent 13:18Z; notes go to library/Growth-Agent/transcripts-2026-12-07/.
- Gameplay's next PR: tip jar at the pickup end in the walk-in room, hotel gift small print, counterSteps, hotelRooms, bigger hotel model (needs Model PR 1969). Still unconfirmed on dev: bowClear on an Epic cat (1958).
