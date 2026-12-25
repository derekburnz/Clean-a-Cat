# This week's changes checked together, 2026-12-25

Issue 4384. Overnight check Derek asked for on 2026-12-24, done in the cloud with no Studio. Each change since QA round 12 was reviewed alone. This run looks for faults that show only when they run together, and turns each new switch off alone while the rest stay on, because that is how a broken feature is switched off in a hurry. Switch state: live 118's (main `90546232`), read from the repo. Live was not touched.

## Summary

- With every switch as it is in live 118, no fault was found between two features.
- On dev one pair built tonight clashes on phones, `menuTidy` with `slotsFill`: PR 4449 fixes it.
- One switch was unsafe to turn off alone: `goalTouch`. Fixed on dev (issue 4387, PR 4402). **Live 118 still has it.**
- No switch turned off leaves a player stuck, apart from that one.
- Seven others are safe but bring back something odd. They are listed below.

## Before you turn a switch off in live 118

| Switch | What happens | Do this |
|---|---|---|
| `goalTouch` | A finished Main Quest shows a Claim no finger can press, and the server waits for that press. Main Quests stop on phones and tablets | Never while `questTapClaim` is on. Turn `questTapClaim` off first: quests then pay by themselves |
| `shampooEarly`, `shampooGoal`, `visitorGoalGone`, `indexEarly` | The order of the first goals changes under the saved place, so a player in the middle of them skips or repeats one or two | Safe. `crateGoal` stays on while `visitorGoalGone` is on |
| `hotelEarly` | The goal asks for the Cat Hotel before the Third Tub the hotel needs | Safe, odd order |
| `sceneSure` or `sceneReal` | With `finishShow` on, the new tub drops in over the real one and no pill shows | To hide the build finish turn `buildScene` off |
| `buildNow` | The Build window draws itself again every second while a build runs | Safe, slower on a weak phone |
| `arrowClear` | The arrow of the trip lesson lies on other buttons | Safe, old look |
| `oneInvite` | The friends picture sits between the coins and the 2x tag | Safe, old look |

The two goal order faults are left as they are. A fix needs a new saved field and touches the first session, for a case that only comes up when we switch one off.

## What was checked

| Check | How much | Result |
|---|---|---|
| Every goal from the first to the last, each switch off from the start and turned off at each goal | unit simulation | nobody stuck, the two order faults above |
| Each switch off alone, on its own and its neighbours' screens | 148 switches in 41 groups, 261 gate scenes, phone size | only a switch's own checks notice |
| Pairs that share a window, card, arrow, pop up or timer: one off, the other's screens drawn | 90 sets, 903 scene runs, phone size | the last three rows above |
| A Claim waiting on the goal card, each of 18 goal card switches off | gate scene | `goalTouch` only |
| Build finishes, builders, town doors, saved crates with their switches off | `finishcheck`, `buildercheck`, `ringcheck`, `stashcheck` | only each switch's own checks |
| Every controller started with switches off | `joincheck`, 9 groups | no new error |
| The customer line with the helper, bar, Give up, crate and camera switches off | `linecheck`, 6 runs of 358 checks | all pass |
| Windows kept between openings (Build, Snow Globe, Market, booth, Index) | code read | they draw again when a switch that matters turns |
| Server side switches: builds, helpers, Give up, crates, Market, wash plan | code read | each safe to turn off, also in the middle of a wash or build |
| Nine layout switches off at two more sizes (`petRows`, `petStacks`, `petEven`, `slotsClose`, `slotsFill`, `gapTidy`, `crateBeside`, `marketRoom`, `smallFit`) | iPad mini and Galaxy A06 | only their own checks notice; `petRows`, `petStacks`, `petEven` and `slotsFill` are noticed by none |

## The 16 switches added this night, on dev

Built by other overnight checks while this one ran, so nobody had looked at them side by side.

