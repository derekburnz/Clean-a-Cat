# Live bug hunt checklist (2026-12-20)

For Derek's own play on live before ads (issue 3699). Every fix behind a switch that reached live from version 96 (2026-12-17) to version 100 (2026-12-20), from main 8df3043 (live 95) to a52b60d. Each line: what to do, what right looks like, the switches it checks. **New** marks a fix new in live 100 today. "After the next push" items (firstLoud, hotelLife) are on main but not yet on live.

How to report: a screenshot and the check number, in the coordinator chat. If something looks wrong the switch name lets a thread turn it off in a minute.

Private page with tick boxes (Derek only): https://claude.ai/artifact/XXi9JvFh9a6RgTmcaxyAGD

## New player (use an alt account) (Phone)

1. [ ] **Start a brand new save and play the opening.** The "Bring the cat to the tub" card does not pop up on top of the finger guide. _(oneGuide)_
2. [ ] **Pick up your first town gift.** It is a crate or a pet, and its card says "First gift: a crate or better". _(giftFirst)_
3. [ ] **After the next push: scrub Suds, then look at your first goal.** **New** Suds' mud comes off in a few swipes. The first goal is "Wash 4 cats" and starts at 1 / 4. _(firstLoud)_

## Join the game (Phone)

4. [ ] **Join on your phone.** The loading screen stays up until your coins and buttons are there. Skip is small, white and pink. A tip line sits under it. _(saveWait, skipClean, loadingTips)_
5. [ ] **Leave for a few minutes, then join again.** "+N while away" shows as its own pill at the top middle. _(awayTop)_

## Counter and Take (Phone)

6. [ ] **Walk up to the counter. Take 5 cats in a row.** **New** Take shows just under the front cat and only when you are a few steps away. The finger points at the same cat as the Take button. _(takeButton, takeNear, takeClose, takeOne, takeOnSit)_
7. [ ] **Look at the waiting cats from the far end of the spa.** Big face bubbles over every waiting cat. No sleep Z's floating beside a cat in a moving crate. _(tagAlways, tagBig, sleepStill, washLabelsLate)_
8. [ ] **Watch the owners in the chairs and your helpers.** Each owner does their own thing (phone, nap, music). Helpers hand cats over. A helper's pet stands at its side. _(waitIdles, helperHandOver, petBeside)_
9. [ ] **Wait for a special visitor.** A star over it and a first time red mark, no pop-up. _(starOnly)_

## Wash a cat (Phone, PC)

10. [ ] **Wash one cat on your phone, then one on PC.** Steps show only in the small list on the left with pictures and ticks. Done steps fade out. No step word at the top. No word looks doubled. _(oneList, phoneList, listTrim, listStays, inkCover, stepLineRow)_
11. [ ] **Leave a step alone for 2 seconds.** A show-how tip pops up for that step. _(everyTip)_
12. [ ] **Scrub, foam and rinse.** Only the spot you rub gets clean. Foam covers the whole cat but not the face. The rinse bar moves as soon as water hits. _(scrubSpot, foamWrap, rinseNow)_
13. [ ] **Clip the claws.** Every claw shows and looks like a real nail. The next one is yellow. One tap clips one claw. The clipper stays under the next claw. _(clawPick, clawNails, clawTap, clawWater, clipStay)_
14. [ ] **Blow dry, spray perfume, put on the bow.** Drying is a hold of about 3 seconds and the fur dries as the bar fills. Perfume follows your finger and sprays only near the cat. The bow has an outline and an arrow. _(dryHold, drySlow, perfumeNear, bowShow, bowRim)_
15. [ ] **Take the photo.** Tap the camera. A big photo pops out, then shrinks away. The cat stays in the tub until the card shows. _(photoTap, bigPrint, printGone, photoStay, washFinal)_
16. [ ] **Wash about 10 cats.** **New** No heart pops up on a cat's face. About 1 wash in 5 shows "Hidden mark!" once, on the cat's side. _(heartGone, markPop, fussyCalm)_
17. [ ] **Tap Give up (bottom left) once.** The wash stops and the cat goes back to its owner. _(giveUp)_

