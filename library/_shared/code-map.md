# Code map: feature to real files

Paths are under `games/clean-a-cat/src/` (client/, server/, shared/). Grepped from the code on 2026-12-08. The triager (Sync-Agent) lists issue files from this map and greps to confirm. **A task thread that finds an issue's files were wrong fixes the matching line here in its PR.** Search a name with `grep -rln <Name> games/clean-a-cat/src`.

**New features (since issue 2246): one file each in `code-map/`**, named after the feature, holding its one line in the shape below; never append here (GitHub's merge ignores `merge=union`, so two appends re-broke armed PRs). Fixing a wrong line here stays fine. Read the map as this file plus that folder: `grep -rn <Name> library/_shared/code-map.md library/_shared/code-map/`.

## The visit and the wash
- A cat's visit (scrub the mud, brush, bow, photo) on the client: `client/Controllers/ScrubController.luau`; its rules `shared/ScrubRules.luau`, `shared/SpaRules.luau`; the server checks and pays in `server/Services/SpaService.luau`. Switch `scrubPrototype`.
- The hand wash minigame screen, its steps and the fill bar: `client/Controllers/WashScreenController.luau`, `shared/WashScreenRules.luau`, `shared/WashMeter.luau`, `client/UI/HUD/WashMeter.luau`, `shared/WashPace.luau`, `shared/WashDraft.luau`, `shared/WashSidesRules.luau`, `shared/StepWords.luau` (the step line's words).
- Wash close-up view and camera: `client/Spa/WashView.luau`, `client/Effects/WashCamera.luau`, `client/Spa/WashQuiet.luau` (quiet while washing).
- Tool pick up, the tool on the cat, the held tool and the tool row: `client/Spa/PickTool.luau`, `shared/PickToolRules.luau`, `client/Spa/ToolOnCat.luau`, `client/UI/HUD/HeldTool.luau`, `client/UI/HUD/ToolRow.luau`, `client/Controllers/ToolRowController.luau`, `shared/ToolRules.luau`, `server/Services/ToolService.luau`, `client/Effects/PickupPointer.luau`.
- Foam and rinse: `client/Effects/FoamStick.luau`, `FoamBuild.luau`, `FoamDrop.luau`, `shared/RinseRules.luau`. Wash pops: `client/Controllers/WashPopsController.luau`, `client/Effects/WashPops.luau`.
- Stars, heart bar and the result card: `shared/FiveStarRules.luau`, `shared/HeartRules.luau`, `shared/RecapRules.luau`, `client/UI/Recap.luau`, `client/Controllers/RecapController.luau`, `client/Controllers/HeartController.luau`; pay in `server/Services/SpaService.luau`.

## Spa, tub and town
- Tub look (Wood to Porcelain) and its build: `server/Services/TubLookService.luau`, `shared/TubLookRules.luau`, `client/Effects/TubLife.luau`; the room tub also reacts in `client/Controllers/ScrubController.luau` and `client/Controllers/EffectsController.luau`.
- Stations and build pads: `server/Services/StationService.luau`, `shared/SpaLayout.luau`; builds: `shared/BuildRules.luau`, `shared/BuildLineRules.luau`.
- Plots and visits: `server/Services/PlotService.luau`, `server/Services/VisitService.luau`, `shared/VisitRules.luau`, `client/Controllers/PlotController.luau`.
- Spa hearts, the heart sign at each spa's gate (spaHearts, issue 2187): `shared/SpaHeartRules.luau`, `server/Services/SpaHeartService.luau`, `client/Controllers/SpaHeartController.luau`; not the like ask (`LikeAskService`) or the wash heart bar (`HeartRules`).
- Town ring and one tap travel: `server/Services/TownMapService.luau`, `shared/TownMapRules.luau`, `shared/SpaLayout.luau`, `server/Services/PlotService.luau`.
- Winter Bells: `server/Services/BellService.luau`, `shared/ChristmasRules.luau`, `shared/BellPillRules.luau`, `client/UI/EventBanner.luau`, `shared/EventRules.luau`, `server/Services/EventService.luau`; wearing the outfits and spa looks: `shared/PassWearRules.luau`, `server/Services/PassWearService.luau`, `shared/CatPassViewRules.luau`.

## Pop-ups and asks
- The ask queue (one at a time, off while washing): `client/Controllers/AskController.luau`, `shared/AskRules.luau`; callers: `LikeAskController`, `FavouriteAskController`, `NotifyAskController`, `StarterController`, `GiftCardController`, `BubbleController`, `CheckinController` (`HelperPopupController` and `VisitorController` join with PR 2116).
- Quiet HUD in the first session: `client/Controllers/FirstCalmController.luau`, `client/Controllers/PromptController.luau`.
- HUD quick menu, top bar pills and window tabs (hudQuick): `client/UI/HUD/SideButtons.luau`, `client/UI/WindowTabs.luau`.
- HUD, toasts and windows: `client/UI/init.luau`, `client/UI/ToastCard.luau`, `shared/ToastRules.luau`, `client/Controllers/HudController.luau`, `client/Controllers/UIController.luau`.

## Items and rewards
- Crates and odds: `shared/CrateRules.luau`, `shared/CrateViewRules.luau`, `server/Services/CrateShopService.luau`, `client/UI/CrateWindow.luau`, `client/Controllers/CrateController.luau`.
- Playtime gift ladder (switch `playGifts`, issue 2060): `shared/PlayGiftRules.luau`, `server/Services/PlayGiftService.luau` (pays through `CheckinService.give`), `client/Controllers/PlayGiftController.luau`, `client/UI/PlayGiftLadder.luau` (the present button and its card).
- Gifts, check in, return gift: `server/Services/GiftService.luau`, `shared/GiftRules.luau`, `server/Services/CheckinService.luau`, `shared/CheckinRules.luau`, `server/Services/ReturnGiftService.luau`, `shared/ReturnGiftRules.luau`; its Tomorrow card `client/UI/TomorrowCard.luau`, `client/Controllers/TomorrowController.luau`.
- Pets and the Cat Index: `server/Services/PetService.luau`, `server/Services/IndexService.luau`, `shared/IndexRules.luau`, `client/UI/PetsWindow.luau`, `client/UI/CatIndex.luau`.
- Badges (profile badges earned by playing, switch `badges`, issue 2054): `shared/Badges.luau` (keys, ids, rules), `server/Services/BadgeService.luau` (awards from the save; counts washes through `Telemetry.onEvent`); pictures in `assets/clean-a-cat/ui/icons/badges/`.
- CatPass and the starter pack: `server/Services/CatPassService.luau`, `shared/CatPassRules.luau`, `server/Services/StarterService.luau`, `shared/StarterRules.luau`.

## People and places in the spa
- Customers, line and counter: `client/Controllers/CustomerLineController.luau`, `client/Effects/CustomerFigure.luau`, `CustomerMotion.luau`, `shared/CounterRules.luau`, `server/Services/CounterGrowService.luau`, `server/Services/FigureService.luau`.
- Helpers and workers: `server/Services/WorkerService.luau`, `shared/WorkerRules.luau`, `client/Controllers/HelpersController.luau`, `client/UI/HelpersWindow.luau`. Hotel: `server/Services/HotelService.luau`, `shared/HotelRules.luau`.
- First session and tutorial: `client/Controllers/OpeningController.luau`, `client/Effects/OpeningScene.luau`, `server/Services/GuideService.luau`, `shared/GuideRules.luau`, `shared/FirstTaskRules.luau`, `server/Services/QuestService.luau`, `shared/QuestRules.luau`.

## Shared plumbing
- Save fields and saving: `shared/SaveSchema.luau`, `server/Services/DataService.luau`. Remotes: `shared/Remotes.luau`, `server/Services/NetService.luau`. Live switches: `shared/LiveFlags.luau`, `server/Services/LiveFlagService.luau`, `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt`.
- Funnels and feedback: `server/Services/FunnelService.luau`, `client/Controllers/FunnelController.luau`, `server/Services/FeedbackService.luau`, `client/UI/FeedbackCard.luau`, `server/Services/FeedbackStandService.luau` and `client/Controllers/FeedbackStandController.luau` (spa stand and the town mailbox, `feedbackMailbox`), `shared/FeedbackRules.luau`, `shared/TownPropRules.luau`.
- Save fields and saving: `shared/SaveSchema.luau`, `server/Services/DataService.luau`. Remotes: `shared/Remotes.luau`, `server/Services/NetService.luau`. Live switches: `shared/LiveFlags.luau` (closed lists) and one file per new switch in `shared/LiveFlagSwitches/` (issue 2246; `tools/opencloud/switch-list.sh` lists all), `server/Services/LiveFlagService.luau`, `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt`.
- Funnels and feedback: `server/Services/FunnelService.luau`, `client/Controllers/FunnelController.luau`, `server/Services/FeedbackService.luau`, `client/UI/FeedbackCard.luau`.
- Models and pictures are not code: see `assets/clean-a-cat/{blender,exports,rbx,ui}/`; badge and icon pictures are made with Pillow scripts, not Blender (check the folder for the script).
- Travelling Stall (townStall, issue 2050): `server/Services/TownStallService.luau`, `shared/TownStallRules.luau`, `client/Controllers/TownStallController.luau`, `client/UI/StallCard.luau`; decor built at once by `BuildService.giveBuilt`.
- Town leaderboards (townBoards, issue 2049): `server/Services/LeaderboardService.luau`, `shared/LeaderboardRules.luau`, `client/Controllers/LeaderboardController.luau`; the props stand by `server/Services/TownMapService.luau` and `shared/TownPropRules.luau`.
- Rare finds banner (rareShout, issue 2057): `server/Services/RareShoutService.luau` (MessagingService), `shared/RareShoutRules.luau`, `client/Controllers/RareShoutController.luau`; the gold card in `shared/ToastRules.luau` and `client/UI/ToastCard.luau`, the Rare finds switch in `client/UI/Settings.luau`; called from `PetService` (crate) and `SpaService` (hand wash).
- Friend washes (issue 2059, switch friendWash): `server/Services/FriendWashService.luau`, `shared/FriendWashRules.luau`, `client/Controllers/FriendWashController.luau`.  The cat in the tub (issue 2172) is the controller drawing a client copy from the owner's FriendWashCat and FriendWashDirt attributes.
- Advent calendar (advent, issue 2178): `shared/AdventRules.luau`, `server/Services/AdventService.luau` (pays through `CheckinService.give`), `client/Controllers/AdventController.luau`, `client/UI/AdventCard.luau`, its button in `client/UI/EventBoothWindow.luau`.
- Town gift stand (townGift, issues 2175 and 2176): the stand by `server/Services/TownMapService.luau` (`shared/TownPropRules.luau`); lit, pet and claims `server/Services/GiftService.luau`; prompt and red ! `client/Controllers/GiftController.luau`; card `shared/GiftViewRules.luau`, `client/UI/GiftCard.luau`, `client/Controllers/GiftCardController.luau`.
- Friend washes (issue 2059, switch friendWash): `server/Services/FriendWashService.luau`, `shared/FriendWashRules.luau`, `client/Controllers/FriendWashController.luau`.
- Next goal card and Getting Started line (guideQuest, gettingStarted, issue 2210): `client/UI/HUD/QuestTracker.luau` (draws it; `startedShown()`, `goal()` for the HUD layout and the stuck pointer), `shared/GuideViewRules.luau`, `shared/GettingStartedViewRules.luau`, `client/Controllers/GuideController.luau` (Go and Claim presses).
- Tabbed Index (issue 2189, switch indexTabs): `client/UI/IndexTabs.luau`, `shared/IndexTabRules.luau`; fed through `client/UI/init.luau` (UI.setIndex) by `client/Controllers/IndexWindowController.luau`.
- Event gacha (snow globe rolls, issue 2194): `shared/EventGachaRules.luau`, `shared/GachaViewRules.luau`, `server/Services/EventGachaService.luau`, `client/UI/GachaWindow.luau` (opened from `EventBoothWindow`), `client/Controllers/GachaController.luau` (uses `BellService` and `CrateShopService.mayBuyRandom`), spec `docs/design/clean-a-cat/features/event-gacha.md`.
- Tiered achievements (issue 2184, switch achievements): `shared/AchievementRules.luau`, `server/Services/AchievementService.luau`, `client/Controllers/AchievementController.luau`, `client/UI/AchievementCard.luau`; CatPass points source `achieve` in `shared/CatPassRules.luau`; titles (switch achievementTitles) `shared/TitleRules.luau`, their perks in `PetService.perks`, the sign line in `client/Controllers/SpaSignController.luau`; spec `docs/design/clean-a-cat/features/tiered-achievements.md`.