- The six controller switches (`padGiveUp`, `padLetGo`, `padNames`, `padPops`, `padRolls`, `padWordRoom`) share the select, A, B, X and Y buttons. Read together: each holds its buttons at its own priority, and the pop up on top always wins. No clash.
- 65 screens drawn with all of them on: clean. Then eleven of them turned off one at a time: only each switch's own scenes notice (`bigTextHud` and `bigTextMenus` at the large text size, `fillOnce` on a tablet).
- One real clash: `menuTidy` with `slotsFill`. With no pets and a crate held, the new picture in the empty Pets list pushes the third helper's row out of sight on phones. With `menuTidy` off the same scene passes. The full check found the same scene red (`PetsSlotsFillNone`) and PR 4449 fixes it, so no second issue was filed. Live 118 does not have `menuTidy`.
- `crateOneTap` and `slotTrue` (issues 4430, 4429): every Open now goes through the same guard, and a lost answer frees it after 1.5 seconds. The Pets and crate screens drawn with both on: nothing but the clash above.
- `closedAll`, `soundTidy` and `washOwn`: `closedAll` and `washOwn` code read, safe to turn off, also in the middle of a wash. `soundTidy` was not looked at again here.

## Test scenes that pass with their own switch off

50 of the 148 switches have a gate scene that passes either way at phone size, mostly because the scene is a picture for the eye or the fault it guards against shows at another size. 48 more have no gate scene; each of those is named in a unit test or one of the other checks. So a green gate does not prove such a switch still does its job. No scene was added for them: none of them hides a fault found here. A scene was added where one was missing, `ClaimTouch.luau`.

## Not checked

- Real devices and real players: a pair that clashes only by timing on a slow phone.
- Two switches off at the same time.
- `claimClose`, `crateOneLine` and `firstSure` off: code read only. The first two are newer than live 118, the third is off there.
- Sizes other than phone, apart from the ones named above.

## Every switch

Screens: scenes drawn with it off, alone + as a neighbour. "Only its own check notices" is what an off switch should do.