## After the wash (Phone)

18. [ ] **Look at the reward card.** It sits in the middle. Coin boxes are all one size. The green button says Claim! _(recapMiddle, recapTidy, recapEven, recapClaim, recapPickWide)_
19. [ ] **Tap a waiting cat's face on the card.** You walk over and pick that cat up, then stop. _(pickHold, walkSteady)_
20. [ ] **Finish a goal.** It claims itself and coins fly up to your balance. The goal card lines up with the coin pill. The bells chip waits until the card closes. _(goalAutoClaim, goalCardFill, goalEdge, bellWait)_

## Build (Phone, PC)

21. [ ] **Finish a build, then a Spa Level up.** A blue ghost shows where it goes. A short scene of the builder with pieces falling in. A tap skips. The Spa Level up shows the outside of the spa. _(buildScene, spaLevelScene, builderKit, bigBuild)_
22. [ ] **Open Build.** The top reads "1/3 built" and says Level, not Tier. A ready build has a green Finish button. _(tierClear, rowFinish, readyArrow, goStarted)_
23. [ ] **Press Go on a wash goal and pick any cat.** The arrow jumps to the tub. _(goTub)_
24. [ ] **Open Build > Upgrades and Hotel rooms. Level up a helper.** Tool levels show their new prices. Hotel Room 3 says "Needs Cat Hotel". No pop-up when a helper levels up. _(toolRows, lockWhy, levelQuiet)_

## Town (Phone, PC)

25. [ ] **Walk out of the spa into town and back.** **New** The sky changes slowly, over about 10 seconds. _(skySlow)_
26. [ ] **Walk past spas nobody owns.** Shut glass doors and a small Empty sign. _(emptyDoors)_
27. [ ] **Step on each stand's ring.** **New** Rings sit in front of each stand, not on the tan road. Each one opens its window, even with a cat waiting at your counter. _(ringFront, ringBack, ringDoorCat, standsAside)_
28. [ ] **Read the Ideas Board, then walk away.** **New** Three big rows with dates. The window closes when you walk off. _(boardRead, boardLeave)_
29. [ ] **Pick up town gifts.** **New** No gift sits next to a stand. Gifts open at once and the prize pops with stars. The red "!" shows only outside the spa. _(giftClear, giftNoWait, giftReveal, softMarks, doorMarks)_
30. [ ] **Look at the leaderboards.** The left board says Top Players. Your row stays neat. _(playBoard, boardTidy)_
31. [ ] **Walk up to the free pet stand.** **New** A big gift crate with pets popping out. The ring opens two big cards. _(freePetStand, freePetCard, freePetOpen)_
32. [ ] **Visit the Travelling Stall.** **New** Stock counts, a 5 minute countdown, chances shown for crates and the Decor Crate. _(stallStock, decorCrates)_

## Hotel (PC)

33. [ ] **Walk into the hotel lobby. Send a crew, then collect it.** **New** An Expeditions desk with a sign, a glowing ring and a red "!" when a crew is back. Best crew, Collect and Send again all work. _(expeditionDesk, expeditionBoard, hotelExpeditions)_
34. [ ] **Look at the hotel and back wall from outside, with a wall look on.** **New** Hotel walls match the spa. No mint patch on the back wall. _(hotelLooks, wallFill)_
35. [ ] **After the next push: watch the hotel play room.** **New** Guests walk on their legs and each does something different (cat tree, bed, bowl, tunnel). _(hotelLife)_

## Menus (Phone, PC)