| Switch | Read by | Screens | Off, with the rest on |
|---|---|---|---|
| adventCalm | AdventViewRules | 7 + 0 | only its own check notices |
| anyTwoBuilds | BuildRules | 7 + 0 | nothing else changes |
| arrowClear | ArrowClearRules | 7 + 13 | the trip lesson's arrow lies on other buttons again |
| arrowHold | ArrowHoldRules | 7 + 9 | nothing else changes |
| awardsEarly | AchievementRules | 7 + 0 | nothing else changes |
| barsFaster | HeartRules | 7 + 0 | nothing else changes |
| barsMove | HeartRules | 7 + 0 | nothing else changes |
| bestPoint | EquipPointRules | 2 + 13 | only its own check notices |
| boardsGoalGone | GuideRules | 7 + 0 | nothing else changes |
| boostBack | CoinBoostViewRules | 7 + 16 | only its own check notices |
| boostBeside | BoostBesideRules | 7 + 17 | only its own check notices |
| boostBuyNow | CoinBoostViewRules | 7 + 16 | nothing else changes |
| boostPrice | CoinBoostViewRules | 7 + 16 | nothing else changes |
| boothKeep | EventBoothWindow | 7 + 0 | only its own check notices |
| bowInPictures | BowWornRules | 7 + 4 | only its own check notices |
| brushTurn | WashSidesRules | 7 + 6 | nothing else changes |
| bubblePics | SudsBubble | 7 + 0 | nothing else changes |
| bubbleVeil | BubbleVeil, WashGlide | 7 + 7 | nothing else changes |
| buildKeep | BuildKeepRules | 1 + 15 | only its own check notices |
| buildName | MenuIcons | 7 + 14 | only its own check notices |
| buildNow | BuildNowRules, BuildOneRules | 4 + 14 | the Build window redraws every second while a build runs (slower, looks right) |
| buildOne | BuildOneRules | 4 + 14 | nothing else changes |
| buildTick | BuildWindow | 7 + 13 | nothing else changes |
| builderOne | BuilderRounds | 0 + 0 | only its own check notices |
| builderTwo | BuilderRounds | 0 + 0 | nothing else changes (builder check) |
| cardSooner | PhotoFx, PhotoBeatRules | 7 + 10 | nothing else changes |
| claimClose | DoneCloseRules | 0 + 0 | code read, not run off |
| claimPic | Recap | 7 + 0 | nothing else changes |
| crateBeside | CrateBesideRules | 7 + 11 | nothing else changes |
| crateGoal | CrateGoalRules | 7 + 10 | keep on while visitorGoalGone is on: it takes that goal's place |
| crateOneLine | BubbleController, ToastRules | 0 + 0 | code read, not run off |
| cratePopOnce | ToastRules | 7 + 7 | nothing else changes |
| crewPlay | CrewPlayRules | 0 + 0 | nothing else changes (join and line checks) |
| dailyGoal | CheckinRules, RewardsOneRules | 7 + 0 | only its own check notices |
| dayStart | UI, DayViewRules | 7 + 9 | nothing else changes |
| decorInBuild | BuildTabRules | 7 + 14 | only its own check notices |
| doorOpens | BuildOpen | 0 + 0 | only its own check notices |
| dropClean | BuildScene | 0 + 0 | pieces pop in out of order |
| dryOwn | DryStepRules | 7 + 6 | nothing else changes |
| equipNow | EquipNowRules | 6 + 6 | only its own check notices |
| eventDing | NotifyRules | 3 + 0 | nothing else changes |
| expeditionGuide | ExpeditionDeskRules | 1 + 0 | nothing else changes |
| expeditionPics | ExpeditionBoard | 7 + 0 | nothing else changes |
| feedbackPics | FeedbackCard | 7 + 0 | only its own check notices |
| feedbackSendPics | FeedbackCard, Settings | 7 + 0 | nothing else changes |
| finishEvery | BuildScene | 0 + 0 | the old single glow on later builds |
| finishShow | BuildScene | 0 + 0 | a new save's finished builds show nothing |
| firstSure | ExpeditionRules | 0 + 0 | code read, not run off |
| firstTwo | FirstLoudRules | 7 + 0 | only its own check notices |
| freePetSign | FreePetSignRules, TownPropRules | 7 + 0 | nothing else changes |
| freePetWait | FreePetSignRules | 2 + 0 | nothing else changes |
| furRipple | EffectsController, FurRipple | 7 + 9 | nothing else changes |
| fuseAllClear | FuseAllViewRules | 2 + 11 | only its own check notices |
| fuseCheer | FuseCheerRules | 7 + 11 | only its own check notices |
| fuseGoalGone | GuideRules | 7 + 0 | nothing else changes |
| fuseSlots | FuseSlotRules | 7 + 13 | nothing else changes |
| gapTidy | GapTidyRules | 7 + 0 | nothing else changes |
| ghostGone | BuildScene | 0 + 0 | only its own check notices |
| giftAllPic | PlayGiftBoard | 7 + 0 | nothing else changes |
| giftOnce | GiftOnceRules | 7 + 9 | nothing else changes |
| giftTick | GiftRevealRules | 7 + 6 | only its own check notices |
| giveUpClear | CarryController, GiveUpClearRules | 7 + 10 | nothing else changes |
| giveUpSure | GiveUpRules | 7 + 6 | nothing else changes |
| globeKeep | GachaWindow | 7 + 0 | only its own check notices |
| goAfford | GoAffordRules | 7 + 10 | only its own check notices |
| goGone | GoGoneRules | 5 + 11 | nothing else changes |
| goRealCat | GoCatRules | 7 + 11 | nothing else changes |
| goalFunnel | GoalFunnelRules | 0 + 0 | nothing else changes (join and line checks) |
| goalSnug | QuestTracker | 7 + 15 | only its own check notices |
| goalTouch | QuestTracker | 7 + 15 | UNSAFE in live 118 while questTapClaim is on, fixed on dev (4387) |
| helperPetTwo | HelperViewRules | 7 + 0 | only its own check notices |
| helperPics | HelpersWindow | 7 + 0 | nothing else changes |
| helperReach | HelperReachRules | 0 + 0 | nothing else changes (join and line checks) |
| homeDoorCat | TownMapRules | 7 + 0 | only its own check notices |
| hotelEarly | BuildWindowController, BuildLineRules | 7 + 14 | safe, but the hotel goal comes before the Third Tub it needs |
| hotelQuick | BuildWindowController, BuildRules | 7 + 16 | nothing else changes |
| hotelSkipPics | HotelSkipCard | 3 + 0 | nothing else changes |
| hudReady | PreloadRules | 0 + 16 | nothing else changes (join and line checks) |
| indexDoneGone | IndexTabs | 7 + 3 | nothing else changes |
| indexEarly | GuideRules, IndexMilestones | 7 + 5 | as shampooEarly |
| indexKeep | IndexKeepRules | 7 + 4 | only its own check notices |
| indexNoGoals | IndexTabs | 7 + 4 | nothing else changes |
| indexPlainBar | IndexTabs | 7 + 4 | nothing else changes |
| infoClosePic | ShopWindow | 7 + 0 | nothing else changes |
| introAfterRecap | BellIntroRules | 2 + 0 | only its own check notices |
| introNoWash | BellIntroRules | 2 + 0 | only its own check notices |
| joinFast | HudStagedRules, JoinTimeRules, LoadingScreenRules | 7 + 16 | only its own check notices |
| levelSnappy | HelperViewRules | 7 + 0 | only its own check notices |
| looksBare | CosmeticsViewRules | 7 + 0 | nothing else changes |
| looksOwned | CosmeticsViewRules | 7 + 0 | nothing else changes |
| mainQuest | MainQuestRules | 7 + 15 | only its own check notices |
| marketFree | TownStallRules | 7 + 0 | nothing else changes |
| marketKeep | StallCard | 7 + 0 | only its own check notices |
| marketRoom | StallCard | 7 + 0 | nothing else changes |
| matStay | CounterRules | 7 + 0 | nothing else changes |
| mudSure | MudGoalRules | 5 + 0 | nothing else changes |
| muddyGoalGone | GuideRules | 7 + 0 | nothing else changes |
| newsGoalGone | GuideRules | 7 + 0 | nothing else changes |
| oneCrate | WaitCarrierRules | 0 + 0 | nothing else changes (join and line checks) |
| oneInvite | FriendViewRules | 0 + 17 | the friends picture sits between the coins and the 2x tag again |
| openRoom | CrateShelf | 7 + 11 | nothing else changes |
| packPreview | PackPreviewRules | 3 + 0 | only its own check notices |
| padClear | PadKey, PadMenu | 7 + 0 | nothing else changes |
| passAllPic | CatPassWindow | 7 + 0 | nothing else changes |
| passQuiet | CatPassRules | 7 + 9 | nothing else changes |
| petEven | PetEvenRules | 7 + 11 | nothing else changes |
| petRows | PetRowsRules | 7 + 11 | nothing else changes |
| petStacks | PetRowsRules | 7 + 11 | nothing else changes |
| petTileClear | CrateViewRules | 7 + 13 | nothing else changes |
| petTrim | PerkRules | 7 + 11 | nothing else changes |
| photoOneArrow | EveryTipRules | 7 + 9 | only its own check notices |
| popRight | ToastRules | 7 + 6 | only its own check notices |
| printBack | PhotoFx, PhotoBeatRules | 7 + 10 | nothing else changes |
| profileTabPics | ProfileCard | 7 + 0 | nothing else changes |
| questClaimOne | ClaimAllRules | 7 + 9 | nothing else changes |
| questTabPics | QuestBook | 7 + 0 | only its own check notices |
| questTapClaim | QuestClaimRules | 7 + 29 | safe: turn this one off first if a quest Claim misbehaves |
| redeemPic | CodesPage | 7 + 0 | only its own check notices |
| rightWords | TierClearRules | 7 + 14 | only its own check notices |
| rollNow | GachaWindow | 7 + 0 | only its own check notices |
| roofSplit | RoofLookRules | 1 + 0 | nothing else changes |
| sceneEach | BuildScene | 0 + 0 | only its own check notices |
| sceneReal | BuildScene | 0 + 0 | as sceneSure |
| sceneSure | BuildScene, SceneView | 0 + 0 | with finishShow on the tub drops in over the real one, with no pill |
| shampooEarly | ShampooGoalRules | 6 + 10 | safe, but the order of the first goals changes under a player in the middle of them |
| shampooGoal | ShampooGoalRules | 6 + 0 | as shampooEarly |
| shelfPages | ShelfPageRules | 7 + 10 | only its own check notices |
| shelfWhole | CrateShelf | 7 + 11 | nothing else changes |
| shortEvery | ToastCard, Window, ShortLookRules | 7 + 15 | nothing else changes |
| showMePic | SudsBubble | 7 + 0 | only its own check notices |
| signClear | StationTitleViewRules | 1 + 0 | nothing else changes |
| skipNow | LoadingScreenRules, PreloadRules | 7 + 17 | only its own check notices |
| slotsClose | PetEvenRules | 7 + 11 | nothing else changes |
| slotsFill | PetsWindow | 7 + 10 | nothing else changes |
| smallFit | SmallFitRules | 7 + 0 | nothing else changes |
| spaClearCard | TownMapRules | 7 + 17 | only its own check notices |
| spaQuick | BuildWindowController, BuildRules | 7 + 16 | nothing else changes |
| spaSide | BuildSideRules | 2 + 14 | nothing else changes |
| sprayFirst | SprayFirstRules | 7 + 5 | nothing else changes |
| stampQuiet | IndexRules | 7 + 9 | nothing else changes |
| starterBuyNow | StarterViewRules | 7 + 0 | nothing else changes |
| starterInPasses | StoreTabRules | 7 + 0 | nothing else changes |
| starterPlain | StarterViewRules | 7 + 17 | nothing else changes |
| stashBack | AssetStashRules | 0 + 0 | only its own check notices |
| stashMore | AssetStashRules | 0 + 0 | only its own check notices |
| strikeClear | ShopWindow | 7 + 0 | nothing else changes |
| sudsHop | WashScreenRules | 7 + 7 | nothing else changes |
| supplyCountByUse | SupplyViewRules | 7 + 14 | nothing else changes |
| supplyPics | SupplyWindow | 7 + 13 | nothing else changes |
| tabPics | IndexTabs | 7 + 4 | nothing else changes |
| tabWords | MenuFrame, WindowTabs | 7 + 6 | nothing else changes |
| tagInside | RarityMarkRules | 7 + 0 | nothing else changes |
| tagLevel | CounterCardRules | 0 + 0 | nothing else changes (join and line checks) |
| takeSat | TakeSatRules | 7 + 15 | nothing else changes |
| tapArrow | TapArrow | 2 + 8 | only its own check notices |
| tapOutBack | WindowBackRules | 7 + 0 | only its own check notices |
| teleportSpa | TownMapRules | 7 + 17 | nothing else changes |
| titleStay | StationTitleViewRules | 1 + 0 | nothing else changes |
| toastPlain | ToastCard | 7 + 7 | only its own check notices |
| toolSteep | BowRules, ToolRules | 7 + 0 | nothing else changes |
| toolsMaxed | ToolRules | 7 + 14 | only its own check notices |
| treatsSnappy | TreatsBoardRules | 0 + 0 | nothing else changes (join and line checks) |
| treeAside | PassWearRules | 7 + 0 | nothing else changes |
| tripTeach | TripTeachRules | 2 + 13 | nothing else changes |
| tripleWait | Passes | 7 + 19 | nothing else changes |
| turnSure | TurnSureRules | 7 + 6 | nothing else changes |
| viewSteady | SteadyView | 7 + 6 | only its own check notices |
| visitorGoalGone | CrateGoalRules, ShampooGoalRules | 7 + 0 | as shampooEarly |
| visitorPopOnce | ToastRules | 7 + 7 | nothing else changes |
| wallpaperOn | PassWearRules | 7 + 0 | nothing else changes |
| washMusic | WashMusic | 0 + 0 | nothing else changes (join and line checks) |
| washTidy | ScrubController, StepList, HUD | 7 + 10 | nothing else changes |
| zoomNear | CameraZoomController | 0 + 0 | nothing else changes (join and line checks) |