36. [ ] **Open the round present in the top row.** **New** One Rewards window with Play gifts, Daily and Advent tabs. Red "!" when something is ready. Tabs fill the window with no blank space. _(rewardsOne, giftTop, tabFill, giftsTomorrow)_
37. [ ] **Open the Daily tab.** Big cards, Claim on the Today card, a small white "%" badge. _(checkinBig, checkinNoSkip, oddsSoft)_
38. [ ] **Open Advent and tap a door.** **New** Big, varied doors. The door opens at once. The prize stays hidden until opened. _(adventLook, adventSnappy, adventHidden, adventOldest)_
39. [ ] **Open every window and switch its tabs.** **New** Title in the middle with a picture each side. No big empty space. Tabs fade softly and the window does not jump or resize. _(menuFrame, roomFill, windowSteady, tabFade, tabFrame, tabFrameFirst, phoneFill, roomEdge, looksFill)_
40. [ ] **Open Pets and Crates right after joining.** **New** All pictures are already there, nothing pops in. _(windowPreload, shelfReady)_
41. [ ] **Open Quests.** **New** Soft pink rows with framed pictures. In Awards, Claim all sits in the middle with its red count on screen. _(questRows, questTint, leakQuests, claimAllMiddle)_
42. [ ] **Open the Shop.** **New** No Boosts or Crates tabs; boosts are on Passes. Things you can't afford are clear red. _(shopTrim, shopCards, shortRed, passGrid, passInfo, passSales)_
43. [ ] **Open the CatPass 3 times.** **New** It opens at once every time. _(passKeep, passOpenSmooth, passOpenFast, passBanner)_
44. [ ] **Open the Index and tap a card.** **New** Rarity list on the side, a card pops out with its chance. Claim all sits at the top right. _(indexLegend, legendPolish, indexQuick, claimAllTop, indexClaimSeen)_
45. [ ] **Open Pets.** **New** Big circles with the whole pet inside. Fuse all works. Epic circles are lilac, not pink. _(petFit, fuseAll, epicLilac, petsQuick, equipBestBatch)_
46. [ ] **Open Looks.** **New** Each tile says what a tap does (Wear, Use). All and Mine chips work. _(looksEasy)_
47. [ ] **Open a Snow Globe.** **New** The globe shakes and bursts, each item shows big, with sounds. The event windows say what each thing is. _(globeOpen, globeChime, eventClear)_
48. [ ] **Open Settings on your phone.** No row is cut off at the sides. _(settingsEdges)_
49. [ ] **Look at the top bar and the left buttons.** Invite is a two person circle. Pets is in the left menu. No button sits on top of the thumbstick. _(inviteTop, petsLeft, starterTile, thumbClear, coinOfferTile)_
50. [ ] **Start a buy, then back out. Open a pet you get.** The confirm shows a white tick and "Buy?" on green. "Nice!" is white, not green on green. _(sureClean, inkEvery)_
51. [ ] **Open the Roblox menu (top left).** Big cards for leaving show beside Roblox's buttons. _(leaveSell)_

## Controller (Controller)

52. [ ] **Wash a cat with a controller.** The left stick moves a wash hand, the trigger holds the tool. Words say Press, not Tap. _(padWash, padGuides, deviceWords)_
53. [ ] **Open windows with the controller.** **New** The X shows the B button. LB and RB step through tabs. The gold ring never goes missing. _(padWindow, padKeep, padMenu, padRoom)_
54. [ ] **Press A on the side ad.** It opens the window first. No buy pop-up from one press. _(padAdSafe)_

## Not on this list

Left off on purpose: owner-only tools (ownerMode, ownerSpectate), notifications that wait on their message text (eventAsk, eventNotify, expeditionNotify), the pre-roll ad hold (adHold, needs Studio's ad emulator), behind-the-scenes layout fixes the screen checks already cover (groupRoom, tallTuck, tabRoom), and small number or order tweaks you would not see in one session (goalPace, goalVariety, goalLevelWord, dirtyGoal, legendLess, spaTiersFree, catPassFast, hotelGroupSkip, backClear, bellIntro, cameraThruDay, helperModelFaces, warmGreys).
