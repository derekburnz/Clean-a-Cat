--!strict
-- LiveFlags: live on/off switches, so a feature can be turned on or off in every running server within about
-- a minute, with no publish and no restart. Every switch is a boolean in one entry, ALL_ENTRY, of the DataStore
-- named STORE (a table keyed by switch name), so one read a minute covers them all (#325). The flags workflow
-- (tools/opencloud/flags.sh) writes it; LiveFlagService reads it every CHECK_SECONDS and copies each switch to a
-- ReplicatedStorage attribute (ATTRIBUTE_PREFIX .. key) so client code can read it too. Until flags.sh first writes
-- ALL_ENTRY, servers read the older layout instead: one boolean entry per switch, named after the switch.
--
-- Two kinds of switch:
-- - A plain key in KEYS is ON unless the store says an explicit false. A missing entry, a wrong type or a
--   failed read leaves it on, so a broken store can never switch the game off. Use it as a kill switch.
-- - A key also listed in OFF_BY_DEFAULT is OFF unless the store says an explicit true, so a missing entry or
--   a broken store never switches it on. New features ship this way: merged and published while off, then
--   turned on with the flags workflow, with the off switch kept for instant rollback.
--
-- Keep one key per line in the shape below: flags.sh reads the names straight from this file. Since issue 2246 a
-- new switch is a file of its own in src/shared/LiveFlagSwitches/ instead (see SWITCH_FOLDER below).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LiveFlags = {}

LiveFlags.STORE = "CleanACat_Flags"
-- The entry that holds every switch. A switch name never has an underscore, so it can never be a switch's own entry.
LiveFlags.ALL_ENTRY = "_switches"
LiveFlags.ATTRIBUTE_PREFIX = "LiveFlag_"
LiveFlags.CHECK_SECONDS = 60
-- Set true on ReplicatedStorage once a server has read every switch for the first time (or gave up after
-- READ_WAIT_SECONDS). Until then every switch reads as its default, so code that decides something once per join,
-- like whether the opening plays, waits for it with LiveFlags.waitForRead (the first player in a new server joins
-- before the store has answered).
LiveFlags.READ_ATTRIBUTE = "LiveFlagsRead"
LiveFlags.READ_WAIT_SECONDS = 8

LiveFlags.KEYS = {
	"scrubPrototype", -- the scrub and reveal prototype (Controllers/ScrubController); off by default
	"scrubEffects", -- foam and mud particles while scrubbing (Controllers/EffectsController); off by default
	"revealEffects", -- sparkles and water droplets when a cat comes clean (Controllers/EffectsController); off by default
	"fluffEffects", -- fur puffs, the fluffed glow and bow hearts (Controllers/EffectsController); off by default
	"spaMusic", -- the two spa songs on the spa floor (Audio, AudioController, issue 529); off by default
	"uiSounds", -- soft open and close sounds for windows and the More tray (Audio/UiSounds, issue 800); off by default
	"helperPopFx", -- the helper pay popup pops in with one soft coin sound (UI/HelperPopup, issue 801); off by default
	"counterCardFx", -- the counter cards grow and fade in, fade out and ease their heart bar (UI/CounterCard, issue 803); off by default
	"counterSlim", -- the counter card is only a small heart bar sized in studs, all in one row, so neighbours never collide (UI/CounterCard, Derek 2026-11-27); off by default
	"joPrice", -- Jo costs 300 coins, not 150, so the first helper still comes near cat 15 (WorkerRules.JO_PRICE, issue 841); off by default
	"washPace", -- each wash step takes about 4 to 5 seconds: more brush strokes, more lather, a narrower rinse, a longer claw hold (WashPace, issue 865); off by default
	"gradeStars", -- a wash earns its grade in spa stars (1 to 3, plus a rarer cat's extra) and the star tiers start 3 times higher (CatRules.gradeStars, issue 868); off by default
	"toastCards", -- the short notices are small cards at the top right, coloured by kind with a portrait for a cat, not a dark bar across the screen (UI/ToastCard, ToastRules, issue 877); off by default
	"toastMiddle", -- with toastCards, a short notice ("120 more coins to hire Jo") is a round bubble centred a little above the middle of the screen with bigger words and a pop in, not a card off at the top right (UI/ToastCard, issue 1385); client only; off by default
	"rewardPop", -- a pet, crate, gift, check-in day or purchase shows as a big popup in the middle with its picture on a sunburst (UI/RewardPop, ToastRules, issue 1024); off by default
	"contextAsks", -- pop ups only when they guide a next action: announcement cards cut, guide cards name the action and start the floor trail, the notification ask waits for a first build, the special visitor and first crate get guide cards (BubbleRules, issue 877); off by default
	"openingBonus", -- a brand new spa's first customer tops the player up to Jo's price with a one-time Grand opening gift line (WorkerRules.openingGift, issue 913); off by default
	"sudsVoice", -- one soft meow when Suds's speech bubble appears (Audio/SudsVoice, issue 827); off by default
	"trailBold", -- the guide line in gold with a dark outline so it reads on the spa floor (Effects/TrailLine, Derek 2026-11-26); off by default
	"zoomCap", -- the camera zooms out at most CameraZoomController.MAX_ZOOM studs so the map ends stay hidden (issue 895); off by default
	"photoFx", -- the photo camera's LED blinks faster, the flash fires and a printed card slides out the back (Effects/PhotoFx, issue 862); off by default
	"carryBlink", -- a cat scaled after its rig was built (carried Suds) blinks with eyes at its own size (Effects/CatMotion, issue 903); off by default
	"washPops", -- little words and a combo count pop over the cat during the wash, with soft chimes (Effects/WashPops, issue 902); off by default
	"joArrive", -- Jo walks in to his hire pad with a short camera shot when the first helper card starts its trail (Effects/JoArrive, issue 913); off by default
	"tubLife", -- the tub's foam settles and breathes, bubbles rise and pop, the tap runs with a ripple (Effects/TubLife, issue 879); off by default
	"catWalkStand", -- a washed cat walks out on its standing model with a leg trot, not sitting (Effects/CatWalkOut); off by default
	"pillPointer", -- a gold hand bobs over the prompt pill at the end of a guided walk (Controllers/PillPointerController); off by default
	"boxGuide", -- the guide line back to the closed box when the player walks away before opening it (Controllers/BoxGuideController); off by default
	"coinBump", -- the HUD coin pill bumps, counts up and gives one coinPop on a gain (Effects/CoinBump, issue 826); off by default
	"counterSounds", -- a soft thud as a crate is set down and a meow as the cat steps out, own plot (Effects/CounterCrate, issue 828); off by default
	"claimFx", -- a claim sound and three sparkles when a Free Reward or the gift pet is claimed (Effects/ClaimFx, issue 802); off by default
	"catMotion", -- cat idle, blink, ear twitch, shake-off and happy wiggle (Effects/CatMotion); off by default
	"dryEffects", -- warm air wisps from the dryer nozzle (Controllers/EffectsController); off by default
	"toolsBoard", -- the Tools board and Bubble Soap (ToolService, Controllers/ToolsBoardController); off by default
	"customers", -- customers at the door bring rolled cats and pay on return (SpaService, Controllers/DoorController); off by default
	"strays", -- strays, the display window and its tips (SpaService, WindowService, Controllers/WindowController); off by default
	"catIndex", -- Cat Index stamps and the full set bonus (IndexService, Controllers/IndexController); off by default
	"builds", -- station and room builds with timers that run while away (BuildService, Controllers/BuildBoardController); off by default
	"spaPlot", -- the spa plot in Workspace and every spot on it (PlotService, Shared/SpaLayout); off by default
	"onboardingFunnel", -- the onboarding_v1 funnel and its side events (Telemetry, FunnelService); off by default
	"scrubTurn", -- the cat turns in the tub to show its muddy side (Controllers/ScrubController); off by default
	"longBuildOffer", -- the bell on long builds and the build finished notification (NotifyService, BuildBoardController); off by default
	"spaVisitors", -- players may walk into other players' spas; off means look only (Controllers/PlotController); off by default
	"stations", -- built stations and build pads in the player's plot, and the dry step (StationService, ScrubController); off by default
	"customerFigures", -- real customers holding carriers at the door, drawn by the server (FigureService, DoorController); off by default
	"scrubFeel", -- a mud patch takes a few strokes and a scrubbing finger never walks the player (Controllers/ScrubController); off by default
	"spawnView", -- the player spawns behind their tub facing the street, so the first frame is not a wall (PlotService); off by default
	"comfortSettings", -- see-through panels honour the player's solid-background choice and the toast grows with larger text (UI/Comfort); off by default
	"springUi", -- trial (#183): windows pop in and buttons squash with spr springs (UI/Motion); off by default
	"queuePick", -- the player picks which waiting customer is washed next (SpaService, QueuePickController); off by default
	"gameHud", -- the game HUD: coin counter, wash step bar and tool tray (UI/HUD, HudController); off by default
	"recapCard", -- the recap card after each customer's cat, and the next cat waits for Next cat (UI/Recap, RecapController); off by default
	"catIndexWindow", -- the Cat Index window and its HUD button (UI/CatIndex, IndexWindowController); off by default
	"queueWindow", -- the "Who's next?" window and the HUD's waiting faces (UI/QueueWindow, QueueWindowController); off by default
	"tutorialTrail", -- the tutorial's floor trail: green arrows on the floor to a spot, a ring and a gold arrow over it (Spa/FloorTrail); off by default
	"tutorialTip", -- the tutorial's step pill ("2 / 3" and "Wash him") in the step bar's place, over the dim (UI/HUD/TipLine); off by default
	"tutorialDim", -- the tutorial's dim step: the screen dims round one HUD button and an arrow says tap it (UI/Spotlight); off by default
	"windowsHideControls", -- the phone's thumbstick and jump button hide while a window is open (UI/init); off by default
	"sudsMascot", -- Suds curls up on his bed by the door once named, and purrs and hops when tapped (MascotService, #285); off by default
	"sudsWash", -- a brand new save's first cat is the muddy kitten who becomes Suds, washed for a 3 star score (Shared/SudsRules, #285); off by default
	"bubbleBath", -- the Bubble Bath station and the smell need it washes (WashDraft, #267); off by default
	"pawdicure", -- the Pawdicure station and the long claws need it trims (WashDraft, #267); off by default
	"proBrush", -- the Pro Brush on the Tools board: the tangles brush out in fewer strokes (WashDraft, #267); off by default
	"settingsCard", -- the Settings card: sound sliders, less shake and less sparkle; the Menu opens it (UI/Settings, SettingsController); off by default
	"sudsBubble", -- Suds's help bubble at the bottom of the screen: his face, why, one button that points the way, once each per save (UI/SudsBubble, BubbleController); off by default
	"recapSide", -- the full recap card as a narrow column at the left with no dim, so the clean cat stays in view; the touch controls hide while it shows (UI/Recap); off by default
	"washChecklist", -- a tick list of this cat's wash steps at the left in the step pips' place; the HUD button row steps aside during the wash (UI/HUD/StepList); off by default
	"spaSign", -- each spa's name on the face of its window sign, "<display name>'s Spa" (Controllers/SpaSignController, #379); off by default
	"openingReplay", -- testing only: the game's owner gets the opening again on every join, nobody else (SpaService); off by default
	"carryHold", -- Derek's carry hold from his clip (forearms out at belly height, Effects/Carry) instead of the crossed arms; on in dev, Studio playtests always use it; off by default
	"openingBox", -- the opening scene: the truck, the bump and the box landing in front of the player (Effects/OpeningScene); off by default
	"photoCamera", -- Model-Agent's photo camera on a stand (CleanACat_Prop_PhotoCamera) for the photo tap in the tub, instead of the pink block (Controllers/ScrubController); off by default
	"washView", -- every cat in the tub is washed in the close-up wash view with the avatar hidden, not only Suds in the opening (Spa/WashView, Controllers/ScrubController); off by default
	"autoTool", -- the wash picks each step's tool by itself with no tool tray at the bottom; the top line and the tick list say what to do (UI/HUD); off by default
	"toolCursor", -- the wash step's tool (sponge, brush, ...) drawn under the finger while it works on the cat, kept off the cat's face (UI/HUD/HeldTool); off by default
	"toolOnCat", -- the wash step's real 3D tool (sponge, brush, clipper) on the cat's fur where the player rubs, following the finger (Spa/ToolOnCat); off by default
	"customerCarry", -- the player takes a customer's cat from them at the door and carries it to the tub; the wash starts once it is in (SpaService, CarryController, CarryRules); off by default
	"carryShared", -- a cat in someone's arms shows for every other player too, arms and all (Effects, Motion-FX; the server marks the character, CarryRules); off by default
	"tubFill", -- a soft warm fill light at the wash camera, so a cat in the tub matches its card instead of reading grey in the shade (Effects/WashCamera, issue 2063); client only; off by default
	"washScene", -- the wash's close-up as its own scene: a tighter shot, a narrower view and the room softly blurred (Effects/WashCamera, Motion-FX #407); off by default
	"washScreen", -- the wash minigame on its own screen: a clean room around the shot, no Walk button, prompt pills, player list or regular HUD, a bubbly wipe in and out (WashScreenController, issue 856); off by default
	"smallPrompts", -- every tap prompt (pick him up, open the box, the boards) drawn as a small pill beside its thing instead of Roblox's big black button (Controllers/PromptController); off by default
	"worldBackdrop", -- the draft world behind the street: hills, houses and trees the road runs into (Model-Agent's CleanACat_Area_Backdrop, BackdropController), this player's own copy; off by default
	"skyDraft", -- the draft sky and light: pastel haze, soft clouds, warm tint and gentle bloom (Effects/Sky), this player's own; off by default
	"streetLoadTest", -- dev place only: fills every empty plot with a full plot for the phone frame check (StreetLoadService); off by default
	"latherFoam", -- the Bubble Bath lathers foam onto the fur where the player rubs, then it rinses off by itself once he is covered (the owner's 2026-11-25 note, ScrubController); off by default
	"trailLine", -- the tutorial's guide: one see-through green line from the player's feet to the spot with an arrowhead, instead of the floor chevrons (Spa/FloorTrail, Effects/TrailLine, #451); off by default
	"placeAfterHop", -- the opening asks the server to take Suds only once his hop into the tub lands, so the tub's kitten never shows mid-hop (the owner's dev note of 2026-11-25, OpeningController); off by default
	"townsfolk", -- the customers at the door are Model-Agent's eight townsfolk with the carrier in their hand, walking in from the pavement and up the line (FigureService, CustomerWalkController, #446); off by default
	"customerWalk", -- the townsfolk's legs and arms swing as they walk and they look round while they wait (Effects/CustomerMotion, Motion-FX #462); off by default
	"washMeter", -- a fill bar at the top over the wash's area steps (scrub, brush, lather, a new spray-off rinse, claws); at about 90 percent the cat shakes off the rest and the next step starts (the owner's 2026-11-25 salon video note, ScrubController, WashMeter); off by default
	"dirtLevels", -- each customer's cat comes at a dirt level 1 to 4, rarer cats dirtier: more mud and tangles, more steps (the bath from level 2, the claws from 3, no station needed) and more pay (the owner's 2026-11-25 pick, DirtRules); off by default
	"heartBar", -- each waiting customer's cat has a heart bar that drains; picked early it pays a bonus, at empty the customer leaves (never before 10 minutes of play, never before the first serve), and the pay is base x wash stars x early x dirt with a recap line each (the owner's 2026-11-25 picks, HeartRules, issue 507); off by default
	"promptFocus", -- while the player holds a cat or Suds, the tub's "Put in tub" or "Wash him" is the only prompt on their device, so a board's prompt nearby never takes the pill (Spa/PromptFocus, Review-QA's pass A, #540); off by default
	"bowTiers", -- bow tiers bought with coins at the Tools board (Silk, Satin, Golden after the free Ribbon), each paying more on every hand washed customer's cat (BowRules, issue 508); off by default
	"workers", -- Jo and Sam are hired with coins, each with a station on the back wall; a worker takes a waiting cat by the mode the player sets, washes it with a progress bar over it, and pays a small share (WorkerRules, WorkerService, issue 509); off by default
	"specialVisitors", -- now and then a special visitor joins the line with one of the six special cats (always dirt level 4, pays the most, workers never take it); the first of a save comes at about 4:00 and its wash always leaves a crate, later ones rarely (SpecialRules, issue 510); off by default
	"crateWindow", -- a tap on the crate by the tub opens the crate window: every pet with its chance and boost, how many crates the player holds and Open crate, in place of the list over the crate (UI/CrateWindow, CrateWindowController, issue 526); off by default
	"barSpacing", -- each waiting customer's heart bar ends at least heart.releaseStagger after the one ahead, so customers who joined together never leave together (HeartRules.spacedSince, SpaService, issue 573); off by default
	"boardKeys", -- each row of the Tools and Build boards has its own key and gamepad button, and on a touch screen every row's pill shows, so every row can be bought from where the player stands (BoardProp.rowKeys, issue 574); off by default
	"lineSwap", -- the door line is redrawn new first and old after, and a leaving customer's figure goes as their walk off starts, so the line never blinks empty or shows the leaver twice (FigureService, issue 571); off by default
	"benchGrow", -- once the spa has served its first customer the bench holds 3 plus one per built tub, at most 6 (places 4 to 6 on SpotBench4 to 6), and a short line takes its next customer every 6 s less one per tub (BuildRules.benchSize and refillSeconds, SpaService, issue 515); off by default
	"tutorialBench", -- until the tutorial ends at 2:45 of play the line holds 1 customer, then 2 from 2:00 (bench.tutorialSize, SpaRules.tutorialBench, SpaService); off by default
	"petsWindow", -- the HUD's Pets button and window: the player's pets with their stars and counts, Fuse on three of the same, and who has a pet (you and each hired helper), tap a slot then a pet (UI/PetsWindow, PetsWindowController, issue 526); off by default
	"finishNow", -- a running build's board prompt offers Finish now for Robux by the time left (5 min, 30 min, 2 h, 8 h, more; never under 15 s left), once the owner has created that tier's developer product; a saved credit covers it free (FinishRules, PurchaseService, BuildService, issue 515); off by default
	"tipJar", -- the tip jar fills from the hired workers while the player is away (30 coins an hour each, up to 8 hours; 12 hours and 1.25 times as fast with the Garden) and a tap on the jar collects it (JarRules, JarService, JarController, issue 517); off by default
	"lineReuse", -- with townsfolk on, the door line is redrawn in place: each waiting customer keeps their figure and steps up 1.2 s after a leaver goes, a new one walks in and a leaver is taken away, so nothing blinks or doubles (FigureService, CustomerWalkController, issues 571 and 570); off by default
	"checkinCard", -- the seven day check in card: one reward for each day played (not days in a row), the first at 3:45 of the first session; the server keeps CheckinReady and CheckinDays on the player for Design's card, and saves the player's time zone once (CheckinRules, CheckinService, issue 517); off by default
	"passes", -- the five game passes (2x Coins, Second Builder, Golden Sponge, Extra Worker, Second pet slot): each can be bought once the owner has created it, and works the moment it is bought and on every join (Passes, PassService, issue 518); off by default
	"landscapeLock", -- phones and tablets play in landscape only: the screen turns between the two landscape sides and never to portrait (OrientationController, issue 522); off by default
	"askQueue", -- the first session's ask queue: the check in card and later every ask outside the wash (notification, gift stand, favourite, each new HUD button, the starter button's bob) wait their turn, one at a time and a minute apart, never during a wash, a recap, a window or the opening, and a no is final for the visit (AskRules, AskController, issue 522); off by default
	"giftStand", -- the gift stand in every spa with its free pet Starcoat: lit from 7:00 of play, its card asks to like, favourite and join the group; the favourite and the group are checked and the pet is given once (the like is asked only) (GiftRules, GiftService, GiftController, issue 521); needs pets on too; off by default
	"visiting", -- the owner's setting for letting other players into their spa (on for every save; Settings card): while it is off, a visitor inside is moved out to the pavement in front (VisitRules, VisitService, issue 520); off by default
	"friendBonus", -- each of the player's Roblox friends in the server adds 10% to every cat they wash by hand, at most 30%, as its own recap line and on the HUD (tuning pay.friend; VisitRules, VisitService, SpaService, issue 520); off by default
	"staffRename", -- players rename their hired staff (up to 16 letters, numbers and spaces; empty is the default): every name goes through Roblox's text filter before anyone sees it, and again on each join; a hidden or failed name shows the default (StaffNameRules, StaffNameService, issue 487); off by default
	"benchSave", -- the waiting line is kept in the save each time it is sent, and a spa that has served before gets the same customers back on its next join, with full heart bars (never a special visitor or the tutorial line) (BenchSave, SpaService, issue 523); off by default
	"crateShop", -- normal crates for Robux (one for 49, five for 199), the same crate and chances as an earned one, shown only to players whose PolicyService info allows paid random items, with the chances shown before any buy (CrateRules.SHOP, CrateShopService, issue 514); needs pets on too; off by default
	"starterPack", -- the starter pack: one Robux product giving the Golden Sponge, the Second pet slot and 2x Coins, offered for 72 hours from first join (from the first join after this ships for older saves) to players who own none of the three, from the end of the tutorial; never restarts (StarterRules, StarterService, issue 519); needs passes on too; off by default
	"quests", -- the quest book: two daily quests from the pool each day of the player's own calendar and three weekly ones from Monday 00:00 UTC, counted from each customer's cat washed by hand and paid at once, with a normal crate for all three weekly ones (QuestRules, QuestService, issue 516); off by default
	"questTracker", -- with quests: a small card under the coins and the friend chip lists today's quests with their progress, then this week's once every daily one is paid, then reads "Come back tomorrow"; the Starter Pack ad moves down below it (QuestViewRules.tracker, UI/HUD/QuestTracker, issue 1250); off by default
	"tubBuilds", -- the Build board sells the Second, Third and Fourth Tub, the VIP Room at its new price and the Garden; one builder; a built tub pays +2 on every hand wash and the VIP Room brings special visitors more often; with dirtLevels on, the old stations leave (BuildRules, issue 515); off by default
	"pets", -- crates the player holds stand by their tub with their chance list over them; a tap opens one, the pet walks beside the player (boosting tips) or sits by a worker (boosting their pay, capped), and three of the same fuse into a star up (CrateRules, PetService, issues 511 and 512); off by default
	"helpersWindow", -- a Helpers button on the HUD, shown once a helper is hired, opens one row per helper: their name, level with Level up and its price, the line they wash first (tap to change) and Rename; a helper not hired yet shows their price at their pad, and Lou his pass in the Shop (UI/HelpersWindow, HelperViewRules, issue 526 item 3); off by default
	"helperPets", -- each hired helper's row in the Helpers window has a pet box: their pet, or a paw when empty; a tap opens Pets with that helper's slot picked (owner 2026-11-26, issue 929). The world "Give a pet" prompt going away is petMenuOnly's job; off by default
	"recapEvery", -- the full recap card after every customer, not only the first ones and rarer cats (RecapRules.EVERY_FLAG; owner's plan page answer of 2026-11-25, issue 890); off by default
	"petLines", -- each pet says what it gives: "+5% tips or pay" on its tile in Pets and on its row in the crate's chance list, true numbers from CrateRules (CrateViewRules.effectText; owner 2026-11-26, issue 927); off by default
	"menuContrast", -- the cards and rows inside every window get a lilac edge that stands 3 to 1 against the window, not the pale line that melted into it (Kit.line; owner 2026-11-26, issue 928); off by default
	"buttonArrive", -- a HUD button that unlocks while the player is in the game arrives with Motion-FX's small pop, tilt and twinkle, once (Effects/Arrive from UI/HUD/SideButtons, issue 528); buttons already there on join simply show; off by default
	"fewerPills", -- with smallPrompts: at most two prompt pills show at once, the nearest within 10 studs (a winning one such as the door's Take cat at any distance); every key still works (Spa/PillLayout, issue 745); off by default
	"buildWindow", -- with hudTidy: a Build button in the HUD grid opens "Build and upgrades", every build with its price and time (or its countdown, what it waits for, or Built) and every tool and the next bow with Buy; the server skips only the distance to the board for RequestBuild, RequestBuyTool and RequestBuyBow, while Finish now still needs the board (BuildService, ToolService, BuildViewRules, UI/BuildWindow, BuildWindowController, issue 751); off by default
	"buildTabs", -- with buildWindow: tabs at the top of "Build and upgrades" (Build, Decor once the catalogue marks decor rows, Upgrades), only the chosen tab's rows shown, a dot on a tab with a Buy the player can afford (BuildTabRules, UI/BuildWindow, issue 1392); off by default
	"hudTidy", -- the phone-friendly HUD: the side buttons become a 2 by 2 grid (Shop, Build, Helpers once one is hired, More) with the rest in a More tray, the coins sit on a solid pill, the waiting faces leave the HUD, the starter pack becomes a side ad with its struck shop total and saving, and the helper stand's Level up prompt leaves the world since the Helpers window has it (HUD/SideButtons, HUD/StarterAd, WorkerController, issues 738 and 739); off by default
	"leaveLines", -- while Roblox's menu is open, two big friendly lines above and below its leave screen, each true for this player now (the tip jar with a helper hired, tomorrow's check in gift) or left out; no guilt or hurry (UI/LeaveLines, LeaveLineRules, issue 726); off by default
	"spawnSide", -- with spawnView on, the player spawns on the same spot turned a quarter to face the door line's side of the room, so the camera behind them starts in open room and not on the back wall's art (SpaLayout.spawnSpot, PlotService, issue 670); off by default
	"freeRewards", -- the gift card's Free Rewards rows: like the game (asked, never checked: Claim 10 s after the ask, 150 coins either way) and 30 minutes of play (one normal crate), each paid once per save by the server, beside the favourite plus group row for Starcoat; needs giftStand and pets on too (FreeRewardRules, FreeRewardService, UI/GiftCard, issue 730); off by default
	"likeAsk", -- with askQueue: after a good moment (a special visitor's cat finished, a crate opened, a three star card, a helper hired, or two minutes after a completed purchase) the server sets LikeAskDue and Design's small card asks for a like, once a visit, none for three visits after a no, never within two minutes of a lost cat or a cancelled purchase, never once the like row is paid (LikeAskRules, LikeAskService, LikeAskController); off by default
	"likeAskPurchase", -- with likeAsk: the like ask may also come two minutes after a completed purchase, never on the buy screen (Derek, 2026-11-26, q2-purchaseask; LikeAskRules.PURCHASE_FLAG, issue 813); off by default
	"notifyAsk", -- with askQueue, sudsBubble and longBuildOffer: from 1:45 of play Suds asks once a save, in his bubble, whether to be told when a build is done; only a tap on Sure! opens Roblox's opt-in prompt, and players Roblox would not prompt (under 13, already opted in) never see it (NotifyAskRules, NotifyAskService, NotifyAskController, issue 814); off by default
	"favouriteAsk", -- with askQueue, sudsBubble, giftStand and pets: a player whose favourite the gift stand does not have gets one reminder in Suds's bubble on the second visit or after 10 hand washes in a visit; only a tap on Favourite opens Roblox's favourite prompt, no reward named, once a save (FavouriteAskRules, FavouriteAskService, FavouriteAskController, issue 815); off by default
	"helperPopups", -- a helper finishing a cat sends HelperPaid to the owner (a popup over their stand, Design's) instead of the "+N coins: NAME washed CAT" toast, and the per cat toasts that repeat the screen ("+N coins", "+N coins, +S stars", "CAT went home") are left out; one-off toasts stay (WorkerService, SpaService, issue 743); off by default
	"counterLine", -- waiting customers stand at an open counter window by the desk with their cat on the counter in front of them (their carrier empty), and the player takes any cat from its counter place, no walk to the back of the line; another place than the front works as a pick, the front customer's cat going back on the counter; a leaving customer packs their cat back up (CounterRules, SpaService, FigureService, CarryController, issue 746); needs customers and customerCarry; off by default
	"counterCards", -- with counterLine and heartBar: a small card over each cat on the counter, a round chip in its owner's shirt colour and its heart bar, and that cat's mat washed in the same colour, so it is plain whose cat it is; client only, the Take prompt stays the tap (CounterCardRules, UI/CounterCard, CounterCardController, issue 745); off by default
	"bigSpa", -- Model-Agent's bigger spa: a roomier building (stations, helpers and doors moved back and out, the residents' seat left of the entrance) with the open counter window by the desk, on a wider street (56 studs a plot) with its own backdrop; read when the street is placed, so it takes effect on the next server start (SpaLayout.BIG_SPOTS, PlotService, BackdropController, issue 746); a missing big asset keeps the small spa; off by default
	"counterCrate", -- with counterLine: a new customer walks up with their cat in its crate and sets it on the counter; the server times it (CounterSetAt when they arrive, CounterReadyAt 2.4 s later) and the cat can be taken only once it sits, while Motion-FX's Effects walk it out of the crate and fade the crate (CounterRules, FigureService, SpaService, CarryController); off by default
	"respawnCamera", -- for 2 s after a respawn, while the player stands still and has not moved the camera, a camera looking more than 30 degrees from the new character's facing is made Scriptable for one frame behind the character, then Custom again, so Roblox's camera module drops its stale last transform and carries on from there (on a respawn the module's own turn is lost and the camera keeps its old yaw) (RespawnCameraController, issue 670); off by default
	"catWalkOut", -- a customer's washed cat hops out of the tub and trots out, fading (Effects/CatWalkOut, CatReturned); off by default
	"foamStep", -- the Bubble Bath step is "Foam up the cat": a soap bar (Model-Agent's CleanACat_Tool_SoapBar, the bubble sponge until it exists) rubbed on, foam building where it passes (WashDraft.SAY_FOAM, ToolOnCat, issue 888); off by default
	"bowDrag", -- the bow step is a drag: the three bows show in the player's best tier and one goes on when dropped on the cat; a gamepad keeps the tap (Spa/BowDrag, ScrubController, issue 889); off by default
	"helperFetch", -- a helper walks to the counter for the cat they take, carries it to their stand and back out when washed, instead of the cat appearing in the stand (HelperFetchRules, WorkerService, FigureService.handOver, HelperFetchController, issue 884); off by default
	"humanBuilder", -- the human builder in overalls (Model-Agent's CleanACat_NPC_Builder) stands by the builder board instead of the hard hat kitten, with the same hammer and toolbox; the kitten while the model is missing (StationService, issue 891); off by default
	"feedback", -- Settings' "Send feedback": a tap choice and an optional short note, filtered, counted in analytics and kept by day in the DataStore Feedback_v1 with no name or user id (FeedbackRules, FeedbackService, issue 1081; the window is Design-Agent's); off by default
	"groupVerify", -- one free reward board at the gift stand: join the group, then Verify; the server checks the group on each tap (one per 10 s) and on a join gives the stand's gift and 150 coins once per save; the like row pays nothing and stays a friendly ask (GiftRules.verifyGrant, GiftService, FreeRewardService, issue 1111; the board is Design-Agent's); off by default
	"giftGroupOnly", -- the gift stand's gift needs the group join only: the favourite stays asked on the card with no reward tied to it (GiftRules.canClaim, GiftService, issue 1068; the card's words are Design-Agent's); off by default
	"giftCrate", -- the gift stand's favourite and group gift is a gift crate to open (CrateRules kind gift, its own chance per pet shown before it opens: no Commons, Starcoat only from it) instead of Starcoat straight away (GiftRules.giveCrate, GiftService, CrateController, issue 859); off by default
	"giftFlow", -- the gift stand in three stages: one Claim all pays the like row's 150 coins and the welcome gift together, then a good crate at 30 minutes of play once that is claimed, then the stand leaves the spa (GiftFlowRules, GiftService, FreeRewardService, issue 919); off by default
	"likeHowTo", -- after Like is tapped on the gift card, its picture side shows once a visit how to like the game: a grey heart a tap dot fills pink, "Tap Like on the game's page", the gift either way, Got it; never says the like is checked (LikeHowToRules, UI/GiftCard, issue 869); off by default
	"wideStreet", -- with the big spa, the six plots stand 84 studs apart instead of 56 on Model-Agent's longer street (CleanACat_Area_StreetWide, with scenery between them), read at the street's placement like bigSpa; the big street while the asset is missing (SpaLayout, PlotService, BackdropController, issue 887); off by default
	"petMenuOnly", -- a hired helper's stand drops its "Give a pet" prompt while the Pets menu (petsWindow) is on: pets are given to the player and each helper there (WorkerRules.givePrompt, WorkerController, issue 930); off by default
	"washSides", -- half way through the scrub, the lather and the rinse the cat turns once so the player works on another side, then turns back to the front as he shakes (WashSidesRules, ScrubController, issue 899); off by default
	"showerAim", -- the rinse's shower head is held off the fur, above and in front of the touch, its nozzle aimed at it (ToolOnCat.nozzle for the spray, issue 899); off by default
	"outdoorWalk", -- once the first session's tutorial has ended (2:45 of play), the player walks at 24 studs a second outside every spa building, the default 16 inside one and all through the tutorial (OutdoorWalkRules, OutdoorWalkService, OutdoorWalkController, issue 886); off by default
	"takeTheme", -- with takePill, the take pill wears the HUD buttons' look instead of deep green: the Shop button's warm gold, a thicker ink edge, ink words and a white round badge with a paw in front of "Take" (issue 1684, Derek 2026-12-04: "i dont like the green pickup cat buttons that much maybe redesign it to fit the game theme"; PromptController); client only; off by default
	"takePill", -- the take step's pill reads just "Take" and is deep green with white words, so it stands out from the cream pills (issue 1574, Derek 2026-12-03: "make the take cat ui smaller and better maybe a more obvious color and just take"; CarryController, PromptController); client only; off by default
	"leaveScreen", -- a clean leave screen behind Roblox's leave prompt in place of the two leave lines: a soft backdrop, "This visit +820" big on the left and "While you're away: Tip jar: up to +240" on the right, each true for this player (coins added this visit, the jar's real cap) and left out when zero; no bait to stay (issue 1569, Derek 2026-12-03: "what they show with a clean background when people go to leave also should do this"; UI/LeaveLines, LeaveLinesController, LeaveLineRules); client only; off by default
	"buildPin", -- no build pills at the side of the screen: the running builds sit in one row pinned at the top of the Build window instead (a ready one deep green, tapped there to finish, as the pill was), and the HUD's Build button wears a picture badge, tools while something builds and a green tick once one is ready (issue 1591, Derek 2026-12-03: "remove the ongoing timer of builds on the side and just pin that build showing time left to top of build menu and change how the building image looks when something is ongoing"; UI/HUD/BuildTracker, UI/BuildWindow, UI/HUD/SideButtons); client only; off by default
	"handPicture", -- (needs showHand) the show-how hand is a real pointing hand picture (Icons "Hand"; a pointing-up finger glyph until its upload) in front of the tool, bigger, with the tool smaller and its tile fading in with the hint, in place of the yellow arrow that read as no hand at all (issue 1704, Sync's dev run 2026-12-04; Derek 2026-12-03: "use a hand to show the action not just a circle"; UI/HUD/ShowHow); client only; off by default
	"showHand", -- the wash minigames' show-how plays its motion with a hand pointing up, fingertip on the spot, instead of the see-through dot: circles to scrub, strokes to brush, a press that dips in for taps and drags (issue 1611, Derek 2026-12-03: "for minigame instructions use a hand to show the action not just a circle"; UI/HUD/ShowHow); client only; off by default
	"hudCompact", -- on a short screen (a phone held sideways) the quest tracker is drawn smaller and closer to the top right corner and the Starter Pack ad small in the same top row just left of them, never beside the tracker in the middle where it sat over the counter and went see-through (issues 1575 and 1578, Derek 2026-12-03: "mobile ui is too cluttered ... shrink starter pack a little and make sure its on side of screen not middle"; UI/HUD/QuestTracker, UI/HUD/StarterAd); client only; off by default
	"chipFit", -- rarity pills fit their words: a thinner outline on the words, a little more room across and a pill tall enough, so no letter reaches the rim; a helper name too long for its slot line shows its first word; the pet boxes in a slot row take their own taps over the row's (issue 1586, Derek 2026-12-03: "text sticks out of bubbles a little bit like U in uncommon"; UI/Kit, UI/PetsWindow); client only; off by default
	"onePointer", -- one arrow per target in the tutorial: while the pill pointer's hand points at the prompt pill at the floor trail's end, the trail's own arrow over that spot hides (the floor ring stays), so the take step shows a single arrow over the Take pill (issue 1612, Derek 2026-12-03: "multiple arrows pointing for things now during tutorial fix that"; Spa/FloorTrail, PillPointerController); client only; a first-session change; off by default
	"bonusPics", -- every bonus line on a pet (tiles, slot rows, the crate's chance list) gets a small picture in front of its words: a coin for tips, a sparkle for rare cats, a heart for patience, a sponge for wash, a helper for helpers, so a child who cannot read yet still knows which bonus it is (issue 1587, Derek 2026-12-03: "show bonuses with little images beside them, remember little kids will play everything should be possible to be understood with images"; shared/BonusPicRules, UI/BonusPic, UI/PetsWindow, UI/CrateWindow); client only; off by default
	"equipBest", -- an Equip Best button under the Pets window's slots, a star and the words: one tap puts the best pets in every open slot, the player's first, then each hired helper's (EquipBestRules: tips plus the other perks), each move a RequestPlacePet the server checks as ever; greys with a tick and "Best on" when nothing would change (issue 1585, Derek 2026-12-03: "for pets have an equip best buttons"; shared/EquipBestRules, UI/PetsWindow, PetsWindowController); off by default
	"moreArrow", -- the side menu's "..." More becomes a smaller round button with a big arrow at the top right of the four button grid, pointing out while the tray is closed and back while open; a red "!" sits on it until the player opens the tray once (saved as BubbleRules' "moreTray" mark), and again whenever a button inside has something waiting (a crate to open, a check in day, an Index milestone to claim), shown on that button too when open; nothing opens by itself (issue 1593, Derek 2026-12-03: "make it an arrow or something obvious to expand menu and add an red exclamation mark until the first time they open it"; UI/HUD/SideButtons, MoreArrowController); client only; off by default
	"tipTake", -- with counterLine: while the next cat waits on Suds's tip after a recap card, the cats on the counter keep their Take cat prompt, and a tap asks for the next cat at once and takes that cat (BubbleController.hurry, CarryController, issue 1017); off by default
	"noVisitBoard", -- the "Who might visit" chance board by the door is not drawn (Derek: it adds clutter); the same chances stay in the cat index and the queue window (ChanceBoardController, issue 1021); off by default
	"petSingles", -- the Pets window draws every pet as its own tile (no "x3" stacks) and a one star pet with no stars; stars show from two up (CrateViewRules.tiles, PetsWindow, issue 1035); off by default
	"coinLadder", -- the shop's 3x Coins pass shows only once 2x Coins is owned, and the server prompts it only then; 3x pays in place of 2x, never both, and works once owned with this off too (Passes.offered, ShopViewRules, PassService, issue 1031); off by default
	"launchSale", -- a pass or product whose Roblox price is below its regular price (SaleRules.REGULAR_*) shows that regular price struck through and "Launch sale: 50% off"; the prices themselves are set on Roblox by store-setup sale-prices (SaleRules, ShopViewRules, issue 1032); off by default
	"windowClear", -- a window's round badge sits inside its title band (no overhang over the first row or the HUD), and the HUD's buttons step aside while a window is open (UI/Window, UI init, issue 1038); off by default
	"menuOnly", -- a choice with a menu is made only there: no helper hire pads or Hire and Takes prompts at the stands (Helpers window), no Buy and Build prompts on the boards (Build window), no Wash next prompts (Who's next?), each only while its window is on; guide cards open the window (MenuRules, issues 1028 and 1033); off by default
	"noVipRoom", -- the VIP Room leaves the game: not on the board or in the Build window, no special visitor boost, and Model-Agent's wall piece fills its door so the back wall has one door; a save that built it keeps it for when the switch goes off (BuildRules.shown, StationService, issue 1063); off by default
	"hotelNotify", -- leaving with Cat Hotel guests asleep queues one "Your hotel guests are ready to check out" notification for 13 and over who said yes, sharing build_done's queue and once-a-day cap (NotifyRules.hotelDueAtLeave, NotifyService, issue 1049); needs longBuildOffer and catHotel; off by default
	"starterBuilder", -- the starter pack gives Second pet slot, 2x Coins and the Second Builder in place of the Golden Sponge, still 199 Robux; a save that bought either pack gets Midas (StarterRules.contents, StarterService, issue 1097, Derek 2026-11-27; the card is Design-Agent's); off by default
	"starterPet", -- the starter pack also gives Midas, a starter-only golden Epic pet (never from a crate), once per save; a save that bought the pack before gets it on join (StarterRules.givePet, StarterService, issue 1090; the card is Design-Agent's); off by default
	"catHotel", -- the Cat Hotel behind the back door (needs expansionDoor and builds): the door opens through a 20 minute build (1,500 coins), rooms 1 and 2 open, rooms 3 and 4 are builds; a guest waits at the desk while a room is free and sleeps 1, 4 or 8 hours of server time, then pays its coins and a gift; the Garden moves to the side yard (HotelRules, HotelService, StationService, issue 1049; the stay card is Design-Agent's, issue 1051); off by default
	"expansionDoor", -- the back door is a building site (caution tape, planks, paint pots) with one prompt, "Unlock · 1500 coins" (50 on dev); the server saves the unlock and the door stands open; the Garden shows there only behind the open door once built (ExpansionRules, ExpansionService, ExpansionController, issue 1041); off by default
	"resetSave", -- Settings' "Reset my game" for the dev game, Studio or the group's owner only: the save goes back to a new one (receipts and passes kept) and the player rejoins at the opening (ResetRules, ResetService, issue 1037); off by default
	"starterCard", -- the starter pack's HUD card is dark with one big picture, the true price and a round "i" for the breakdown; a tap on the card asks for the purchase prompt; no bob, no sparkles and no time chip (HUD/StarterAd, issue 1080); off by default
	"starterFloat", -- with starterCard: no card around the starter pack ad, a bigger Midas floats on his glow with his price, the struck total (only when true) and the round "i", all in outlined words (HUD/StarterAd, issue 1119); off by default
	"shopRevamp", -- the shop's new layout: one featured card, the rest in a two by two grid, big pictures, one short line each and the price in white words with an ink outline (ShopWindow, ShopViewRules.arrange, issue 1030); off by default
	"menuContrast2", -- every window's cream card turns a deeper lilac, the cards in it white, their edges and the soft body text ink (UI/Contrast, issue 1029); off by default
	"menuContrast3", -- the white words on every window's buttons (Buy, Build, Level up, Claim, Favourite, Like, Reset, the X) get a thick ink outline, and the tick green and gold words turn deeper (UI/ButtonInk, issue 1096); off by default
	"shortText", -- fewer words in every window: lines the picture and title already say are hidden, long lines cut short ("Hire at their pad · 1200 coins" to "1200 coins"); numbers, prices and odds stay (UI/ShortText, ShortTextRules, issue 1027); off by default
	"starterNoClock", -- the starter pack keeps its 72 hours, but its HUD chip and window read "New player offer" instead of the time left (StarterViewRules.hudNote, issue 1069, Derek's plan answer of 2026-11-27); off by default
	"helperWash", -- a helper washing a cat at their stand works through the steps with a tool in hand: shampoo, brush strokes with foam, the shower's water line, towel pats (Effects/HelperWash, CustomerMotion, issue 1135); client only; off by default
	"loafCarry", -- every carried cat lies in the arms as a held loaf like Suds, a player's take and a helper's fetch and walk back, when its kind has one (CarryRules, SpaService, CarryController, WorkerService, issue 1138); off by default
	"windowWalk", -- a washed stray walks from the tub to its window cushion, its window cat hidden until it gets there (Effects/WindowWalk, EffectsController, issue 1190); off by default
	"catIdles", -- waiting cats (in a carrier, on the counter, clean on a helper's stand, in the hotel) get the server mark Idle, and Motion-FX poses them now and then: sit, loaf, sleep, stretch, wash a paw (IdleRules, FigureService, WorkerService, HotelService, issue 1139); off by default
	"heldDirt", -- a dirty cat held in the arms (a player's take, a helper's fetch) shows its own dirt level, not the full coat (DirtRules.trim, CarryController, HelperFetchController, SpaService, WorkerService, issue 1153); off by default
	"cheerFx", -- a finished build glows and sparkles over its top, and a check in claim sparkles where the player tapped (Effects/BuildCheer, ClaimFx.atTap, issue 1164); client only; off by default
	"helperSettle", -- a helper leaves a counter cat alone until its customer has walked in and set it down, so a newcomer never vanishes mid-walk (SpaService.lineForWorkers, CounterRules.settled); off by default
	"counterDirt", -- a customer's cat on the counter and in their carrier shows its own dirt level, the same as when it is held (FigureService.setDirt, DirtRules.trim, issue 1171); off by default
	"starterClear", -- the starter pack's HUD ad steps aside while it would cover a counter card or its cat, and comes back a second after the view is clear (HUD/StarterAd, StarterViewRules.covers, issue 1166); client only; off by default
	"recapAfterWalk", -- the recap card after a customer's cat goes home waits until the cat's walk-out has played (at most 3 s), so the walk is not hidden behind it (UI/Recap, CatWalkOut.left, issue 1175); client only; off by default
	"leaveOnTake", -- a washed cat taken out of the tub within 1.2 s of its photo (the carry clears the tub) still walks home and still shows its recap card (ScrubController.clearDoneCat, issue 1185, first session); client only; off by default
	"firstPreload", -- the HUD fetches the first session's pictures (Suds, the starter pet, every icon, the cats' clean portraits) as it starts, so "Meet Suds!" and the Starter ad never draw a blank frame (UI/Preload, issue 1183); client only; off by default
	"bubbleTitle", -- a Suds bubble title too wide for one line steps down at most 4 px and then wraps to two lines at its full size, the card growing to hold them, so "Bring the cat to the tub" is never cut on an iPhone 7 (SudsBubble, BubbleRules.fitTitle, issue 1182); client only; off by default
	"walkFloor", -- a customer walking from the pavement to their mat steps up onto a kerb or the pavement edge instead of sinking into it (CustomerWalkController, issue 1206); client only; off by default
	"loafClear", -- an R15 player's carried loaf sits forward and lower, on the forearms in front of the chin instead of pressed into the chest and covering the face (Effects/Carry CLEAR15, issue 1206 item 4); client only; off by default
	"doneBusy", -- the Check-in card and the ask line wait while a washed cat still sits in the tub after its photo, up to 15 s idle (ScrubController.doneWaiting, issue 1210); client only; off by default
	"guideHold", -- the Check-in card and the ask line stay shut while the gold guide (the floor trail's arrow and ring, Spa/FloorTrail.isShown) is on screen, so a card that opens by itself never covers the guide on the first customer's walk (CheckinController, AskController, issue 1280); client only, no server or save change; off by default
	"settingsGrid", -- the Settings card lays its rows out in two columns on every screen wide enough, with a small gap between row cards, and Send feedback beside Reset my game in one row along the bottom, so more fits at once (UI/Settings, issue 1220); client only; off by default
	"goalArrow", -- the tutorial's floor trail marks each step's destination itself in both looks: a big gold arrow bobs just over the spot and a ring pulses round it, staying while the player stands there until the step is done; never on the opening box, which has its own arrow (Spa/FloorTrail, issue 1231); client only; off by default
	"introWide", -- the opening's truck shot shows a bit more: the camera's field of view widens from 70 to 82 for the shot and goes back after (Effects/OpeningScene SHOT_FOV, issue 1225); client only; off by default
	"boxArrow", -- a gold arrow bobs over the opening's delivery box from when it lands until it opens (Effects/OpeningScene, issue 1226); client only; off by default
	"tierSlots", -- the Build window shows a tiered upgrade as one slot that steps to the next tier after each buy: "Bow upgrade, Tier 1 to 2", one "Tub upgrade" for the three tubs, one "Hotel rooms" for rooms 3 and 4 (BuildViewRules.CHAINS, issue 1223); client only; off by default
	"catIndexTidy", -- the Cat Index cards keep a strip above the portrait for the New! chip and the corner ticks, so nothing overlaps the cat or the card edge, with a little more room between rows (UI/CatIndex, issue 1256); client only; off by default
	"shopInfo", -- with shopRevamp, a round "i" on the Golden Sponge, 2nd pet slot, Second Builder and third helper cards opens a small card saying what the pass does and who gets it; no price, no Buy (UI/ShopWindow, ShopViewRules.INFO, issue 1255); client only; off by default
	"signFace", -- the spa sign shows the owner's Roblox headshot beside their name, and is drawn a little smaller and higher so it covers less of the front window (Controllers/SpaSignController, issue 1257); client only; needs spaSign; off by default
	"adJumpClear", -- on a touch screen the Starter Pack ad moves left of Roblox's jump button (140 real px) whenever its bottom edge would come down into the button's zone (the bottom 150 real px, or what the button measures), so a jump tap never lands on the ad and the ad is never hidden for it (UI/HUD/StarterAd, StarterViewRules.jumpSide, issue 1321); client only; off by default
	"trackerClear", -- the quest tracker steps away while any window is open, so a window's close X never sits over its first line (UI/HUD/QuestTracker, issue 1289); client only; needs questTracker; off by default
	"starterStrip", -- the Starter Pack ad shows a small picture of each item under the big one, to show what is in the pack (UI/HUD/StarterAd, issue: Derek 2026-11-30 "show a little bit of everything in it"); client only; off by default
	"adInfoClear", -- the Starter Pack ad's round "i" moves below the SAVE tag when the two would cross, so "SAVE 66%" always reads in full (UI/HUD/StarterAd.clearInfo, issue 1293); client only; off by default
	"sudsHome", -- closing Suds's naming card asks for the next cat at once, so Suds goes straight to his bed and the first customer walks in; his bubbles show after, when due (RecapController, issue 1227); client only; off by default
	"doorLead", -- while a customer's cat waits to be taken (door or counter) the floor trail leads to it with no Show me tap, and "First customer!" waits until the cat is at the door (CarryController, BubbleController, issue 1227); client only; off by default
	"jointWrite", -- cat rigs write each joint's parts from the Body frame instead of pivoting the joint Models, so a whole-cat move (an idle lift or tilt) can no longer leave eyes off the face or legs apart (Effects/CatMotion, issue 1242); client only; off by default
	"idleFlow", -- an idle cat's stretch is quick and always settles into sleep, and a sleeping cat sends up small Z's (Effects/CatIdle QUICK and THEN, CatMotion, issue 1242); client only; off by default
	"slowPrint", -- the photo camera's print creeps out of the back slowly like a Polaroid, developing from dark to white, and the wipe back to the spa waits for it (Effects/PhotoFx, BubbleWipe, issue 1252); client only; off by default
	"carrySize", -- a cat picked up by the player or a helper keeps the size it had waiting (CounterRules.CAT_SCALE) instead of growing in the arms (CarryController, HelperFetchController, Effects/Carry, issue 1266); client only; off by default
	"rinseSlow", -- the rinse takes longer (a foam puff shrinks as it soaks and pops after 0.28 s of spray to itself) and the shower is held the right way up, grip down the screen and head spraying down; the spray is shared by the puffs in reach and a finger held still keeps spraying, so the whole rinse takes about twice as long (ScrubController, Spa/ToolOnCat, issues 1273 and 1313); client only; off by default
	"bubbleSides", -- the wash tub's clear bubbles start in the water's outer ring and never on the camera's side, so none pops up in front of the cat's face (Effects/TubLife, issue 1275); client only; off by default
	"petWalk", -- a following pet walks instead of gliding: it faces its way, steps its legs in a walk, trot or gallop with a small bob, and breathes and swishes its tail standing (Effects/PetGait, PetController, issue 1279); client only; off by default
	"tubSplash", -- a cat hopping onto the tub seat lands with a small water splash, and with Reduced Motion takes the seat size at once; a washed cat shrinks back to its waiting size over the hop out (Effects/Carry, Effects/CatWalkOut, issue 1296); client only; off by default
	"staffClear", -- a helper carrying a loaf holds it out along the arms, clear of their head and hair, at most a little past the hands (Effects/StaffCarry, issue 1322); client only; off by default
	"washHome", -- when a helper's wash ends, their step in, lean and sideways arms ease back over about half a second instead of jumping back to the stand in one frame (Effects/CustomerMotion, issue 1343); client only; off by default
	"rollBurst", -- when the pet roll stops, a gold burst of rays and a soft glow show behind the won card, with three small sparkles; Reduced Motion or Less sparkle shows the glow only (Effects/RollBurst, issue 1246); client only; off by default
	"sleepSmooth", -- a sleeping cat's Z's hang above its head's top in the head's size, show over the cat from every side and fade in and out instead of popping; an idle cat's pose changes start from where it is mid-blend, take longer into and out of sleep and ease more softly (Effects/SleepZ, CatIdle, CatMotion, issue 1384); client only; off by default
	"headLook", -- a helper carrying or scrubbing, the builder hammering and a customer whose cat's heart ran out tip their head down as meant; they tipped it up, since the looks were written with the wrong sign (Effects/StaffPose, CustomerPose, CustomerMotion, issue 1322); client only; off by default
	"walkTurn", -- a customer faces the way they walk: stepping up the line or back they turn to the travel as they set off and to the counter as they arrive, the walk easing in and out over the turns, and a leaving customer turns before walking off; no more sideways or diagonal slides (CustomerWalkController, WalkRules, Effects/CustomerLeave, issue 1507); client only; off by default
	"buildMoment", -- a finished build gets a short moment: the camera eases over, a copy of the builder hammers with dust, the build fades in with a sparkle and the camera eases back; a tap skips it; never in the wash, before the tutorial ends or with Reduced Motion; build timers unchanged (Effects/BuildMoment, issue 1570); client only; off by default
	"introFollow", -- the opening camera rides along with the truck, turns to the box as it tumbles out, swings to an angle with the box and the player both in the picture, holds, and goes back to the player; a tap skips it (Effects/TruckDrop, OpeningScene, issue 1572); first session; client only; off by default
	"printTick", -- the photo step prints a small card that ticks out of the back of the camera in a few small steps and stays there, instead of a big card that stuck out of the lens side and dropped (Effects/PhotoFx, issue 1584); client only; off by default
	"legTuck", -- a loafing or sleeping cat keeps its legs straight and drawn up into its lowered body instead of folded flat forward and back, which read as loose pieces beside a cat lying face down (Effects/CatIdle, CatMotion, issue 1595); client only; off by default
	"catLate", -- a cat part that reaches the device while an idle pose holds the cat lifted or tilted is brought into the cat's moved frame, so no dirt block or piece is left beside the cat (Effects/CatMotion, issue 1595); client only; off by default
	"buySound", -- spending coins gives one soft low coin pop and a refused ask (the server's "Can't ... yet" toast) one soft low pop, both from files we already have (Audio/BuySounds, issue 1547); client only; off by default
	"tapSound", -- a tap on any button gives the soft click we already have, unless the tap opens or closes something, which keeps its own sound (Audio/UiSounds, issue 1548); client only; off by default
	"catRest", -- a cat is put back as built before it is copied or hopped (the carrier set down on the counter, a customer leaving with their cat, the walk out after a wash, the happy hop), so no copy keeps half a pose as its rest: no eyes left part shut or off the head, no cat left sunk or hovering (Effects/CatMotion.atRest, issue 1516); client only; off by default
	"crateTrot", -- a cat leaving its crate on the counter trots out on its own legs: it turns to the way out, walks facing the way it goes, stops, turns and then sits, in place of the sitting cat sliding and turning as it grew (Effects/CounterCrate, CatWalkOut, issue 1522); client only; off by default
	"idleLife", -- the cat stretch is one 3.2 s move (up, bow with eyes shut, rock forward, each back leg out behind, stand) in place of a held pose, and a loafing cat has sleepy eyes, a slightly low head and a slow look to each side in turn, as in Cat Cafe (Effects/CatIdle, issue 1528); client only; off by default
	"buyGuard", -- a buy button ignores a second tap within 0.6 s in the same spot (a helper's Hire then Level up, a Build window slot), so a double tap never buys twice (UI/BuyGuard, BuyGuardRules, issue 1234); client only; off by default
	"starterAlways", -- DEV ONLY: on the dev experience the Starter Pack shows from the first second of play and its clock never runs out (a fresh 72 hours when it ends), so Derek can always see and test it; the server ignores it on live by the game id (StarterService, issue 1258); never turn on for live; off by default
	"doorGate", -- the back door's prompt waits until Suds is washed (with sudsWash on), and its "Build the Cat Hotel" shows only while builds is on too, since the server refuses the build without it (ExpansionController, issue 1228); client only; off by default
	"stepPlanWait", -- at the start of a wash the top step line waits for this cat's plan (at most 0.5 s) before it shows, so it never flashes the last wash's step count (UI/HUD, issue 1229, first session); client only; off by default
	"jointParts", -- customers', staff's and the builder's joints are moved by their own parts, kept in the joint's rest frame at attach, never by the joint Model's stored pivot, so a pivot out of step with its parts can no longer leave legs or a head floating apart from the body (Effects/CustomerMotion, issue 1240); client only; off by default
	"helperSpray", -- (with helperWash) a helper washing at their stand stands a step back and sprays the cat with Model-Agent's foam and rinse sprayer instead of reaching for it: foam, water, warm air; no touching and no back and forth (Effects/HelperWash); client only; off by default
	"washSettle", -- a helper who starts washing while still easing home from a fetch is put home at once, so the ease never fights the wash pose (HelperFetchController); client only; off by default
	"washSolo", -- the wash screen hides every spa figure at once and each frame (counter cats, helpers and their cats, leaving customers, pets) and hushes the shop's 3D sounds away from the tub (WashScreenController, issue 1268); client only; off by default
	"helperStats", -- each hired helper's row says what their level gives ("Lv 2 · +5% speed, 28% coins") and in green what the next level adds, their round picture stays inside its ring, and the level up notice says the gain (HelperViewRules.statText, issue 1248); off by default
	"ownerPickup", -- the customer whose cat is taken waits by the door, the clean cat walks back to them, a heart pops and they leave happy with it (Spa/OwnerPickup, issue 1247 part 3); client only; off by default
	"mudTurnNow", -- while still scrubbing, the cat turns the moment the side in view has no mud left, with no need to let go (ScrubController, ScrubRules.sideClean, issue 1265); client only; off by default
	"counterPills", -- each cat on the counter gets its own Take cat pill centred over it, and a tap or click on the cat itself takes it (CarryController, PromptController, issue 1263); client only; off by default
	"petBreakdown", -- the Pets window says what each pet does in words: every tile "+40% tip money" and "+30% helper coins", each slot row "Clover gives +5% tip money", and a line over the slots adding up what the pets give now (CrateViewRules.tileLines and totals, issue 1249); client only; off by default
	"clawSnip", -- the claw step as taps: the camera moves in on each front paw, a yellow dot on each claw, a tap snips one at once and the bar fills a claw at a time (ScrubController, Spa/WashView, ClawSnipRules, issue 1262); client only; off by default
	"bowGuide", -- the bow step shows one bow, the player's best tier, and a see-through copy on the cat's head with a pulsing yellow outline where it goes; the first bow step after an upgrade pops the new bow in with "New bow!"; the step says "Drag the bow to the yellow outline" (Spa/BowGuide, issue 1243); client only; off by default
	"benchSix", -- once the tutorial is over the bench holds 6 customers whatever is built, and the heart bars after the first 10 minutes run shorter (90, 85, 75, 65, 60 s by rarity) so the line turns over more often (SpaRules.benchOn, HeartRules.SHORT_SECONDS, issue 1247); off by default
	"washPause", -- while the player's own tub holds a cat they are washing, every waiting heart bar stands still and the cards show it held (SpaService.tickHearts, HeartRules.fill, issue 1247); off by default
	"fetchWalkHome", -- a helper back from a fetch walks the last gap onto their stand spot at a calm walk, facing the way they go, instead of gliding it in 0.3 s (HelperFetchController, issue 1309); client only; off by default
	"foamStick", -- the scrub's soap goes on the cat: small foam blobs at the scrubbed spot on the fur, welded to the body so they move with the cat, gone a few seconds later or when the cat shakes, instead of foam particles hanging in the air (Effects/FoamStick, issue 1245); client only; off by default
	"meterFresh", -- a new cat's wash meter opens on its empty first step instead of flashing the last cat's "Squeaky clean!" for about 2 s (ScrubController startCat, issue 1317); client only; off by default
	"crateCorner", -- a crate the player holds waits against the side wall between the Pawdicure stand and the front window, out of the middle of the spa (SpaLayout SpotCrateCorner, issue 1246); client only; off by default
	"crateTip", -- the first crate a player ever gets (no pets yet) shows a bobbing gold arrow, a gold glow and "You got a crate! Walk to it and tap Look inside" until it is opened (CrateController, issue 1246, first session); client only; off by default
	"petRoll", -- opening a crate plays a side scrolling strip of pet cards that slows and stops on the pet the server picked, the cards beside the stop never rarer than it (no near miss), the same 2.4 s for every pet; tap to skip after the first opening (UI/PetRoll, RollRules, issue 1246); client only; off by default
	"catStash", -- the 20 moreCats cats' models and the Build pieces wait in ServerStorage until a line, a save or a placed piece needs them, so clients join faster and hold less (AssetStashService, issue 1329); server only; off by default
	"helperTubLabel", -- carrying a cat at the Second, Third or Fourth Tub (the helpers' tubs) shows a "Helper tub" label (or "Hire a helper to wash here") instead of the carry prompt that sent the cat to the player's own tub (Spa/HelperTubLabel, issue 1335); client only; off by default
	"checkinPlus", -- Design's better check in card: coins that grow each card (x1 to x2.5), the Cute crate, a Lucky Hour of double wash coins, the next bow, two crates and a Star crate on day 7 (CheckinRules, CheckinService, issue 1286); needs checkinCard; off by default
	"washShowHow", -- when a wash step has gone a while with no progress (4 s before the first stroke, 6 s after), a see-through finger dot with the step's tool plays the motion over the cat: circles to scrub, strokes to brush, a tap on the camera (UI/HUD/ShowHow, ShowHowRules, issue 1232); client only; off by default
	"oddsLook", -- every odds sign is a percent badge, not a dice, and the "good" crate is called the "Cute crate" wherever a player reads it (Icons.oddsIcon, CrateRules.goodName, issue 1239); the save keeps the kind "good"; client only; off by default
	"boxTip", -- the opening's tip line shows "1/3 Open the box" once the box has landed, then "2/3 Pick him up" and "3/3 Wash him" (OpeningController, issue 1230); client only; first session, so off by default
	"crateRug", -- Model-Agent's corner set (a paw print rug and two starred posts with bunting) under a held crate at the side wall spot (CrateController, issue 1246); client only; needs crateCorner; off by default
	"moreCats", -- Model-Agent's 20 new cats join the line, the chance board and the Index, 30 cats in all; only once all their models are in (CatRules.roster, issue 1274); odds per rarity unchanged; off by default
	"buildCatalogue", -- the Build window's new builds: Front Garden, Counter tiers 1 to 4 and the Decor rows, each standing in the plot once built and adding a little to tips or heart bar length, capped at +20% and +30% (CatalogueRules, CatalogueService, issue 1374); needs builds; off by default
	"leadFirstOnly", -- the trails to the cat to take (doorLead) and to the tub show only until the first session's tutorial ends, not on every carry (CarryController, OutdoorWalkService sets TutorialDone, issue 1383); first session, so off by default
	"noBuildPads", -- an unbuilt station or tub leaves its spot empty: no build pad with its name, price, cones and planks; it is offered in the Build window only (StationService, issue 1387); server only; off by default
	"doorSign", -- the Build catalogue's Spa Sign over the door in three tiers (wood, neon, gold): each tier moves 5% more of every customer roll one rarity up, shown on the chance board, the Index and the line (CatalogueRules, CatRules.shifted, issue 1374); needs buildCatalogue; off by default
	"rinser", -- the Build catalogue's Rinser on each tub in four tiers (hand jug, hose, rain shower, spa jets): the hand rinse goes 5, 10, 20 or 30% faster, the most any builds give (CatalogueRules.speed, CatalogueService sets RinseSpeed, ScrubController, issue 1374); needs buildCatalogue; off by default
	"towelRack", -- the Build catalogue's Warm Towel Rack: +10% tips on a cat that needed drying, inside the +20% tips cap (CatalogueRules, SpaService, issue 1374); needs buildCatalogue; off by default
	"groomingRoom", -- the Build catalogue's Grooming Room: +15% coins on Rare, Epic, Legendary and special cats (CatalogueRules.pay, SpaService, issue 1374); needs buildCatalogue; off by default
	"cafeCorner", -- the Build catalogue's Cat Cafe Corner: the next customer walks in a second sooner (never under 2 s) and waits 10% longer, inside the +30% bar cap (CatalogueRules, BuildRules.refillSeconds, issue 1374); needs buildCatalogue; off by default
	"sunDeck", -- the Build catalogue's Rooftop Sun Deck (45,000 coins, 20 h): the tip jar fills 25% faster while the player is away (CatalogueRules, BuildRules.jar, issue 1374); needs buildCatalogue; off by default
	"leaveCleanup", -- server memory: an old character is destroyed a few seconds after it is replaced or its player leaves, and the Player object half a minute after leave, once the save is released (shared/LeaveCleanup, LeaveCleanupService, issue 1395); server only; off by default
	"splitTests", -- the master switch for split tests and the holdout: with it on, each player gets a group (A or B by user id) tagged on every onboarding funnel step, and a split whose own switch is on turns its feature on for one group only; never a price or odds (SplitRules, SplitService, SplitController, issue 1398); off by default
	"holdout", -- with splitTests on, 1 new player in 10 sees SplitRules.HOLDOUT_SWITCHES as off for their first week, tagged H (Growth: only from about 300 new players a day; issue 1398); off by default
	"splitStarterLook", -- split test: starterStrip (the Starter Pack ad's item strip) on only for group B (SplitRules, issue 1398); needs splitTests; off by default
	"splitStarterClock", -- split test: starterNoClock (New player offer instead of the clock) on only for group B; one split per step, so it waits while splitStarterLook runs (SplitRules, issue 1398); needs splitTests; off by default
	"splitShowHow", -- split test: washShowHow (the wash show-how finger) on only for group B (SplitRules, issue 1398); needs splitTests; off by default
	"sceneSkip", -- each skippable scene logs scene_skip with its name, the seconds watched and the split tag; for now the crate's pet roll (SceneSkips, SplitService, issue 1398); off by default
	"ownerTest", -- owner test mode: in Studio, or for the group's owner on the dev experience only, Buy grants at once with no Roblox prompt and no Robux (a TEST receipt never stored, a pass for the session only, a TEST notice); never on live (OwnerTestRules, OwnerTestService, issue 1397); off by default
	"liveEvents", -- live events: every server reads the events list (the events workflow) once a minute and runs each event on the server clock, with capped free effects (2x coins at most, adding to Lucky Hour) and a banner under the coins (EventRules, EventService, UI/EventBanner, issue 1399); off by default
	"showHowClear", -- the wash show-how finger hides while any window is open (the Cat Index, the shop) and waits again once it closes, so it never sits over a window's tabs (UI/HUD/ShowHow, ShowHowRules.covered, issue 1375); needs washShowHow; client only; off by default
	"shadowTrim", -- no shadow from a dirty cat's mud, tangle and fluff pieces or from any part under 1 stud on its longest side, on the model templates and the street, so the shadow pass draws less; the part count stays the same; the switch off puts exactly those shadows back (ShadowRules, ShadowTrimService, issue 1432); off by default
	"indexScroll", -- the Cat Index's grid scrolls inside the window when its rows are taller than the screen (30 cats on a phone), and the card stays under the coin pill (UI/CatIndex, IndexScrollRules, issue 1459); client only; off by default
	"inkReach", -- the thick ink outline of menuContrast3 reaches the three buttons that are not on a window card (Suds's "Show me", the recap's "Next cat", the shop info card's "Close"), and the shop's "Owned" turns the deeper tick green; needs menuContrast3 on (UI/ButtonInk, issue 1463); client only; off by default
	"hudRead", -- the HUD's done ticks (the wash pips, the step list, the quest tracker) take the deeper tick green, and the step list's rows are wider with words that wrap, so "Drag the bow to the yellow outline" is not cut on a tablet (UI/Kit, HUD, issue 1462); client only; off by default
	"petsRead", -- the Pets and Helpers windows' words read on a phone with dev's switches on: a pet tile too narrow for "+30% helper coins" says "+40% tips" and "+30% helper", the line over the slots is ink, the gain lines are a deeper green and the "+" on an empty slot sits on a deeper green (UI/PetsWindow, Kit.gain and Kit.plusBadge, CrateViewRules.READ_FLAG, issue 1461); client only; off by default
	"plainWords", -- easier words for a young audience on the 13 lines the reading level audit picked: "Verify" is "Check", "Want a heads up?" is "Want a reminder?", the check in, crate, shop info, pets and reset lines in shorter sentences (PlainWordsRules, asked for where each line is shown, issue 1445); off by default
	"saveKeep", -- a save entry this server does not know (a newer server's cat, build item or hotel stay) is kept in the save instead of erased (issue 1469)
	"coinBand", -- on a short phone a tall window's X stood on the coin pill: the pill steps away while that window is open and the window's title band shows the coins (issue 1464)
	"petOddsRead", -- the crate's pet chance list: pictures fit inside their circle, a pet not owned yet draws as a near black shape of itself, and a narrow row's boost still says what it gives ("+5% tips", never a bare "+5%") (UI/CrateWindow, CrateViewRules.ODDS_READ_FLAG, issue 1500); client only; off by default
	"oddsCorner", -- the odds button on the Quests weekly crate and the check in's crate is a small deep green "%" badge in the top right corner of the crate picture, with a tap area of at least 44 real px (UI/OddsBadge, issue 1501); client only; off by default
	"toastTop", -- with toastMiddle: the notice bubble sits at the top middle of the screen (under the top bar, below the wash meter and the coin pill when they share its column) instead of over the player's head, and shows 3 s (1.5 s when another waits) instead of 5 (2.5); the queue keeps two notices from overlapping (UI/ToastCard, UI/init, issue 1513); client only; off by default
	"greenWords", -- the shared green button's white words get a thinner dark green outline (2 px, 1F6B34) in place of the thick ink one, so the hole of an O, a or 0 reads as calm green and not a bright blot (UI/ButtonInk, Window.button, issue 1520); client only; off by default
	"crateMenu", -- a held crate is not placed in the spa (no prop, rug, pill, arrow or glow): a red "!" sits on the Pets button (More shows its dot when Pets is in the tray), the Pets window has a crates row ("2 crates to open", Look inside) that opens the crate window with every chance shown, and the first crate's line says "You got a crate! Open it in Pets"; nothing opens by itself (CrateController, UI/PetsWindow, HUD/SideButtons, issue 1518); client only; first session, so off by default
	"questTabs", -- the Quests window as two tabs in one column: Today (sky blue) and This week (lilac), each with its reset line ("New quests tomorrow", "New week in 3d 4h"); white cards with an ink edge, smaller quest pictures on a soft tile of the tab's colour, and the weekly crate at the top of This week with one bar and "2 of 4 weekly quests done" in place of the pips (UI/QuestBook, QuestViewRules, issue 1519); client only; off by default
	"buildRead", -- the Build and Upgrades lists read at a glance (issue 1508, Derek 2026-12-02: "hard to see what actual image for thing I am building is and its also hard to tell what they give"): pictures about half again as big on a sky blue tile with an ink edge, an ink card edge and a green line that says what the thing does ("+2 coins on every cat you wash"), with the price and time left on the line below (UI/BuildWindow, BuildViewRules.READ_FLAG, doesOf, restOf); client only; off by default
	"carrierOneCat", -- with counterCrate: a waiting customer's carrier gives up its own cat once the cat on the counter sits (2 s after CounterReadyAt, or at once for a customer drawn at their place), since each device hides that carrier from the set-down until a leave; a leaving customer's carrier holds only the packed cat; about 111 parts fewer per waiting customer (CounterRules.spareWait, FigureService, issue 1475); off by default
	"starterStay", -- the Starter Pack ad never hides while the offer is open and no wash or window is up (issue 1510, Derek 2026-12-02: "sometimes starter pack on side dissapears"): over a counter card or cat it turns see-through and takes no taps instead of hiding (with starterClear), and when it does not fit under the quest tracker it sits beside it (HUD/StarterAd, StarterViewRules); off by default
	"clawClear", -- the claw step made plain (Derek, 2026-12-02: "because of the water makes it hard to see the trimming claws and its not working that well"): in the paw close-up the tub water, foam, bubbles and stream are hidden on this screen, each long claw glows through whatever is in front of it, a ring round the paw replaces the dot that sat on the claws, and a tap snips the long claw nearest it, anywhere in the ring (ScrubController, ClawSnipRules, issue 1512); needs clawSnip; client only; off by default
	"bowFront", -- the bow step's bow in plain sight (Derek, 2026-12-03: "bow is hard to find on placing bow step make it not in the corner"): the bow to drag sits in the middle of the lower screen in front of the tub, on every screen size, bobs a little and has a pulsing yellow ring behind it (Spa/BowFront, BowFrontRules, issue 1521); client only; off by default
	"stepHint", -- one "what to do" hint for every wash minigame (Derek, 2026-12-03: "show what to do for the firs time each minigame or if they don't do anything for a couple seconds incase they stuck/lost"): the show-how finger also covers the lather, the rinse and the bow drag, comes with a few words, shows 0.8 s into a minigame the player meets for the first time this session and after 3 idle seconds from then on, never while a finger is down (UI/HUD/ShowHow, ShowHowRules, issue 1521); needs washShowHow; client only; off by default
	"buildTrack", -- builds wait for a tap (issue 1511, Derek 2026-12-02: "when its completed just highlight it green to be ready to complete and have the person click it to finish building"): a build whose time is up leaves its slot, so the builder is free, and waits in the save until the player taps its pill on the left (RequestCollectBuild); the start notice reads "Started building: Second Tub"; off, waiting builds are built by themselves (BuildService, BuildReadyRules; the pills are HUD/BuildTracker); needs builds; off by default
	"petPerks", -- pets do more than tip money (issues 1503 and 1504, Derek 2026-12-02: "make it so pets do more then just + money amount can do + rare customer %"): a pet beside the player adds its own mix of rarer customers, patience (longer heart bars), quick hands (the scrub, lather and rinse go faster) and faster helpers, times its star, each kind capped (PerkRules; SpaService, WorkerService, CatalogueService set the shown chances and HandSpeed, ScrubController); tips stay as they are, so no pet gives less; needs pets; off by default
	"indexMilestones", -- Cat Index milestones with permanent bonuses (issues 1505 and 1506, Derek 2026-12-02: "give permanent bonuses to things on top of rewards for hitting milestones ... overall index and per section"): each rarity tab pays at half way (coins or a Cute crate) and gives a bonus for good when all are washed, and the whole Index pays at a third, two thirds, five sixths and all; shares of the roster in play, so new cats move them; claimed with a tap (RequestClaimIndex), once per save, kept for good; the bonuses share the pets perk caps (IndexMilestones, IndexService, PetService.perks); replaces the 100 coins for a full Index; needs catIndex; off by default
	"localCustomers", -- (issue 1579) each device builds its own customers whole from the server's records: no customer parts replicate
	"flatCustomers", -- (issue 1579, step two) with localCustomers: the records name the flat townsfolk models and each device draws them with Effects/CustomerFigure, every part from one ground frame in one write (Spa/FlatFigures)
	"figureWatch", -- (issue 1579) each device measures its customers and the server counts the split ones for tools/opencloud/figure-watch.sh
	"counterSeat", -- (issue 1595, Sync-Agent on dev 2026-12-03: when the line shifts a counter cat swings about 4 studs out past the counter front) a cat that sits on the counter is put back on it every frame of its customer's walk, on the straight line from where it sat to its new spot, so it slides along the counter and never rides the customer's pivot round in an arc (CustomerWalkController.slideCounterCat); needs counterLine; off by default
	"dayEvents", -- (issue 1576, Derek 2026-12-03: "add random day events that show the ongoing one with a timer") a day event runs for 2 h of every 3 h block from 00:00 UTC, the same on every server from the clock alone (DayRules, DayService): Lucky Day (Rare and rarer customers twice as often, never past 60%, and every shown chance reads it), Big Tips Day (+50% tip on a hand wash), Quick Wash Day (hand steps a quarter quicker) and Bow Day (bow coins twice); none touches a crate or a helper; the screen line is Design-Agent's half under the same switch; off by default
	"firstPointer", -- the save remembers which wash steps and spa tasks the player has started (save.met, RequestStepMet, Player attribute MetSteps), so the show-how pointer can show on the first meeting of each step ever and stay until they start (MetService, MetRules, issue 1583; the pointer itself is Motion-FX's half in UI/HUD/ShowHow); off by default
	"bigSteps", -- (issue 1594, Derek 2026-12-03: "everything should at least be 10% can make it more expensive if needed for balancing") every bonus the game shows is +10% or more, with prices to match (Design, tuning section 17): the Counter +10/20/30/40% tips, decor in tens, the Spa Sign 10/20/30%, the first two Rinsers 10 and 15% (CatalogueRules.BIG_PERKS, BuildRules prices); pet tips 10/15/20/30/40% and every extra pet perk a ten or more (CrateRules.BIG_BOOST, PerkRules.BIG_PETS, BIG_CAPS); the Cat Index permanent bonuses +10% each (IndexMilestones bigShare); helpers 10/15/20% faster at levels 2 to 4 with level 4 the top and a helper pet cap of +50% (WorkerRules); a flip brings every old number back; off by default
	"bowAtRest", -- a bow, and the bow step's yellow outline, are put on with the cat as built instead of in whatever idle pose it stood in, so the bow sits on the head's slot and no longer beside the head by however far the head had turned (Spa/BowFit.atRest, issue 1605); needs catRest; client only; off by default
	"washClear", -- the wash screen also hides the Tools board and the Builder's board (their plain back covered the left of the view), and never keeps a part longer than 12 studs as the station's, so a plot wall beside a tub at the edge is hidden too (WashScreenController, WashScreenRules, Spa/BoardProp, issue 1605); client only; off by default
	"spaSupplies", -- spa supplies, items that are used up (issues 1571 and 1615, Derek 2026-12-03: "the idea behind having products that have uses might be a good idea"): a save holds uses of Bubble Shampoo (+25% coins on the next hand wash), Speedy Soap (that wash 30% quicker), Silk Ribbon (the next bow pays twice) and the Catnip Bubble Bomb (the next customer is Rare or better); coin packs only (RequestBuySupply), one readied at a time (RequestReadySupply), a use is spent only when it does its job (SupplyRules, SupplyService)
	"buildOrder", -- the Build list shows what can be built now first, cheapest first, then what still waits on something, cheapest first, then what is built; sorted when the window opens and kept while it shows (issue 1648, from the dev check of 2026-12-03: the Garden at 25,000 coins stood above the Cat Hotel at 1,500; BuildViewRules.order and arrange)
	"dailyThree", -- (issue 1580, Derek 2026-12-03: "try and have only 3 dailies and 3 weeklys") a new day draws three daily quests, not two; a day already drawn keeps its quests (QuestRules.dailyCount); the Quests menu with the weekly crate at the top is Design-Agent's half of the same issue; needs quests; off by default
	"quietNotices", -- (issue 1590, Derek 2026-12-03: "remove the bubble popups for doing a lot of actions like starting building just adds bloat") notices that only confirm what the player just did are not sent: a build started or finished on their tap, a tool or bow bought, a helper hired, a pet fused, a crate bought, a saved Finish now used, the back door opened (NetService.done, NoticeRules); refusals, surprises and rewards with no other sign still show; off by default
	"awayCoins", -- (issue 1568, Derek 2026-12-03: "Also shows the money earned offline (we should do that)") on join the coins the spa earned while the player was away show once under the coin pill, "+1,240 while away": what the helpers put in the tip jar plus what the window cats paid, summed by the server on the Player attribute AwayCoins (AwayRules, AwayService; the HUD tag and HudController); the window cats bubble is left out then; adds no coins; off by default
	"scrubReach", -- (issue 1606, Sync-Agent on dev 2026-12-03: "the last 40 percent of the scrub is mud on the back paws at the water line ... the brush step started at 13 percent ... strokes stayed at 0 percent") the sponge on the leg just over the water also reaches the paw mud under it (ScrubRules.reaches), the tub water is see-through on this screen while such mud is left, the next step's bar opens empty when a held press rubs on into it, and in the close-up a press beside the cat scrubs once it slides onto him (ScrubController); off by default
	"calmStart", -- (issue 1604, Sync-Agent on dev 2026-12-03: "The Starter Pack ad shows from second 1, before step 1 ... cards open by themselves") a calm first minute: the Starter Pack offer and the like ask wait until the tutorial's time is up and the first cat is washed (CalmRules.settled; 10 minutes of play at most), starterAlways on dev no longer skips that wait, and a card from the ask queue (check in, the like ask, the tips) waits until the player stands still (StarterService, LikeAskService, AskController); off by default
	"guideQuest", -- (issue 1581, Derek 2026-12-03: "a rotating quest which should guide the player ... in an order of progression") the guide quest: one step at a time through the game in Design-Agent's order (GuideRules.STEPS: Wash 3 cats, Hire Jo, the Sponge, the Second Tub ... the Garden, then Wash N cats for ever), kept in the save (save.guide); a step done pays its coins at once with a notice, a state step an old save already did is skipped, and a step whose switch is off is never shown (GuideService; the current step is the Player attributes GuideAt and GuideCount for the side panel, Design-Agent's half); off by default
	"crateRowFit", -- the crate's chance list fits a small phone: where a rarity pill and the boost cannot share the line under the name, every row shows its rarity as a round gem in the rarity's colour (the picture's frame has it too), and "N more" is left off a boost line it does not fit, so no boost runs over the chance or past the card (issue 1599; shared/CrateViewRules, UI/CrateWindow); client only; off by default
	"windowRefit", -- a window that is open when the screen changes size (a phone turned, a desktop window resized) takes the new screen's scale and is placed again at once; before, it kept the old screen's scale and could sit mostly off the screen until it was opened again (Sync-Agent's run on dev 3bdf1688; UI/Window); client only; off by default
	"scrubWear", -- a mud patch fades as it is rubbed, so every pass shows (ScrubRules.wear, issue 1691); client only; off by default
	"turnWait", -- the cat does not turn away on a lift while mud the player can see is part rubbed (ScrubRules.workingOn, issue 1691); client only; off by default
	"checkinTap", -- the Check in card never opens by itself: a red "!" on its button and a tap (CheckinViewRules, issue 1604; Design-Agent: "no menu opens by itself is the rule"); client only; off by default
	"boardFade", -- a board between the camera and the player turns see-through (BoardFadeRules, issue 1687); client only; off by default
	"crateBanner", -- (with questTabs) the Quests window's weekly crate is a small banner in the tab row, right of "This week": its picture with the chances badge, a bar and "2/5" ("Got it!" once taken); the crate card over the list (dailyThree) and in the week tab goes, so both lists start at the top (issue 1738, Derek 2026-12-04: "move weekly crate progress to banner to the right of this week not directly at top its too annoying"; UI/QuestBook); client only; off by default
	"dayTheme", -- (with dayEvents) the day event's line in the game's gold and ink, up in Roblox's top bar row in the middle, never swapping to the next event, and in a gap "Next event in 4m" with a present and no name; a calmer card with no empty gap; a small "Bow Day started!" note for a few seconds when an event starts; still hidden during a wash (issue 1736, Derek 2026-12-04: "the drop down sucks and the banner doesn't relaly fit the theme also move it a little bit more upward and don't have it flash between days"; DayViewRules, UI/DayBanner); client only; off by default
	"quickPrint", -- the photo card ticks out of the back of the camera a little faster, 1.05 s instead of 1.5 s, with the same steps (Effects/PhotoFx, needs printTick, issue 1722); client only; off by default
	"buildShow", -- the build finish moment is seen: a window open when it starts (the Build window, where the ready build was tapped) closes so the camera visit is not hidden behind it, and it plays from up to 300 studs away instead of 150 (Effects/BuildMoment, EffectsController, needs buildMoment, issue 1745); client only; off by default
	"toastUnderTip", -- with toastTop: a notice bubble drops below the tutorial tip line (the "1/3 Open the box" pill) while the tip shows, instead of sitting under it where the pill covered it (UI/ToastCard); client only; off by default
	"pickTipClear", -- the opening: "Pick him up" leaves the tip line when the scene ends any way other than the pick up (the kitten going to the tub by himself after two minutes left it over the wash step line; OpeningController); client only; first session, so off by default
	"tipTray", -- the tutorial tip pill steps away while the More tray is open, so it does not cover the tray (TipLine.setAside, issue 1598); client only; off by default
	"foamBuild", -- the soap builds up on the cat as lather: a scrub near a foam blob grows it into a clump instead of adding a ball beside it, blobs stay until the shake or the photo, and each sits mostly in the fur so only a low dome shows, not a ball in front of the cat (Effects/FoamBuild, FoamStick, needs foamStick, issue 1726); client only; off by default
	"hudRoom", -- the HUD makes room for the recap card in the middle (the side buttons and the events banner step aside while it shows) and the quest tracker's count box grows to fit its words (UI/init, HUD/QuestTracker, issue 1598); client only; off by default
	"petsTidy", -- the Pets window's tiles keep room for Fuse only while some pet can fuse, so the empty strip under each tile's lines is gone, and Equip Best sits at the top right in the "Who has a pet" heading row instead of under the slots (issues 1761 and 1762, Derek 2026-12-04: "the pets cards in the pet menu are just a little too big make it so they are slightly less long" and "move equip best for pet menu closer to the top maybe top right"; UI/PetsWindow); client only; off by default
	"dayCycle", -- day events run on the short cycle: a 15 minute event, then 5 minutes with none (DayRules.lengths, DayService, issue 1736); server only; off by default
	"catPoof", -- a washed cat vanishes from the tub in a small sparkle (0.35 s) instead of hopping out and walking back; an owner or window waiting for it still gets it once it has gone (Effects/CatWalkOut, issue 1733); client only; off by default
	"revealFx", -- when the pet roll stops, the world behind the window blurs for about 1.7 s and confetti in the game's colours falls over the screen; with petCard the blur holds while the reveal card shows; Reduced Motion or Less sparkle: the blur only; opens and offers nothing (Effects/RevealFx, issue 1748, the Effects half; the centred card is the crate window's); client only; off by default
	"starSplit", -- the recap card's stars are the wash's own and a rarer cat's extra stars show as their own +N pill in its rarity colour (UI/Recap, RecapRules.starSplit, issue 1750); client only; off by default
	"liftNear", -- a taken cat's lift starts from the nearest counter cat or in front of the player when the take did not record where it sat, never from the old line's front spot across the room (CarryController.liftStart, issue 1734); client only; off by default
	"washSeal", -- the wash room keeps what it hid hidden every frame, looks for new parts every 0.1 s and hides a part added inside it at once, so carried cats never flash into the wash (WashScreenController, WashScreenRules, issue 1729); client only; off by default
	"helperMud", -- a helper's cat loses its mud in steps as the helper's bar fills (HelperMudController, DirtRules.helperLevel, issue 1763); client only; off by default
	"petCard", -- a crate pet's notice shows as the pet reveal card after the roll: the rarity big in its colour, the picture, the name, what it gives and a green Nice! button, on a dark card rimmed in the rarity's colour; it waits for the roll and stays until tapped (RevealRules, UI/RewardPop, issue 1748); client only; first session, so off by default
	"clipperSoft", -- the claw step shows Model-Agent's small cream and sky trimmer (CleanACat_Tool_ClipperSoft) in place of the grey clipper; same hold and snip; the old clipper shows when the new model is missing (ClawSnipRules.clipper, Spa/ToolOnCat.modelFor, issue 1732); client only; off by default
	"crateBuyRow", -- the Pets window's crates row also shows with no crate held while the player may buy one (Look inside opens the normal crate's window: the chance list beside the buy rows), and each buy row shows the crate's picture with how many it gives; nothing opens by itself (CrateViewRules.petsRow, UI/CrateWindow, UI/PetsWindow, CrateController, issue 1801); client only; off by default
	"bowPop", -- the "New bow!" tag no longer rides on the bow while it is dragged: once the new bow is on the cat a brief NEW BOW pill with the bow picture pops over the cat's head and fades, clear of the step and tip lines (Effects/BowPop, Spa/BowGuide, needs bowGuide, issue 1764); client only; off by default
	"settingsMain", -- (with hudTidy) Settings leaves the More tray for the fourth place of the main button grid, under Build (HUD/SideButtons, issue 1754); client only; off by default
	"indexNext", -- (with indexMilestones) the Index strip is one banner for the page: the next step's numbers, its reward with a picture and a gold Claim button beside them, and a finished section stays as "10 / 10" (IndexMilestones.banner, issue 1742); client only; off by default
	"supplyRow", -- the Supplies rows: Use at the left edge in the same place on every row, Buy at the right with a big "x10" inside it, and the held count inside its picture (UI/SupplyWindow, issue 1759); client only; off by default
	"fuseShow", -- the Pets window's Fuse button is gold and shows the trade in pictures ("x3 > star") and the heading's line of words about fusing goes (UI/PetsWindow, issue 1760); client only; off by default
	"indexBonus", -- (with indexMilestones) a Details button on the Index's "Index bonuses" line opens a row of five chips, one per kind of permanent bonus with its picture and total; only on a tap (UI/CatIndex, issue 1753); client only; off by default
	"clawRingSmall", -- (with clawClear) the claw step's ring is tighter, just round the claw tips and a little over half as wide; a tap near a claw still lands (ClawSnipRules.ringAcross, issue 1765); client only; off by default
	"askCalm", -- the first session's asks (hint bubbles, new button tips, cards) stand at least 2 minutes apart instead of 1 (AskRules.gap, issue 1814); client only; off by default
	"checkinShow", -- the Check-in card shows its gifts better: bigger pictures on a glow, the picture stays after a day is taken with a small corner tick, one plain line under each gift on what it does, and day 7 drawn as the big prize (CheckinViewRules.does, UI/CheckinCard, issue 1737); client only; off by default
	"builderRounds", -- on the owner's device the builder works round the build that runs: a copy of him walks round the station spot or site (near side, a flank, near side, the other flank), faces it, stands a moment and hammers, then moves on; the real one by the board is hidden meanwhile and shows again when the build stops; Reduced Motion: he stays by the board (Effects/BuilderRounds, needs humanBuilder, issue 1739); client only; off by default
	"helperPuff", -- with helperMud, each step of a helper's wash that takes mud off the cat drops a few mud chunks from where it went, and the last step sparkles; only within 120 studs of the camera (Effects/HelperPuff, issue 1763, the puff half); client only; off by default
	"tipToss", -- each time the tip jar's coins go up, a gold coin is tossed in a spinning arc from the front of the line into the jar, landing with a sparkle and a soft coin pop; Reduced Motion: the sparkle and pop only; the coins are the server's as before (Effects/TipToss, issue 1714, the toss half); first session; client only; off by default
	"helperTubLife", -- with tubLife on, a hired helper's wash stand comes alive while the helper washes: water runs from above the rim with a ripple, a few clear bubbles rise and pop, and the foam drifts in slow circles and bobs higher; between washes the water and bubbles go and the foam only breathes (Effects/TubLife, issue 1932); client only; off by default
	"stepCues", -- a little pink mist puffs where the finger holds on each perfume spritz (rareSteps), and a wrong tool tap at the side table (pickTool) plays the soft "not yet" sound (Effects/StepCues, Presets perfumeMist; issues 1721 and 1752); client only; off by default
	"pickupPointer", -- the guide to the cat waiting to be taken (doorLead) is a small bouncing pointer just over the cat, the game's Pointer icon pointing down, with nothing on the floor; it hides while the player is within 7 studs of the cat; Reduced Motion: it holds still (Effects/PickupPointer, CarryController, issue 1902); first session; client only; off by default
	"petReveal", -- the crate's pet reveal card is light cream with its rim, rays and glow in the pet's rarity colour, and opens a crate: the crate shakes harder and harder (longer for a rarer pet), a burst in the rarity colour (bigger for rarer) blows it open, the pet pops in and the rarity word slams in from 1.6 times its size; Reduced Motion: a short crossfade; "Nice!" and the tap to close work from the first frame (Effects/CrateReveal, UI/RewardPop, issue 1889); client only; off by default
	"jarFullFx", -- while the tip jar is full (the Player attribute JarFill at 1, Gameplay's jarFill) it gives a small wobble about its base every 2.4 s with a sparkle over its lid, until it is collected; Reduced Motion: the sparkle only (Effects/JarFull, issue 1870, the shake and sparkle part); client only; off by default
	"helperPetFollow", -- a helper's pet follows them when they walk off their stand (to the counter and back), a step behind and to the side in the pet walk, and goes back to its spot beside the stand when they are home (Effects/PetFollow, PetController, issue 1861); client only; off by default
	"buildSite", -- with builderRounds on, the builder's round puts out a small site at the build (cones at the near corners, a stack of planks, and a frame of posts and beams over a spot with nothing built yet) and he changes tool at each spot, the hammer, a saw with short low strokes, then a paint brush with long up and down strokes (Effects/BuilderRounds, StaffPose, CustomerMotion, issue 1865); client only; off by default
	"rinseLocal", -- with rinseSlow on, only the foam the shower is aimed at soaks, the nearest puffs most, and when the bar fills the foam left pops one puff at a time outward from the aim instead of all at once (ScrubController.rinseAt, RinseRules, issue 1879); client only; off by default
	"pawCarry", -- the wash hint's hand carries the step's tool: the tool sits on the spot and the hand's toes hold its lower part, so they move, press and fade as one thing instead of the tool floating beside the hand; a tap or a drag keeps the bare hand; needs showHand (UI/HUD/ShowHow, issue 1719); first session, client only; off by default
	"badgeHammer", -- while a build runs, every 4 s a little hammer shows at the Build button's badge, taps the in-progress picture twice (it dips on each hit) and fades; the ready tick gets none; Reduced Motion: no hammer (Effects/BadgeHammer, issue 1757); client only; off by default
	"counterHop", -- when the line steps down, a cat sitting on the counter eases out and in and makes one small hop to its new spot instead of sliding at a steady pace; Reduced Motion: the eased slide only; needs counterSeat (Effects/CounterHop, issue 1725, the counter cat's half); client only; off by default
	"stretchSoft", -- a cat's stretch is a shallow play bow as in Cat Cafe: it tips about 15 degrees instead of 26, the back legs stay straight under the tip, the head looks ahead and the body no longer rises (Effects/CatIdle, needs idleLife, issue 1802); client only; off by default
	"buildNudge", -- a finished build pinned at the top of the Build window wears a gold edge and a paw that bobs toward "Tap to finish", so a player who opens Build to start something else is pointed at finishing the last one first (issue 1744, Derek 2026-12-04: "point them towards pressing complete on it"); one pointer, a picture and no words, nothing pressed for them; still with Reduced Motion (UI/HUD/BuildTracker); needs buildTrack and buildPin; client only; off by default
	"busyOffer", -- the Build window shows one calm line while the one builder is busy and a build waits on it: the two builders picture, "Your builder is busy", "A second builder builds 2 at once" and a See button that opens the Shop at the Second Builder pass (issue 1741, Derek 2026-12-04: "possibly prompt players to buy the 2nd builder pass ... when they go to do that"); a line in a window the player opened, no pop-up, no timer, no price change and nothing bought outside the Shop; gone for a player with the pass (BuildViewRules.busyOffer, UI/BuildWindow, BuildWindowController); client only; off by default
	"finishPill", -- (issue 1755, Derek 2026-12-04: "on outgoing builds this is where you can add skip times for robux" and "don't use bubbles like this aroudn the shop it adds bloat") with finishNow, buildPin and buildWindow: a running build's pill in the Build window has one button beside it, a picture with "Finish now" and Roblox's price (or "Use saved finish", spent on a second tap), and the board's and hotel door's Finish now prompts are gone; the server no longer asks the player to stand by the board for it
	"fiveStars", -- (issue 1751, Derek 2026-12-04: "make getting 5 stars actually difficult so that people want to chase the 5 stars ... and make the system like #/5 stars") with heartBar: a wash's score is out of 5, one star each for finishing, a steady pace (20 s a step), a quick pace (12 s), picking the cat up with half its heart bar left, and all of those at 8 s a step; pay is x1, 1.05, 1.1, 1.2 and 1.4 by score and a 5 star wash doubles the tip; the card reads N/5 with the missed stars shown as their pictures, a rarer cat's extra stars stay their own +N, and Suds and a new spa's first two customers always get 5/5 (FiveStarRules)
	"mudSight", -- (issue 1828) a mud patch counts as facing the camera only when a press on it could reach it (a ray from the camera to the patch hits the patch or the cat within the sponge's reach of it), so the cat no longer keeps mud behind his head or body out of reach; and rubbing that clears nothing turns him a quarter, then lets the rest of the mud come off, so a scrub can never stick (ScrubRules, ScrubController); client only
	"starterSolid", -- the Starter Pack ad never fades and never steps aside for a counter card or its cat: it is solid and takes its tap all the time it shows, on every screen (issue 1578, Derek 2026-12-04: "the starter pack still randomly grays out not sure why"; the counter check of starterClear and starterStay was the only thing that greyed it; HUD/StarterAd, StarterViewRules.yields); client only; off by default
	"waitSign", -- a "Waiting for owner" sign (Model-Agent's CleanACat_Prop_WaitingSign: a pink door and a gold key) stands on the pavement in front of every spa nobody has, and goes the moment a player takes the plot (issue 1773, Derek 2026-12-04: "have a for rent or waiting for owner sign on it so that people don't get confused"; Controllers/WaitingSignController, WaitingSignRules); client only, nothing saved; off by default
	"hotelMenu", -- (with catHotel and buildWindow) the Cat Hotel door's prompt reads "Cat Hotel · See in Build" and a tap opens the Build window on the right tab with the Cat Hotel's row lit in gold and scrolled into view, instead of starting the build from a plain bubble at the door (issue 1717, Derek 2026-12-04: "if someone clicks on the hotel door area maybe make it so it opens it up in the build menu with it highlighted so they can see where to build it from"); the build starts only from the window's own Build button; opens only on the player's tap (ExpansionController, UI/BuildWindow.light); client only; off by default
	"recapControls", -- the phone's thumbstick and jump button hide while the full recap card shows in the middle of the screen, as they already do for the side card, so they no longer sit over its lower corners and hide the rarity and New! tags at 667x375 (issue 1813); they come back when the card closes (UI/init syncControls); client only; off by default
	"showLit", -- (with menuOnly and buildWindow) a guide card's "Show me" that opens the Build window opens it on the row the card is about, on its tab, lit in gold and scrolled into view: New soap lights Bubble Soap, Wet cat the Dryer, Let's build the Brush Table, Before you go the VIP Room or Third Tub (issue 1811: "Show me points at nothing"); the player still taps Buy or Build themselves; first session (MenuRules.rowFor, BubbleController, UI/BuildWindow.light); client only; off by default
	"buildTabPics", -- (with buildTabs) each tab of the Build window wears a small round picture (a tub for the builds, potted plants for Decor, the Pro Brush for Upgrades, all pictures the game already has) and the Build tab reads "Buildings" (issue 1716, Derek 2026-12-04: "add icons/images to the sections of build menu to be easy to find like for build swithc to buildings"); (BuildTabRules.PICTURES and .label, UI/BuildWindow); client only; off by default
	"bowTable", -- the bow step's bows sit on a little side table beside the tub (Model-Agent's CleanACat_Prop_BowTable) instead of floating: one bow on the middle stand, three on a stand each, at scale 1 with a wider tap box and a pulsing yellow ring, and bowFront's floating spot is not used while it is on (issue 1720, Derek 2026-12-04: "add a little table on the side of minigame scene with the bow on it so they can grab off that instead of it floating"; Spa/BowTable, BowTableRules); client only; off by default
	"guideSmall", -- the guide quest's counting goals are smaller, in place, with their pay scaled so coins a cat stay about the same: wash 2 for 15 (was 3 for 20), wash 5 for 20 (was 10 for 40), 2 bows for 20 (was 3 for 30), wash 20 for 100 (was 50 for 250), then 25 and 25 more each round up to 100 (was 100, +50, up to 500); no step is added or removed, so a save's place stays valid (issue 1746, Derek 2026-12-04: "keep it to smaller numbers so people feel the progress"; GuideRules.SMALL, GuideService, GuideController); server pays; off by default
	"spaTidy", -- a less crowded spa (issue 1756, Derek 2026-12-04: "spa feels a little crowded not need for the tools wall and the extra tub is a full size tub it should be a helper size tub and not even show until you have the next helper"): while tools and builds are bought in the Build window (menuOnly, buildWindow) the Tools wall and the Builds board are not placed; a built Second, Third or Fourth Tub draws nothing by itself, the helper's own stand being the helper-size tub; the helpers' stands move along the back wall away from the Cat Hotel door and out of the corner (SpaLayout.TIDY_SHIFT, StationService, WorkerService, ToolsBoardController, BuildBoardController); nothing saved; off by default
	"indexSpecial", -- (with indexMilestones and specialVisitors; issue 1743, Derek 2026-12-04: "special has no milestone for index fix that and make the rewards good") the Cat Index Special page gets steps of its own, half and all of the special visitors' cats, paying coins and Cute crates (2,000 and a crate, then 10,000 and 2 crates; no permanent bonus), and the coin steps on the other pages pay more (Common half 500, Uncommon half 1,000, Epic half 3,000, the whole Index 2,000, 4,000 and 10,000); a step already passed shows as ready to claim, a claim made before keeps what it paid (IndexMilestones.SPECIAL_STEPS, moreCoins); off by default
	"pillBell", -- (with longBuildOffer and buildPin; issue 1837, follow-up to 1756) the long build bell is a small picture button beside the pinned pill of the long build that finishes last, in the Build window, only for a player Roblox says can be asked; only a tap on it opens Roblox's opt-in prompt, once a build; the Builds board's bell stands down; the same ReportOptIn reports (BellPillRules, HUD/BuildTracker, BuildWindowController); off by default
	"walkAround", -- (issue 1723, Derek 2026-12-04: "customer when coming into line should walk around other customers to their spot not through the other customer models" and "make it the same with leaving") a customer whose straight walk to their spot would pass through a standing customer bows out behind the line and back in, facing the way they go and arriving at the same moment (WalkRules.bow, CustomerWalkController); a leaving customer picks a way out that is clear (WalkRules.wayOut, for Effects/CustomerLeave); client only; off by default
	"coinSideBySide", -- (needs passes and coinLadder; issue 2181, Derek 2026-12-08) the shop shows 2x and 3x Coins side by side; 3x is greyed with a lock and the 2x picture until 2x is owned, a tap only points to the 2x card and no prompt opens; the server still refuses 3x without 2x (Passes.shown, Passes.locked, ShopViewRules, PassService); prices unchanged; client only; off by default
	"coinOffer", -- (with passes; issue 1807, Derek 2026-12-05: "make something like the 2x money really cheap like 10 robux and show it on screen until purchased, then have it change to be 3x money") one small card in the side ad spot shows the next coin pass the player does not own, 2x Coins then 3x Coins (coinLadder), with its picture and the price Roblox charges (the regular price struck only when the sale is on and the price really is lower); a tap asks for Roblox's purchase prompt (RequestPass), the i opens the Shop on that pass; never before the first session has settled (SettledService marks the player); while on, the Starter Pack ad is in the Shop only; no timer, nothing opens by itself; prices are set on Roblox, not in code (CoinOfferRules, HUD/StarterAd, CoinOfferController); held off in dev until the price is set; off by default
	"inviteChip", -- (with friendBonus; issue 1776, Derek 2026-12-04: "make the inviting friends button and bonus's good and obvious so more people join friends") the friend chip under the coins is a button with a friends picture: with no friend here it reads "Invite a friend" with the bonus one friend gives, with friends it shows them and their bonus as before, and a tap opens Roblox's own invite window (SocialService:PromptGameInvite); only for a player Roblox says can send invites, never before the first session has settled, and it pops once when a friend joins; nothing opens by itself and nothing is locked behind inviting (FriendViewRules, HUD, InviteController; ReportInvite logs invite_shown and invite_opened); off by default
	"rareMore", -- Rarer cats come more often: 48.5, 28, 15, 5.5 and 3 for a new spa, with the same lift at each star tier (issue 1721 part C)
	"stepOrder", -- The wash goes scrub, soap, rinse, claws, brush, bow, picture: the bath and the claws come before the brush (issue 1721 part A, Derek 2026-12-04); the same steps and count, and nothing changes on the server
	"starterSlow", -- Starter tools are slower so the first tool bought is felt: with nothing bought the scrub asks 2.6 studs a patch, the lather 34, the brush 10 strokes and the cat turns twice a step; Bubble Soap and the Pro Brush bring today's pace back; never Suds or the tutorial's customers; needs washPace (issue 1721 part B)
	"rareSteps", -- Rarer cats are a bigger job: an Epic is never dirt level 1 (30, 40, 30 for levels 2 to 4), a Legendary is level 3 or 4 (40, 60), and Epic, Legendary and special cats get a perfume spritz after the bow: hold on the cat for 2 seconds; a look on the device only, the server's order and pay do not change (issue 1721 part D)
	"litShown", -- (with showLit; issue 1845, Sync-Agent's Studio check of PR 1831) a guide card's "Show me" lights only a row the Build window really has: Let's build lights the Second Tub while the tubs are in (tubBuilds and dirtLevels, where the Brush Table is gone) and the Brush Table otherwise, the same pick BubbleController makes for the card, and a card whose build the switches have taken out (Wet cat's Dryer under the tubs) just opens the window with no row lit; first session (MenuRules.rowFor, MenuRules.firstBuild); client only; off by default
	"pickTool", -- (issue 1752, Derek 2026-12-04: "its not obvious what your holding maybe with the table make them click to pickup proper equipment and then do the activity that way they know what step it is") at each hand step of a wash the step's tool waits on the side table with a gold glow, the other tools dimmer, and nothing on the cat answers until the player taps it; a wrong tap wiggles that tool, a paw points after 4 seconds (from the start on Suds's wash), a gamepad's trigger takes the glowing tool, and the server takes each pick's wait off the wash clock so it never costs a star (ReportToolPick); never holds a wash when the tool cannot be shown; first session where the table is out of view or too small to tap the same tools show as a row at the bottom of the screen (UI/HUD/ToolRow); follows stepOrder (the brush comes last); (PickToolRules, Spa/PickTool, ScrubController, SpaService); held off in dev until its Studio pass; off by default
	"stepWords", -- The step line's words match the hand's job: the Bubble Bath's line reads "Rinse the foam off" while the foam is rinsed, not the lather's words (issue 1880, Derek on dev 2026-12-06: "shows foam up cat even tho I am rinsing foam off"); words only (StepWords, UI/HUD)
	"questPictures", -- (with quests; issue 1718, Derek 2026-12-04: "add better images for quests and remember this game should be completely easy to follow without almost any reading so its easy for kids") each row of the Quests window shows what the quest asks with its own picture: a cat in a bath for wash quests, a cat with a bow, a smudged cat with a sponge for the dirt quests, three stars, a cat beside a clock for the early ones and a cat in a crown for special visitors, in place of the paw, bow, mud blob, star, heart and sparkles; a picture that will not load keeps the old icon (QuestViewRules.picture, UI/QuestBook, Icons Quest*); client only; off by default
	"brushParts", -- (issue 1731, Derek 2026-12-04: "don't make it so they can always brush anywhere and make it so the certain parts they brush do that shine and are done until they do enough of them") the brush step works on set parts of the cat (Head, Body, Tail, Paws): a stroke counts only on a part still to do, a part that has had its strokes flashes and is done, the parts still to do glimmer, and all but one of the parts make up the step; the strokes the step takes and the server's count are unchanged, and brushing that counts nothing slowly helps the next part along so the step never sticks (BrushPartsRules, Spa/BrushParts, Effects/BrushShine); client only; off by default
	"joinQuiet", -- A save past its first session gets no first session pointer on join: the first-time finger counts the tasks of a finished wash as met for an old save, the first session's own guide cards never show to it, and the crate card's Show me opens the Pets window where no crate stands in the spa (crateMenu) instead of a trail to its old spot (issue 1871, Derek on dev 2026-12-06); first session, so off by default (JoinQuiet, MetService, BubbleService, BubbleController)
	"bowTableSeen", -- (with bowTable; issue 1868, Derek on dev 2026-12-06: "the bow is still hovering on the left maybe move it closer forward so it can be seen and outline just the border of it yellow and the paw showing dragging is ... not even dragging to proper spot") the bow table stands in front of the tub where the wash camera sees it on every screen (left of the middle, the same place whatever way the tub is turned), the bow's own edge is outlined in yellow with no filled ring, and the drag hint ends on the yellow outline on the cat's head (BowTableRules.front, Spa/BowTable, Spa/BowGuide); client only; held off in dev until its Studio pass; off by default
	"tubTapFar", -- (with spawnView; issue 1877, Derek on dev 2026-12-06: "the main tub feels like its facing the wrong way ... just rotate the tub around") the main wash tub is not turned half round: its tap is on the far side of the spa, away from the customers, and the cat faces the street; the seat, the wash camera, the bows and the photo camera turn with it and the spawn spot stays where it is (SpaLayout.tubTurn); held off in dev until its Studio pass; off by default
	"indexCalm", -- (issues 1873 to 1876, Derek 2026-12-06) the Cat Index keeps one height on every page (room for two rows, more scroll), says its bonuses line on the All page only, puts a red "!" on each tab with a step to claim and gives Special a pink of its own apart from Legendary gold (UI/CatIndex); client only; off by default
	"buildPrice", -- (issue 1888, Derek 2026-12-06) a Build or Buy button in the Build window carries the coin and the price under its word, as the Supplies buy button does, and the row's small line drops the price (UI/BuildWindow); client only; off by default
	"busyBuy", -- (with busyOffer; issue 1863, Derek 2026-12-06) a tap on the Build window's "2 builders" offer asks the server for the Second Builder purchase prompt at once (RequestPass) instead of opening the Shop's info card (BuildWindowController); client only; off by default
	"slotPics", -- (issues 1893 and 1862, Derek 2026-12-06) a slot row in the Pets window says what its pets give as small pictures with a number (a coin "+30%", a sparkle "+10% rare") in place of the sentence, and the pet box on a Pets or Helpers row is filled with its pet's rarity colour (CrateViewRules.slotBits, UI/PetsWindow, UI/HelpersWindow); client only; off by default
	"starsPlain", -- (with fiveStars; issues 1869 and 1885, Derek 2026-12-06) the wash result shows five stars, gold where earned and faded where not, then "3/5": the bolt, heart and sparkle pictures for missed stars and the rarer cat's "+N" pill are gone (UI/Recap); client only; off by default
	"dayLower", -- (with dayTheme; issue 1866, Derek 2026-12-06) the day and events pill at the top middle sits 8 design px lower (UI/DayBanner); client only; off by default
	"fuseSoft", -- (with fuseShow; issue 1872, Derek 2026-12-06) the Pets window's Fuse button is a small cream pill just round its "x3 > star" trade with a thinner edge, instead of a bright bar across the tile; still a 44 px tap (UI/PetsWindow); client only; off by default
	"newCoats", -- (issues 1770 and 1887, Derek 2026-12-04: "look through some of the cooler cats ... mainly look through epic +") eight new cat coats join the line, the chance board and the Cat Index: five Epic (Splash, Toadstool, Maple, Peppermint, Firefly) and three Legendary (Harvest Moon, Pharaoh, Wisp); the chances per rarity do not change, an Epic customer is one of more Epic cats; their models wait in the server's stash until one is needed (catStash); held off in dev until their Index portraits are uploaded (CatRules.NEW_ROSTER, AssetStashRules); off by default
	"jarFill", -- The tip jar fills from hand washes (about 5 cats), shows a small bar, has no popup and pays a bonus when collected full (issue 1870)
	"rarityMark", -- Each cat on the counter carries a small tag: its own face and a gem in its rarity's colour and shape (issue 1724)
	"clawOne", -- (with clawClear; issue 1881, Derek 2026-12-06) the claw step draws no yellow ring and only the next claw to trim glows, the glow moving on after each snip; any long claw can still be tapped (ClawSnipRules.ONE_FLAG, ScrubController); client only; off by default
	"fewToasts", -- (issue 1882, Derek 2026-12-06) no "New in the Cat Index" toast when a cat is washed for the first time: the wash result and the Index button already say it; a special visitor's cat and a Resident stamp keep their toast (IndexService); also no toast for supplies just bought (the row's count shows it, SupplyService) or a cat put to bed in the Cat Hotel (the room shows it, HotelService); server; off by default
	"crateWeek", -- (with crateBanner; issue 1891, Derek 2026-12-06) the weekly crate banner in the Quests window's tab row says "Week 1/3" instead of "1/3", so it reads as the weekly crate on both tabs (UI/QuestBook); client only; off by default
	"supplyShop", -- (with spaSupplies; issue 1884, Derek 2026-12-06) supply packs cost three times as much (Bubble Shampoo 10 for 360, Speedy Soap 10 for 300, Catnip Bubble Bomb 3 for 1800), the Silk Ribbon is sold 5 for 300, and Use always shows, saying "Out of stock" with none left (SupplyRules.info, SupplyService, UI/SupplyWindow); server and client; off by default
	"crateBuyTidy", -- (with crateShop; issue 1859, Derek 2026-12-06) each Robux row of the crate window is one button with the crate picture inside its left end and "5 crates: 99 Robux" in plain ink words with no outline, so rows no longer sit off centre or touch and no button colour shows through letters (UI/CrateWindow); client only; off by default
	"waitLeft", -- Owners of cats being washed wait left of the entrance and meet their cat at the door; the tip jar moves to the counter's far end (issue 1867)
	"coinJar", -- The tip jar is the jar of coins: its coins rise in layers as it fills (issue 1867)
	"helperTen", -- Helpers level up to 10: levels 1 to 4 as bigSteps, then to 40% faster and a 55% share, costing 6,000 to 150,000 coins a level (issue 1886)
	"supplyStack", -- (with spaSupplies; issue 1884, Derek 2026-12-06) any mix of supplies can be ready at once, one of each kind; a hand wash spends one use of every ready supply and gets every effect, the coin bonuses add and never multiply; each row has its own Use and tick and the Supplies button wears up to four small pictures (SupplyRules.readyList, SupplyService, SpaService, UI/SupplyWindow); server and client; off by default
	"buildLines", -- (issue 1864, Derek 2026-12-06) the builds are a few short lines: one row a line showing its next step, a step needs the one before, a row can be locked behind another line's step (dark with a lock), first steps build in a minute at most, and five loose builds leave the menu (BuildLineRules, BuildRules.item, BuildViewRules, UI/BuildWindow); server and client; off by default
	"waitSeats", -- (with buildCatalogue and waitLeft; issues 1867 and 1864) the Waiting Chairs, Waiting Bench and Covered Bench builds left of the entrance: 2, 3 and 4 seats, the second adds 5% tips and the third 10%, and waiting owners go to a seat (BuildRules, CatalogueRules, WaitAreaRules, Spa/OwnerPickup); server and client; off by default
	"guideGo", -- (issue 1894, Derek 2026-12-06: "if any person is lost on a next goal should be able to click go") the Next goal card gets a gold Go button: it opens the window where the step is done (Build, Helpers, Pets, Crate, Cat Index) when that HUD button is on screen, else the floor arrow points at the place (the next cat in line for a wash step) for 12 s; it buys nothing and moves nobody (GuideViewRules.go, QuestTracker, GuideController); needs guideQuest; off by default
	"guideClaim", -- (issue 1895, Derek 2026-12-06: "goals to be changed to claim for rewards by player ... so they can spam click through ones they might have done") a guide step done waits for the player to tap a green Claim on the Next goal card in place of paying by itself with a toast, and a step the save has already done shows Claim at once and pays (RequestGuideClaim, no arguments, 4 a second; GuideRules.ready and claim, GuideService; the server checks the save and pays once); needs guideQuest; off by default
	"pawSmall", -- (issue 1878, Derek 2026-12-06: "the paws showing tutorials are not even doing it in the right areas and are too big") the wash hint hand and the tool it holds are drawn at two thirds of their size, and the rub and brush motion stays on the cat: its circles and strokes are 130 px wide in place of 220, which carried the paw onto the tub wall on a phone; the tap and bow drag hints use the same smaller hand (HUD/ShowHow); client only; off by default
	"calmWords", -- (issue 1859, Derek 2026-12-06 on the decisions page: "Its the background coming through gaps in letters for example O has a gap in middle ... its not just store its everywhere") the white words on every coloured button get a thinner outline (2 px) in a dark shade of the button's own colour in place of the thick ink one, so the hole of an O, b or 4 is calm; white and grey buttons keep the ink; what greenWords did for green, for every colour (UI/ButtonInk.edgeOf); needs menuContrast3; client only; off by default
	"redStrike", -- (issue 1859, Derek 2026-12-06: "for the store where you have prices crossed out use a red line to cross it out shows easier") in the shop a crossed out old price gets a red bar with a white rim over it, 4 px thick and tilted, in place of the thin line in the words' own pale colour; the prices themselves do not change (UI/ShopWindow priceButton; needs launchSale and shopRevamp to show); client only; off by default
	"tipHintOff", -- (issue 1927, Derek 2026-12-06: "random collect the tip text on screen now and paw when finishing or almost done remove that") the first-time pointer no longer names the tip jar as a task: no "Collect the tip" words and no hand over the jar (FirstTaskController); client only; off by default
	"petOneLine", -- (issue 1936, Derek 2026-12-06: "since these are the same for pets no need to show 2 different symbols only show the coins +") a pet tile shows its bonus once, the coin and the percent, and leaves out the helper line that said the same number (UI/PetsWindow); client only; off by default
	"cheerClear", -- (issue 1931, Derek 2026-12-06: "the text for almost on the bar is hard to read") the wash bar's cheers ("Keep going!", "Almost!", the step's last word) are dark ink on a white pill in place of pale gold outlined words on the bar's colour (HUD/WashMeter); client only; off by default
	"busyRows", -- (issue 1934, Derek 2026-12-06: "no need to put the wait for wood spa sign to finish on each one just have it bring them to the second builder store page if they try to start something while there worker is already working") with one builder, a build row that only waits on the busy builder keeps its price and Build button in place of "Wait for the ... to finish", and a tap on it gives the Second Builder offer (the purchase prompt with busyBuy, else the Shop card) and asks for no build; a player with two builders still reads the wait line (BuildViewRules.builds, BuildWindowController); client only, the server still refuses a build while the builder is busy; off by default
	"crateOpenNow", -- (with crateMenu; issue 1941, Derek 2026-12-06) with a crate held the Pets window crates row button says Open and opens one crate at once, and the chance list moves to a round "i" beside it; with no crate held the row is unchanged so chances show before any buy (UI/PetsWindow, CrateController); client only; off by default
	"fingerHint", -- (with showHand; issue 1925, Derek 2026-12-06) the wash and task hint is one small pointing finger with its tip on the spot in place of the paw and its tool, and a ring opens under the tip while it presses so a tap, a hold and a rub read apart (UI/HUD/ShowHow); client only; off by default
	"hintOnCat", -- (issue 2105, Derek 2026-12-08) the wash hint finger sits on the part of the cat each step works on and stays there as he turns and the camera moves: the scrub on the mud left that faces the camera, the lather on his middle, the rinse on the foam left, the brush over his back, never on his face (WashScreenRules.hintAnchor, ScrubController.hintSpot, UI/HUD/ShowHow); client only; off by default
	"specialGoal", -- (with specialVisitors and the goals; issue 1940, Derek 2026-12-06) while the current goal is Wash a special visitor's cat a special visitor is due within 30 seconds of play, not 8 to 15 minutes, so the goal never sits with nobody to wash (SpecialRules.soon, SpaService); server; off by default
	"rarityRing", -- (with rarityMark; issue 1923, Derek 2026-12-06: the coloured circle or the symbol, not both) the tag over a counter cat is the cat's face in its rarity's coloured ring and no gem; where cats are close on screen a smaller face shows (RarityMarkRules.ring, UI/RarityTag); client; off by default
	"spongeBig", -- (with passes; issue 1938, Derek 2026-12-06) the Golden Sponge adds 200% of a hand wash's coins, not 20%, and the pay passes' shares add and never multiply: the sponge alone 3 times, with 2x Coins 4 times, with 3x Coins 5 times; the shop, info and Starter Pack cards say +200% (Passes.handExtra, Passes.spongeText, SpaService); the pass's store page text is the owner's to change with it; server and client; off by default
	"catBack", -- issue 1930: a cat in the player's arms can go back on the counter ("Put back" where it was taken from). It stands at its place again with its own heart bar, and its place is kept while it is carried, so a take and a put back never bring a new cat. Off: a cat taken is always washed
	"checkinBest", -- issue 1937 (Derek 2026-12-06: no next bow, fewer plain coin days): with checkinCard, the seven days are Design's newest list: Cute crate, 5 Bubble Shampoo and 5 Speedy Soap, a saved Finish now (up to 1 h), 2 crates, Lucky Hour, a saved Finish now (up to 4 h) with 3 Catnip Bubble Bombs, and the Star crate with 1,000 coins times the week count. It takes the place of the checkinPlus list. Off: the list before
	"buildPark", -- issue 1939 (Derek 2026-12-06: old builds float or stand in the wrong spot after the spa rework): the parked builds (Warm Towel Rack, Front Garden, Grooming Room, Cat Cafe Corner, Rooftop Sun Deck) have no model in the spa and are not in the Build menu. A save that built one keeps it and its bonus, and the Build window says so in one line (Old builds: ...). Off: a built one stands where it did
	"coinsAll", -- (with passes; issue 1938, Design-Agent's point 3) 2x Coins and 3x Coins also cover the helpers' washes: a helper's pay is doubled, or tripled with 3x. Never the tip jar and never the Golden Sponge. The shop and Starter Pack cards say every cat where they said by hand (Passes.helperExtra, Passes.coinsText, WorkerService). The passes' store page text is the owner's to change with it. Off: hand washes only
	"catVariants", -- (issue 1887, Derek 2026-12-06: at least 24 cat variants for common, uncommon and rare, 12 for epic, legendary and special) Model-Agent's 60 new cats join the line, the chance board and the Cat Index, and two join the special visitors: with moreCats and newCoats the counts are 24, 24, 24, 12, 12 and 12 special. The chances per rarity do not change; the Index totals and milestone numbers grow. Their models wait in the server's stash (catStash). Held off in dev until their portraits are uploaded (CatRules.VARIANT_ROSTER, VARIANT_SPECIALS, AssetStashRules)
	"checkinToday", -- (with checkinCard; issue 1937, Derek 2026-12-06) on the check in card today is a yellow tile with a thick gold edge and a Today tag, the day after has a lilac edge and a Next tag, and taken days are dimmed, so the three cannot be mixed up (UI/CheckinCard); client only; off by default
	"catPass", -- the CatPass (issue 1883): quests, Next goals and hand washes give paw points, 30 levels a season, a free reward on each; CatPassService and the CatPass window
	"passWear", -- CatPass outfits and spa themes show in the game (issue 1883, claim issue 1979; Derek 2026-12-06: "cat outfits for pets and spa themes ... make sure they work properly"): a claimed outfit was only saved as owned; now the outfit a player picks is worn by all their pets on every screen (CleanACat_Outfit_<id> on the head or neck) and the theme they pick stands in their spa (CleanACat_Theme_<id> at SpotWallpaper); a claimed one goes on by itself while nothing of its kind is on, and the CatPass window lists what is owned to change it or take it off (PassWearRules, PassWearService, Spa/PetOutfit, PetController); needs catPass; server and client; off by default
	"dropButton", -- a Drop button at the bottom middle of the screen while a cat is carried (issue 1981, Derek 2026-12-07: "the q to put back thing is really buggy and should just be a like 'drop' button on the bottom of screen (don't have it for tutorial steps)"): it takes the place of the "Put back" pill at the counter, shows wherever the player stands once the tutorial is done, and the server takes the put back from anywhere (the cat goes to its own kept place with its own heart bar); the Q key and gamepad Y press it (HUD/DropButton, CarryController, SpaService onCatBack); needs catBack; server and client; off by default
	"backStands", -- (issue 2000; Sync-Agent's Studio check 2026-12-07) after a put back the cat's owner stands at their counter place at once with the cat on the counter; before, they were sent to the street and walked in again with a crate like a new customer, which looked like a new customer after every put back (FigureService.back and redrawInPlace); needs catBack and lineReuse; server only; off by default
	"toolAuto", -- wash steps pick the right tool by themselves (issue 1999, Derek 2026-12-07: "certain things like the trimming claws should auto equip the proper tool don't make them select tools from the bottom of screen also thats just adding too much friction"): with pickTool on, each hand step's tool leaves the side table for the hand by itself the moment its step starts; the tools still sit on the table and the step's one still pops, nothing waits for a tap, no paw points and the row of tools at the bottom never shows (Spa/PickTool); every hand step has one tool, so there was never a real choice; needs pickTool; client only; off by default
	"trailDoor", -- (issue 2004, first minute; Sync-Agent's launch path run 2026-12-07) in the walk-in spa the floor trail goes through the doorway whenever the front wall is between the player and the spot it leads to: the guide line bends at the door and the green arrows lead to the door first; before, it ran straight into the shop's front window and a new player who followed it was stuck at the wall (Spa/FloorTrail, WalkRules.doorVia, SpaLayout.DOOR_SPOT); needs spaInside; client only; off by default
	"firstCalm", -- (issue 2005, first minute; Sync-Agent's launch path run 2026-12-07) until the first cat is washed the HUD shows only what the step needs: of the side buttons only Settings stays (Shop, Build, the rest, the More button and its red badge wait), and the Next goal card with its Go button and both event lines wait too; the server marks the player with the attribute FirstCatWashed at load and checks every second (the kitten is washed and named, or the spa has a star, or 10 minutes of play), so a returning player has everything at once (SettledRules, SettledService, FirstCalmController, UI.setFirstCalm); no remote, nothing saved; off by default
	"barSpread", -- (issue 2000; Sync-Agent in Studio 2026-12-07, cause found by Motion-FX) with barSpacing a new heart bar no longer has to end after the bar at the back of the line, which made a short bar behind a long one stand full for minutes (a Legendary behind a Special: about 3 minutes); it starts at once and moves later only while its end would fall within 15 s of another bar's end, so customers still never leave together (HeartRules.spreadSince, SpaService.barStart); no reward changes; off by default
	"cratePics", -- (issue 1937; Derek on dev 2026-12-06: "make the crates have different pictures depending on what crate") each crate type draws its own picture where a crate shows: the crate window's buy rows, the Pets window's crates row, the gift card, check in tiles, CatPass tiles, the weekly quest crate and a hotel stay's best reward; the Gift and Star crates always, the Bubble, Garden and Royal crates while the crate goes by that name (CrateRules.icon); pictures only, no chances change; off by default
	"hotelWing", -- (issue 1987; Derek on dev 2026-12-07: "expanding the cat hotel area by at least 3x") Model-Agent's hotel wing CleanACat_Area_HotelWing stands as the hotel on the big and walk-in plots: the whole back of the building, three times the first hotel's floor, the same spots, rooms 5 to 8 taped off; it covers the side yard, so the side Garden is not drawn where it stands (HotelRules.wingHere, HotelRules.areaAsset, StationService); the small plot keeps the first hotel; no stay, pay or chance changes; off by default
	"counterGrow", -- (issues 2000 and 1982; Derek on dev 2026-12-07) in the walk-in spa the counter is as long as the places the spa has bought: the pieces of a place not bought yet (Model-Agent's child models ending _CounterPlace<i>, _CounterPlace<i>_Barrier and _CounterMat<i>) are taken out of the plot and put back when its Counter step is built or the player leaves (CounterRules.pieceOf, CounterGrowService); needs counterSteps, buildLines and spaInside; does nothing on a plot whose counter has no such pieces; no remote, nothing saved; off by default
	"passPaidEarly", -- (issue 1983; Derek on dev 2026-12-07; Design-Agent's numbers on the issue) the CatPass paid track in its new order, best things early: an outfit at levels 1, 8 and 20 (the Flower crown first), two Finish now at 2, 6, 12, 22 and 27, a spa theme at 4 and 15, the season pet at 2 stars with its gold frame at 30, and coins on every other level from 1,000 at level 3 to 10,000 at level 29; the same three outfits, two themes and pet as before, Finish now on five levels where there were three, and nothing random (CatPassRules.rewards); flip it before the paid track is sold, since a level already claimed stays claimed with what it gave; off by default
	"spaTiers", -- (issue 1989; Derek on dev 2026-12-07; Design-Agent's numbers on the issue) the spa grows in tiers: the builds come in sections, and a tier up (Spa Tier 2: the Second Tub, the first Counter step and the first seats, 2,500 coins, 5 minutes; Spa Tier 3: the Third Tub, the second Counter step, the second seats and the Brush Table, 20,000 coins, 1 hour) is the only thing that opens the next section. A later section's row is dark with a lock and the tier's badge, the server refuses its build until the spa has the tier, and the plot's show pieces stand from their tier on (SpaTierRules, SpaShowService); needs buildLines; nothing random and no Robux; off by default
	"hotelPets", -- (issue 2001; Derek on dev 2026-12-07; Design-Agent's numbers on the issue) the Cat Hotel's rooms take the player's own spare pets (a pet in no slot) in place of random cats, and no guest waits at the desk. The pet is away until checkout (it cannot be put in a slot or fused) and never leaves the save's pets: the stay only names its id. A stay pays the length's base times the pet's rarity (0.6 to 1.6) times its stars (1, 1.25, 1.5), 2.4 times base at the most; the checkout roll and its shown chances do not change (HotelRules.petPay); needs hotelBig; no Robux; off by default
	"arrivalClock", -- customers arrive on a clock (issue 2000, Derek 2026-12-07: "limited by the time it takes customers to appear not by space on the counter ... should still fill up entire counter slowly but surely if there is space just not instant appearances after putting back"): after a visit's first customer, the next walks in only 12 seconds after the counter was first seen with a free place since the last arrival, one second less for each built tub and the Cat Cafe Corner, never under 8; an empty counter waits too, and a counter that is full again stops the count; before, a free place filled after 6 seconds (2 with every tub) and an empty counter at once; a new spa's first customers are as they were (ArrivalRules, BuildRules.arrivalSeconds, SpaService mayJoin); server only; off by default
	"catPassPaid", -- the CatPass paid track (issue 1883): one developer product a season, one more fixed reward on every level; needs catPass
	"crateTypes", -- crate types, first part (issue 1892): the normal crate becomes the Bubble Crate with kinder odds 42, 28, 18, 9, 3, Pearl and Halo, and a luck counter (the 10th crate in a row with no Epic or better gives one)
	"spaInside", -- (issue 1890, Derek 2026-12-06) the walk-in spa: Model-Agent's deeper room on the deeper street, the counter moved inside with a drop off end and a pickup end, the owners waiting on the lobby's seats or standing places, and customers walking in and out through the one door (SpaLayout.INSIDE_SPOTS, PlotService, WalkRules.doorVia, CustomerWalkController, WaitAreaRules); needs bigSpa and buildLines; the room is chosen when the plots are placed, so it takes effect on the next server; server and client; off by default
	"bowClear", -- (issue 1958, Sync-Agent on dev 2026-12-07: "the step list covers the bow on Epic cats") the wash step list's card stands down for the bow step, whose bow and yellow outline are drawn on the cat behind the card's corner on a big cat, and the step pips take its place on the top line (HUD, StepList); needs washChecklist; client only; off by default
	"hotelBig", -- (issue 1860, Derek 2026-12-06) the Cat Hotel rework: stays of 10 and 30 minutes, 1 hour and 8 hours paying 150, 400, 750 and 4,000 coins before the rarity, the 4 hour stay gone, and every checkout rolling one reward on top of the coins (the stay's coins again or five times, 3 uses of a supply, a Bubble, Garden or Royal crate, or nothing extra), with the list and its percents shown on each stay's button before it is picked (HotelRules, HotelService, UI/HotelWindow); stays cost nothing and cannot be hurried with Robux, so no paid random item; Garden and Royal crates need crateTypes and fold into the Bubble Crate without it; needs catHotel; server and client; read the coin rate a day after it goes on; off by default
	"counterSteps", -- (issues 1864 and 1890, Derek 2026-12-06: "you start with 3 front desk spots and can upgrade to 4 then 5 etc") once the tutorial is over the counter holds 3 waiting cats and one more for each Counter step built (4, 5, 6, and the last step stays at 6) in place of benchSix's flat 6, and a Counter step's row says the cats it lets wait ("4 cats can wait"); a line longer than the counter is not cut, it only takes nobody new until it is short enough (BuildRules.counterPlaces, SpaService, BuildViewRules); needs buildLines and benchSix or benchGrow; server and client; off by default
	"hotelRooms", -- (issue 1860, Derek 2026-12-06: "the rooms in the cat menu are shown pretty poorly make it way more obvious") the Cat Hotel window as pictures where the bigger hotel is: one big card a room with the cat's face, the time left over a bar that fills, or its coins over a green Claim (the whole card is the tap), a "+" for a free room and a lock with the build's price for one not built; a waiting guest's four stays are four buttons with a clock and the length, a coin and the pay and the best reward's picture with its percent; a round odds button swaps the rooms for every stay's full list with its percents; Claim all shows with more than one room ready (HotelViewRules.roomCards and stayCards, UI/HotelRooms, UI/HotelWindow); needs hotelBig; client only; off by default
	"buildBits", -- (issue 1864, Design's spa-lines.md "The menu row": "The number change in pictures and digits, not words: a seat picture with 2 → 3, a coin with +5%"; Derek 2026-12-06: "less text more symbols/icons and numbers/percents") a Build row's "what it does" line is small pictures with digits in place of the sentence: the step's picture with its count before and after (tubs 1 → 2, seats 2 → 3, counter places 3 → 4 with counterSteps, hotel rooms 2 → 3) and one picture a bonus (a coin "+10%", a heart, a sparkle, a drop); a bow says its coins the same way; a build with no number keeps its words (BuildViewRules.bitsOf, UI/BuildWindow); needs buildRead; client only; off by default
	"crateKinds", -- crate types, second part (issue 1892, Derek 2026-12-06: "different types of crates ... more variety of pets / what they can do"): the Garden Crate (kind garden; ten new pets that make washes quicker: 3, 5, 8, 12 and 16% by rarity, a hand wash beside the player and that helper's washes beside a helper; chances 42, 28, 18, 9, 3) and the Royal Crate (the good crate under its new name; eight new pets that bring rarer cats wherever they sit: 2, 4, 6 and 10%; no Commons, chances 40, 35, 18, 7), both with the luck counter; these pets give no tips; the weekly quest crate becomes a Garden Crate and a Cat Hotel stay can roll both; no new way to buy a crate: everything that gave the good crate (check in, the play gift, the Cat Index, CatPass) gives the Royal Crate, its chance list on the same crate window before any buy (CrateRules.typed and POWERS, PerkRules.POWER, PetService, WorkerService, QuestService, HotelRules.typesHere); needs crateTypes, pets and petPerks; server and client; off by default
	"ownerSit", -- a waiting owner who has stopped in front of their seat (waitSeats, spaInside) sits down on it: the body eases back and down onto the seat, both legs swing forward and the hands rest on the lap, and the look round goes on; they stand up as they set off to pick up their cat; Reduced Motion: no ease (Effects/OwnerSit, CustomerFigure, issue 1890); client only; off by default
	"hotelRing", -- (with hotelBig) the ring sign over each hotel room fills clockwise with small glowing pieces as the stay runs, and a done stay's ring is all lit, glows and bobs gently until the cat is collected; a free room shows no ring; Reduced Motion: no bob (Effects/HotelRing, issue 1860); client only; off by default
	"hotelRoll", -- (with hotelBig) at checkout the guest's suitcase hops out of the room and pops open, then a board over it spins the stay's reward pictures past and stops on the one the server rolled, with a burst in its colour and the coins it paid; a tap skips; Claim all shows the first room only; Reduced Motion: one card with the reward (Effects/HotelRoll, issue 1860); client only; off by default
	"goSmall", -- (with guideGo; issue 1984, Derek 2026-12-07) the goal card Go button is a small pale button at the right end of its row in place of a full width gold bar; Claim keeps the full width (UI/HUD/QuestTracker); client only; off by default
	"builtGone", -- (with buildTabs; issue 1990, Derek 2026-12-07) a finished build or upgrade is no longer a row in the Build window, and a tab with nothing left shows one card with a tick and All caught up, more coming soon (UI/BuildWindow); client only; off by default
	"starterTidy", -- (with starterPack; issue 1995, Derek 2026-12-07) in the Starter Pack window the plus between cards is drawn as two centred bars in place of a text glyph that sat off centre, and the fine print line Nothing random, all are yours to keep is gone (UI/StarterWindow); client only; off by default
	"toastNear", -- (with toastTop; issue 1997, Derek 2026-12-07) the notice bubble sits about a quarter of the way down the screen, nearer the middle and easier to see, in place of right under the top bar (UI/ToastCard); client only; off by default
	"inkHoles", -- (issue 1986, Derek 2026-12-07) each menu button caption (Shop, Build, Helpers and the rest) has the same word in ink with a thick ink outline right behind it, so the holes in letters such as o, p and d are ink and the world never shows through (UI/HUD/SideButtons); client only; off by default
	"cardAfterCrate", -- a counter cat's card (its picture and heart bar) shows only once the cat is out of its crate and sitting on the counter, never while its customer walks in carrying it; a safety net shows it 20 s past the cat's ready time if no crate scene ran (CounterCardController, Effects/CounterCrate, issue 1998); first session; client only; off by default
	"passLayout", -- the CatPass window's layout from Design's numbers: the second row is named Paid, the two rows stand 12 design px apart, each card's picture is centred in its top 60% with the words or the Claim pill in the bottom 40%, and a reward whose picture is not in the game yet shows its kind's picture (UI/CatPassLayout, CatPassWindow, issue 1983); client only; off by default
	"tubLookFx", -- when the tubs change material (TubLook, the build menu's tub steps), each tub swapped in for the new material (right before the next cat) gives a dust puff at its base, a ring of sparkles round its rim in the new look's colour and the build chime; Reduced Motion: one sparkle (Effects/LaunchFx, issue 1864); client only; off by default
	"hotelPetZ", -- a pet asleep in a hotel room has a small "z z Z" rising over it; Reduced Motion: the Z's hold still (Effects/LaunchFx, issue 2001); client only; off by default
	"crateRow", -- (with questTabs; issue 1985, Derek 2026-12-07) the weekly crate leaves the tab row and the top of the Quests window and is one full card on the This week tab only, first in that list; Today shows no crate (UI/QuestBook); client only; off by default
	"goalPics", -- (with guideQuest; issue 2002, Derek 2026-12-07) each Next goal shows the thing itself with pictures the game already has: a cat in a bath for wash goals, the helper face for hire and level goals, the build picture for build goals (GuideViewRules.pictureOf, UI/HUD/QuestTracker); client only; off by default
	"builderAd", -- (with busyOffer and buildTabs; issue 1991, Derek 2026-12-07) the 2 builders offer in the Build window is a gold card with square shoulders at the far right end of the row, away from the tabs, so it reads as a pass offer and not a fourth tab (UI/BuildWindow); client only; off by default
	"petFaces", -- (with pets; issue 1996, Derek 2026-12-07) in the Pets window each helper row shows that helpers own face in place of one shared helper picture, as the Helpers window does (UI/PetsWindow); client only; off by default
	"tubLook", -- (issues 1864 and 1890, Design-Agent's Tub look line) the tubs' material is a four step line: Wood, Porcelain, Marble and Gold at 800, 4,000, 12,000 and 40,000 coins, each paying 10, 15, 20 and 30 percent more coins for every wash at every tub, the row locked until the Third Tub is built, or with spaTiers Wood and Porcelain open at tier 2 and Marble and Gold at tier 3 (BuildRules.ITEMS, BuildLineRules, CatalogueRules pay); the tubs themselves are made of the look, tin before the first step (TubLookRules, StationService for built tubs, TubLookService and ScrubController for the wash tub, Model-Agent's CleanACat_Station_Tub_<Look>); needs buildCatalogue and buildLines; server and client; read the coin rate a day after it goes on; off by default
	"storeTabs", -- (with passes; issue 1769, Design-Agent's store-tabs spec) the Shop is round picture tabs on the left (Featured, Passes, Boosts, Crates, and CatPass with catPass on) and the tab's cards on the right, two a row on a phone and three wider; it opens on Featured every time (the Starter Pack while its clock runs, the passes on sale, then the two best passes); an owned pass says Yours and moves to the end; a crate card opens the crate window, where its chances show before its buy row, and the CatPass card opens the CatPass window; no price changes and nothing new is sold (StoreTabRules, UI/ShopWindow, ShopController); client only; off by default
	"streetBoard", -- (issue 1767, Design-Agent's street-board spec) one board on the street at the street model's IdeasBoardSpot: What's new (the newest three updates, each a picture, a short name and a date in digits, the newest tagged New for 7 days) and Thank you for your ideas (up to six shipped ideas, a picture and a short name each, never a player name); a hand prompt opens its window with up to twelve of each; the words come from the DataStore entry Board_v1 that tools/opencloud/board.sh writes, read each 10 minutes (BoardRules, BoardService, BoardController, UI/BoardView, UI/BoardWindow); server and client; off by default
	"boardNext", -- (with streetBoard; issue 1767 and 1809, after launch) the board's middle line: a calendar picture, New on Sat and a peek picture for the next update, hidden once its day has passed; no countdown (BoardRules.nextLine, UI/BoardView); client only; off by default
	"feedbackStand", -- (with feedback; issue 1766) a feedback stand (Model-Agent's CleanACat_Prop_FeedbackStand) in each spa at the plot's Attachment SpotFeedback, none where a plot has no spot; its pad's hand prompt Tell us opens the same Send feedback card as Settings, with the same checks and limits; walking onto the pad opens nothing (FeedbackStandService, FeedbackStandController); server and client; off by default
	"codes", -- (with storeTabs; issue 1769) the store's Codes tab: a box, Redeem and the player's used codes, each with its reward's picture; the server checks the code against the list in the DataStore entry Codes_v1 that tools/opencloud/codes.sh writes (never the repo), pays coins, crates or spa supplies once a player and never after its end day, with one try each 2 seconds and 10 a minute; a wrong, ended, used or too fast code all get the same Not a code and a shake; the used codes are kept in the save's new codesUsed (CodeRules, CodeService, UI/ShopWindow, ShopController); server and client; off by default
	"streetArch", -- (issue 1768, Model-Agent's pick 1) the welcome arch with its sign board at each street end, at the street's StreetEnd1 and StreetEnd2 Attachments (StreetDressRules, StreetDressController); client only, nothing saved; off by default
	"closedSpa", -- (issue 1768, Model-Agent's pick 3) a dressed empty spa (curtains drawn, a mat, a sleeping cat on the step) over every plot nobody has, beside the waiting sign, gone the moment a player takes the plot (StreetDressRules, StreetDressController); client only; off by default
	"codeStall", -- (with codes and storeTabs; issue 1769) Model-Agent's code stall at the street's CodeStallSpot; its hand prompt opens the store on the Codes tab, walking up opens nothing (StreetDressRules, StreetDressController); client only; off by default
	"helperLooks", -- (with workers; issue 1747, Derek 2026-12-04) a paint button on each hired helper's picture in the Helpers window opens a card of pictures: Model-Agent's nine staff looks and four smock colours; a tap saves it on that worker (SaveSchema Worker.look and .smock, nil for their own look and the mint smock) and the server swaps their model, still named by the helper's id; the server keeps only names on HelperLookRules' lists (HelperLookRules, WorkerService, UI/HelperLookCard, HelperLookController); server and client; off by default
	"treatsBoard", -- (with checkinCard; issue 1772) the daily treats board on the spa wall: the Check in card's seven days shown in the world on Model-Agent's CleanACat_Prop_TreatsBoard at the plot's TreatsBoardSpot, on each device in its own player's spa only, once the card has started; today tilted with the gold edge, next with the lilac edge, taken days dimmed with the paw stamp, a present over it while a day waits; its hand prompt claims today through the card's RequestCheckin or opens the card; nothing new paid or saved (TreatsBoardRules, TreatsBoardController); client only; off by default
	"buildDay", -- (with dayEvents; issue 1994, Derek 2026-12-07) Speedy Build Day joins the day events, so the set has five: while it runs, build timers go 5 times as fast, worked out when a build starts from the schedule ahead so nothing is saved or moved (DayRules.finishAt, DayService.buildEnds, BuildService); the day line shows it with the hammer; server and client; off by default
	"winterFx", -- (with christmasEvent; issue 2053) while the Winter Bells event runs (Workspace ChristmasOn) soft snow falls round the camera, light bulbs marked Twinkle brighten and dim slowly, a rise in the Bells attribute gives a gold and red sparkle burst and the collar jingle at most once each 5 s, the event pet Jingle rings its bell as it trots and pieces marked Swing (the Event Booth's bell) sway gently; Reduced Motion: no falling flakes, steady lights and no sway (Effects/WinterFx); client only; off by default
	"townRing", -- (issue 2047, Design-Agent's town-map spec) the six spas on a ring round Bubble Square (Model-Agent's CleanACat_Area_TownRing) instead of the street, each turned to face the fountain; slot 1 stays where it is; every plot spot turns with its plot (SpaLayout.slotFrame); placed when a server starts, like bigSpa; needs the town model, else the street is placed; server and client; off by default
	"townMap", -- (with townRing; issue 2047) one tap travel: TownTravel(spot) moves the player to a station on the square, home or another spa's front step, refused while carrying a cat and once each 2 s (TownMapRules, TownMapService); a Map button first in the More tray once the tutorial has ended opens the town map card: the six spa roofs with their owners' faces and six station pins, a tap shows that place and a Go button; a Home button at the bottom middle while away; Go and Home dimmed while carrying (UI/TownMapCard, TownMapController); server and client; off by default
	"returnGift", -- (with pets; issue 2055) once per account, on the first join on a later UTC day than the first, one free Bubble Crate is banked with a "Welcome back" notice (ReturnGiftRules, ReturnGiftService, save field returnGift); the Tomorrow card comes in a later PR; server only so far; off by default
	"foamSplit", -- the wash scrubs the mud off first with no foam, then a Foam up step of its own with the soap bar (about 3 s of rubbing fills its bar), then the rinse: every customer cat goes scrub, foam up, rinse, claws, brush, bow, picture, Suds the kitten keeps his wash (LaterStepRules.split, ScrubController, issue 2074); the server counts the foam up as a hand step for the wash grade; first session; off by default
	"washTool", -- (issue 2106, Derek 2026-12-08) during a hand step the step's tool model follows the mouse or the finger, beside the cat too (floating at his depth, tilted toward him), and the plain mouse cursor hides until the tool goes; it comes back over a button, when a tool waits on the table and when the wash ends (WashToolRules, Spa/ToolOnCat, ScrubController); first session; client only; off by default
	"christmasEvent", -- (issue 2051, Design-Agent's christmas-bells spec) Winter Bells from 2026-12-10 00:00 UTC to 2027-01-04 00:00 UTC on the server clock: bells from hand washes, quests, Next goals and hotel stays (350 a UTC day), a daily booth gift, a shop of outfits, spa looks and Jingle for bells only, presents on days 7, 14 and 21, bells to coins at the end (ChristmasRules, BellService; save fields bells, bellsDay, bellsItems, bellsEnded); the buffs count inside the perk caps; the bell count and day bar sit in the HUD coin pill and a tap there opens the Event Booth window with the gift, presents and shop (BellViewRules, HUD/BellPill, EventBoothWindow, BellController); wearing the items comes in a later PR; held in dev until its prices pass review; off by default
	"townBoards", -- (with townRing; issues 2127 and 2049, town-map spec) the three leaderboards' model (Model-Agent's CleanACat_Prop_Leaderboards) stands at the town's Spot_Leaderboards on Bubble Square, and its screens show the top 10 by display name of Washers (hand washes), Collectors (Cat Index found) and Best spa (coins a minute at best), all time and this week (star and calendar tabs), with the player's own place at the foot and a gold crown over each all time leader; OrderedDataStores written at most once a minute a player and read every 2 minutes, no user id shown, no remote (TownPropRules, TownMapService, LeaderboardRules, LeaderboardService, LeaderboardController); server and client; off by default
	"townStall", -- (with townRing; issues 2127 and 2050, town-map spec) the travelling stall's model (Model-Agent's CleanACat_Prop_TravelStall) stands at the town's Spot_Stall on Bubble Square, and its hand prompt opens the stall card: three slots (a crate pet up to Epic priced by rarity, a supply bundle for 1,500, a Fish Tank or Chandelier built at once for 3,000 or 8,000), each once per player until the restock every 3 hours from 00:00 UTC, the same on every server; coins only, nothing random, the card shows the restock time and never a countdown; new remote BuyStallItem, optional save field stall (TownPropRules, TownMapService, TownStallRules, TownStallService, TownStallController, UI/StallCard); server and client; off by default
	"eventBooth", -- (with townRing; issue 2127, town-map spec) the event booth's model (Model-Agent's CleanACat_Prop_EventBooth) stands at the town's Spot_EventBooth on Bubble Square, where BellService's booth reach already is; looks only, its window comes with issue 2051 (TownPropRules, TownMapService); server only; off by default
	"popupHold", -- (with askQueue; issue 2064, Sync-Agent on dev 2026-12-08: the reminder, the gift, the Bubble Soap offer and the special visitor kept covering washes) one hold for every pop-up: nothing pops while the wash is on screen or for 4 s after it (asks wait in the line, notices and Suds's bubble wait, a special visitor's glow and star wait, a helper's +coins is skipped), no ask starts while the big reward popup is up or for 3 s after, the reward popup waits while Suds's bubble is up, and in the first session no ask opens a menu by itself (PopupHoldRules, AskController, UI.setWashFocus); client only; first session, so off by default
	"badges", -- free Roblox badges earned by playing (issue 2054): 15 profile badges for the first wash, customer, build, helper and pet, the tutorial, spa tiers 2 and 3, a five star wash, a Legendary customer, 100 and 1,000 washes, half and all of the Cat Index and CatPass level 30; never sold, never taken back; awards nothing until issue 2088 fills the ids in Badges.luau (Badges, BadgeService); server only; off by default
	"playGifts", -- (issue 2060) the playtime gift ladder: five gifts a day for time played that day, at 2, 5, 10, 20 and 30 minutes (50 coins, 3 Bubble Shampoo and 3 Speedy Soap, 150 coins, a saved Finish now, a Bubble crate); the server keeps the clock in the save and pays each once, in order, on a tap; a present button on the left with a ring that fills to the next gift and a dot when one waits; its tap opens the ladder as five pictures; nothing opens by itself (PlayGiftRules, PlayGiftService, PlayGiftController, UI/PlayGiftLadder); first session; off by default
	"onboardingV2", -- the onboarding_v2 funnel (30 first-session steps), stuck and left_at_v2 (FunnelService, issue 2061); off by default
	"playtimeV2", -- the playtime_v2 funnel, every 15 s to 2 min then every 30 s to 5 min (FunnelService, issue 2061); off by default
	"washFunnel", -- the wash_v1 funnel tab, one try per customer cat: picked, in_tub, scrubbed, paid (FunnelService, issue 2153); analytics only; off by default
	"shopFunnel", -- the shop_v1 funnel tab, one try per Shop visit: shop_opened, tab_viewed, item_info, prompt_shown, bought (FunnelService, FunnelController, issue 2153); analytics only; off by default
	"starterFunnel", -- the starter_v1 funnel tab, once per save: ad_seen, pack_opened, prompt_shown, bought (FunnelService, issue 2153); analytics only; off by default
	"returnFunnel", -- the return_v1 funnel tab, once per new save: first_session, day_2, checkin_day_2, day_3, day_7 (FunnelService, issue 2153); analytics only; off by default
	"washFunnelV2", -- the wash_v2 funnel tab, one try per customer cat: picked, in_tub, scrubbed, foamed, rinsed, brushed, bow_tied, photo_taken, paid, recap_closed (FunnelService, FunnelController, issue 2155); analytics only; off by default
	"returnFunnelV2", -- the return_v2 funnel tab, once per new save: first_session, day_2, checkin_day_2, build_collected, day_3, day_7 (FunnelService, issue 2155); analytics only; off by default
	"foamCoat", -- (issue 2075, Derek 2026-12-08: "not over face, lots all over, can see fur under a little bit") Foam up lays a thick lumpy coat of many small white clumps over Model-Agent's twelve lather areas as the player rubs: round the soap first, then the rest in LatherOrder, full when the bar is, with a few gaps so fur shows and nothing on the face or ears (the cap keeps to the top of the head); the step's puffs still count the bar but stay hidden; up to 6 tiny bubbles drift up and pop (none with Reduced Motion); each puff the rinse pops washes the coat down from the top, the shake and the photo clear the rest; replaces foamStick and foamBuild for a cat with the areas, Suds and cats without them keep the old foam; at most 260 clump parts a cat (110 on phones) (Effects/FoamCoat); client only; off by default
	"townSky", -- (with townRing; issue 2174, Derek 2026-12-08) a night sky (deep blue and purple, stars, a moon) and soft falling snow while the player is outside the spas on the town circle; stepping into a spa puts the normal light back and stops the snow; none with Reduced Motion; this player's own (Effects/TownSky, Sky.NIGHT); client only; off by default
	"rareShout", -- (issue 2057) rare moments shared: a Legendary pet from a crate or a Legendary customer washed by hand sends a MessagingService shout, and every server shows its players a 4 s gold notice card with the picture and the finder's display name (never a user id), at most one each 30 s a server, the rest queued (5 at most, 150 s at most); one shout each 60 s a player; a "Rare finds" switch on the Settings card hides them (RareShoutService, RareShoutRules, RareShoutController, UI/ToastCard, UI/Settings); server and client; off by default
	"advent", -- (issue 2178, needs christmasEvent) the advent calendar: 24 doors, door d opens only on 2026-12-d (UTC) while Winter Bells runs, once; a missed day stays missed, so doors before the event start day are grey for everyone; door 24 is the big star (a kept star and 500 coins); doors pay coins, spa supplies and one Bubble Crate, never bells (AdventRules, AdventService, OpenAdventDoor; save field adventOpened); the card opens only from the calendar button in the Event Booth window (UI/AdventCard, AdventController); nothing for Robux; off by default
	"townGift", -- (with townRing, giftStand and pets; issues 2175 and 2176, Derek 2026-12-08) the gift stand moves to Bubble Square: one stand at the town's Spot_Gift for everyone (TownPropRules, TownMapService), no stand in any plot; its card opens from it at any time and, with groupVerify, shows two numbered rows, 1 Like the game (asked, never checked or needed) and 2 Join the group, and Claim, which the server checks for the group only (a Claim without it says to like and join, then claim again); a red ! floats over it on each player's device while a gift is left for them, until they open it that visit (GiftRules, GiftService, GiftController, GiftViewRules, GiftCard); server and client; off by default
	"crateLuck", -- (issue 2056) the crate window shows the luck counter as pictures: a paw mark per crate in the count (10), the crates opened since the last Epic or better lit, then an Epic gem that lights when the next crate is the sure one, and the count as "6 / 10" (or "Next is Epic!") in place of "Epic in 4"; the rule itself (CrateRules.LUCK_COUNT, LUCK_EPIC, LUCK_LEGENDARY) and the chance list line do not change; needs crateTypes and crateWindow; client only; off by default
	"friendWash", -- (with visiting; issue 2059) a player at a Roblox friend's tub may hold its Help wash prompt and stay by the tub while a paw over it fills: the friend's first customer that helpers may take leaves with a clean cat, the friend gets the wash's coins as usual and the helper the same coins plus 2 Winter Bells during the event, at most 20 friend washes a day per helper (saved); friends only, never strangers or a spa closed to visitors (FriendWashRules, FriendWashService, FriendWashController); off by default
	"profile", -- (issue 2192) a small Profile button in the More tray opens the Profile card: the player's own face and display name and two tabs, All time and This week, of picture tiles (time played, cats washed, coins earned, best stars, Legendary cats, pets, builds, friend washes); the server counts what the save did not hold into the optional save field `profile` and answers RequestProfile with the numbers; nothing opens by itself (ProfileRules, ProfileService, ProfileController, UI/ProfileCard); server and client; off by default
	"feedbackMailbox", -- (with feedback and townRing; issue 2185, Derek 2026-12-08) the feedback mailbox stands on Bubble Square (Model-Agent's CleanACat_Prop_FeedbackStand until a red mailbox model lands), its hand prompt Tell us opens the same Send feedback card; with it on, the stand in each spa and Settings' Send feedback button go away; the town map gets a Feedback pin; same SendFeedback checks, limits and Feedback_v1 save, no names or ids; server and client; off by default
	"indexTabs", -- (issue 2189, Derek 2026-12-08) the Index button opens the tabbed Index: Cats, Pets and Cosmetics tabs with counts, rarity chips with bars, "?" cards for what is not found yet (its chance still shown) and a side panel with where to get the picked one; the Index milestones claim from it as before (UI/IndexTabs, IndexTabRules); client only; off by default
	"eventGacha", -- (with christmasEvent; issue 2194, event-gacha spec) snow globe rolls at the Event Booth: x1, x5 and x10 for 100, 475 and 900 bells give one of the 11 Winter Bells items each, every chance shown on the card and a full odds page first (EventGachaRules: Rare 75%, Epic 20%, Legendary 5%), a Legendary sure at least once every 20 rolls (save field bellsGacha), a duplicate gives shards and shards buy the featured items Jingle, GingerbreadCounter and LitTree; the fixed price bell shop closes while on; look only, no buffs (EventGachaRules, EventGachaService); off by default
	"eventGachaRobux", -- (with eventGacha; issue 2194) the same snow globe rolls for Robux (products GachaOne, GachaFive, GachaTen; same odds and pity), a paid random item: shown and sold only where PolicyService says paid random items are not restricted for that player (CrateShopService gate), checked again before the prompt; held off in dev and live until Review-QA and Derek pass the policy check; off by default
	"achievements", -- (issue 2184) tiered achievements: six ongoing tracks (cats washed, great washes, coins earned, crates opened, very dirty cats, bows tied) whose tiers rise (10, 25, 50 washes and on, doubling after the listed ones); a tier reached waits for a tap on the Trophies card (HUD More tray, from 1 hour of play) and pays coins, a crate every fifth tier and 20 CatPass points (one a day); counting is server side from the first join; nothing opens by itself (AchievementRules, AchievementService, AchievementController, UI/AchievementCard); off by default
	"achievementTitles", -- (issue 2184, with achievements) achievement titles: tiers 3, 5 and 7 of each track unlock a title (18); each owned title gives +1% of a pet perk (faster wash, patience, rare cats or faster helpers, never coins), the worn one +3%, +5% or +8% instead, all inside PerkRules caps with pets and the Cat Index; the worn title shows on the spa sign; tap a title on the Trophies card to wear it (TitleRules, AchievementService, PetService.perks, UI/AchievementCard, SpaSignController); off by default
	"goalPath", -- (issue 2182, Derek 2026-12-08: "make sure the goals actually follow the milestones that people would hit along the way") the Next goal follows GuideRules.PATH, the path a new player walks today, in place of STEPS: Wash a cat, Hire Jo, a play gift, Bubble Soap, the Second Tub, a check in gift, a special visitor, a crate, Give Jo a pet, the Waiting Chairs and Wood Counter, Wash 5, a dirty cat, an Index reward, Level up Jo, Spa Tier 2, the Third Tub, the Cat Hotel, Sam, a fuse, Wash 20, Spa Tier 3, the Fourth Tub, the Garden, then Wash N for ever; a save moves to the same or next step on the other list as the switch moves (GuideRules.follow, at kept as PATH_BASE + place, no new save field); server pays as before; first session; off by default
	"collectionBonus", -- every cosmetic nobody pays Robux for (Winter Bells outfits and looks, CatPass free track outfits and looks) adds +0.4% rare cats, more at 3, 7 and 12 owned, inside the PerkRules caps; no item keeps its own buff (CollectionRules, PetService.perks, issue 2191)
	"cosmeticsMenu", -- (with passWear) a small round Looks button opens a window of every pet outfit and spa look in two tabs, on, owned or locked with where it comes from, the collection bonus on top; a tap wears or takes off through the existing wear remote (UI/CosmeticsWindow, CosmeticsController, CosmeticsViewRules, issue 2195)
	"spaHearts", -- (issue 2187, Derek 2026-12-08) a small wooden heart sign at each spa's gate, beside its name sign, shows a heart picture and the spa's heart count; another player taps it once to like that spa (one like per player per spa, never their own, checked on the server; a repeat tap shows the filled heart and does nothing); no reward and never sold; the count and liker keys live in the owner's save (spaHearts) and no names or ids go to clients (SpaHeartRules, SpaHeartService, SpaHeartController; remotes LikeSpa and SpaHeartLiked); server and client; off by default
	"adventStar", -- (issue 2225, with passWear and advent) the advent star door 24 gives is a spa look the player keeps for good: Model-Agent's gold star (CleanACat_Theme_AdventStar) hangs over the room's middle in the theme slot, worn like a CatPass theme and listed in the CatPass and Looks windows only once owned; it goes on by itself on door 24 while no theme is on; stays owned after the event (PassWearRules.KEPT, withKept; PassWearService, AdventService); no new remote or save field; off by default
	"stuckPointer", -- (issue 2211, Derek's barber game references 2026-12-08: "build this for now") after 45 s with nothing useful done (no coins, goal, wash, carry or window change) a big hand bounces over the HUD button of the Next goal's window and a small Next goal card with Go shows high in the middle; Go does what the goal card's Go does; never during a wash, a window, the recap or the tutorial; the same goal at most once every 4 minutes; Reduced Motion holds the hand still; nothing opens by itself (StuckRules, UI/StuckPointer, StuckPointerController); needs guideQuest; client only; off by default
	"gettingStarted", -- (issue 2210, from Derek's barber game references) in a player's first days the side panel's guide card becomes one Getting Started line in place of the quests: "Goal 5 / 24" with the reward, the next goal's picture and words, and seven day dots ending in the check in card's day 7 prize (no countdown; days played, hidden once the first card is done); a tap anywhere on the card shows the way as the Go button did (that button hides; Claim stays); after the fixed goal list ends the card is the usual Next goal again (GettingStartedViewRules, UI/HUD/QuestTracker); needs guideQuest and guideGo, the day row needs checkinCard; client only; first session; off by default
	"hudQuick", -- (issue 2193, Derek 2026-12-08: "just like a quick menu on the left ... smaller buttons on the top of the screen just for claiming things"; "build this for now") the HUD becomes a quick menu of five pictures on the left with no boxes (Shop, Build, Cats, Helpers, Claim) and Quests, Daily and the gear as small pills in Roblox's top bar row; Pets, Supplies, the CatPass and the free cat are picture tabs of Cats, Shop, Quests and Claim (UI/WindowTabs); no More arrow, tray, Map button or round play gifts present (UI/HUD/SideButtons, UI/PlayGiftLadder, PlayGiftController); client only; off by default
	"toolLocks", -- (issue 2212) the Upgrades tab of the Build window also lists every bow tier after the next one, dark with a lock, the picture of the bow bought before it, its tier number and what it pays; no button, tiers still go in order (BuildViewRules.upgrades, UI/BuildWindow); client only; off by default
	"buildPieces", -- (issue 2213) with spaTiers, the next spa tier's pieces are numbered: each piece's row wears its number on its picture, and the waiting tier up's row shows every piece as a number and a picture, ticked once built; no Robux skip (BuildViewRules.numberPieces, UI/BuildWindow); client only; off by default
	"questPassAwards", -- (with questTabs; issue 2215) the Quests window gets two more tabs after Today and This week: Awards (each achievement track with its picture, stars, bar and next reward, a Claim while a star waits, and the titles the tracks give under a Titles head with Wear) while the achievements controller sends tracks, and Pass (the CatPass level, bar, days left, the next level's two rewards and one Open button that opens the CatPass window, with a red dot while rewards wait) while a season runs; the Trophies button leaves the HUD and its "!" moves to Quests (AchievementController feeds the tab the same rows and titles and sends the same claim and wear remotes); the weekly crate stays the This week card (crateRow) as the row has no room for the banner (UI/QuestBook, UI/QuestTabs, QuestTabsViewRules); client only; off by default
}

LiveFlags.OFF_BY_DEFAULT = {
	scrubPrototype = true,
	scrubEffects = true,
	revealEffects = true,
	fluffEffects = true,
	spaMusic = true,
	uiSounds = true,
	claimFx = true,
	counterSounds = true,
	coinBump = true,
	trailBold = true,
	boxGuide = true,
	pillPointer = true,
	catWalkStand = true,
	tubLife = true,
	joArrive = true,
	washPops = true,
	carryBlink = true,
	photoFx = true,
	zoomCap = true,
	sudsVoice = true,
	joPrice = true,
	washPace = true,
	gradeStars = true,
	toastCards = true,
	toastMiddle = true,
	rewardPop = true,
	contextAsks = true,
	openingBonus = true,
	counterCardFx = true,
	counterSlim = true,
	helperPopFx = true,
	catMotion = true,
	dryEffects = true,
	toolsBoard = true,
	customers = true,
	strays = true,
	catIndex = true,
	builds = true,
	spaPlot = true,
	onboardingFunnel = true,
	scrubTurn = true,
	longBuildOffer = true,
	spaVisitors = true,
	stations = true,
	customerFigures = true,
	scrubFeel = true,
	streetLoadTest = true,
	comfortSettings = true,
	springUi = true,
	spawnView = true,
	queuePick = true,
	gameHud = true,
	recapCard = true,
	settingsCard = true,
	catIndexWindow = true,
	queueWindow = true,
	tutorialDim = true,
	tutorialTip = true,
	tutorialTrail = true,
	windowsHideControls = true,
	sudsWash = true,
	sudsMascot = true,
	bubbleBath = true,
	pawdicure = true,
	proBrush = true,
	openingBox = true,
	carryHold = true,
	skyDraft = true,
	worldBackdrop = true,
	photoCamera = true,
	washView = true,
	smallPrompts = true,
	autoTool = true,
	toolCursor = true,
	toolOnCat = true,
	customerCarry = true,
	washScene = true,
	tubFill = true,
	washScreen = true,
	carryShared = true,
	openingReplay = true,
	sudsBubble = true,
	recapSide = true,
	washChecklist = true,
	spaSign = true,
	placeAfterHop = true,
	latherFoam = true,
	trailLine = true,
	townsfolk = true,
	customerWalk = true,
	washMeter = true,
	dirtLevels = true,
	heartBar = true,
	promptFocus = true,
	bowTiers = true,
	workers = true,
	specialVisitors = true,
	barSpacing = true,
	boardKeys = true,
	lineSwap = true,
	pets = true,
	tubBuilds = true,
	benchGrow = true,
	tutorialBench = true,
	crateWindow = true,
	petsWindow = true,
	finishNow = true,
	tipJar = true,
	lineReuse = true,
	checkinCard = true,
	quests = true,
	questTracker = true,
	passes = true,
	starterPack = true,
	crateShop = true,
	benchSave = true,
	landscapeLock = true,
	askQueue = true,
	giftStand = true,
	visiting = true,
	friendBonus = true,
	staffRename = true,
	helpersWindow = true,
	helperPets = true,
	recapEvery = true,
	petLines = true,
	menuContrast = true,
	buttonArrive = true,
	leaveLines = true,
	hudTidy = true,
	buildWindow = true,
	buildTabs = true,
	fewerPills = true,
	freeRewards = true,
	likeAsk = true,
	likeAskPurchase = true,
	notifyAsk = true,
	favouriteAsk = true,
	spawnSide = true,
	respawnCamera = true,
	helperPopups = true,
	counterLine = true,
	counterCards = true,
	bigSpa = true,
	counterCrate = true,
	catWalkOut = true,
	foamStep = true,
	bowDrag = true,
	helperFetch = true,
	humanBuilder = true,
	giftCrate = true,
	giftFlow = true,
	likeHowTo = true,
	wideStreet = true,
	petMenuOnly = true,
	washSides = true,
	showerAim = true,
	outdoorWalk = true,
	tipTake = true,
	noVisitBoard = true,
	coinLadder = true,
	launchSale = true,
	menuOnly = true,
	resetSave = true,
	petSingles = true,
	expansionDoor = true,
	starterCard = true,
	starterFloat = true,
	shopRevamp = true,
	menuContrast2 = true,
	menuContrast3 = true,
	shortText = true,
	noVipRoom = true,
	windowClear = true,
	giftGroupOnly = true,
	groupVerify = true,
	starterNoClock = true,
	feedback = true,
	catHotel = true,
	starterPet = true,
	starterBuilder = true,
	hotelNotify = true,
	helperWash = true,
	starterClear = true,
	loafCarry = true,
	windowWalk = true,
	catIdles = true,
	heldDirt = true,
	cheerFx = true,
	helperSettle = true,
	counterDirt = true,
	recapAfterWalk = true,
	leaveOnTake = true,
	firstPreload = true,
	bubbleTitle = true,
	walkFloor = true,
	doneBusy = true,
	guideHold = true,
	catIndexTidy = true,
	shopInfo = true,
	signFace = true,
	adJumpClear = true,
	trackerClear = true,
	adInfoClear = true,
	starterStrip = true,
	loafClear = true,
	settingsGrid = true,
	goalArrow = true,
	introWide = true,
	boxArrow = true,
	tierSlots = true,
	sudsHome = true,
	doorLead = true,
	jointWrite = true,
	idleFlow = true,
	slowPrint = true,
	carrySize = true,
	rinseSlow = true,
	bubbleSides = true,
	petWalk = true,
	tubSplash = true,
	staffClear = true,
	washHome = true,
	rollBurst = true,
	sleepSmooth = true,
	headLook = true,
	walkTurn = true,
	buildMoment = true,
	introFollow = true,
	printTick = true,
	legTuck = true,
	catLate = true,
	buySound = true,
	tapSound = true,
	catRest = true,
	crateTrot = true,
	idleLife = true,
	buyGuard = true,
	starterAlways = true,
	doorGate = true,
	stepPlanWait = true,
	jointParts = true,
	helperSpray = true,
	washSettle = true,
	washSolo = true,
	helperStats = true,
	ownerPickup = true,
	mudTurnNow = true,
	counterPills = true,
	petBreakdown = true,
	clawSnip = true,
	bowGuide = true,
	benchSix = true,
	washPause = true,
	fetchWalkHome = true,
	foamStick = true,
	meterFresh = true,
	crateCorner = true,
	crateTip = true,
	petRoll = true,
	catStash = true,
	helperTubLabel = true,
	checkinPlus = true,
	washShowHow = true,
	oddsLook = true,
	boxTip = true,
	crateRug = true,
	moreCats = true,
	buildCatalogue = true,
	leadFirstOnly = true,
	noBuildPads = true,
	doorSign = true,
	rinser = true,
	towelRack = true,
	groomingRoom = true,
	cafeCorner = true,
	sunDeck = true,
	leaveCleanup = true,
	splitTests = true,
	holdout = true,
	splitStarterLook = true,
	splitStarterClock = true,
	splitShowHow = true,
	sceneSkip = true,
	ownerTest = true,
	liveEvents = true,
	showHowClear = true,
	shadowTrim = true,
	indexScroll = true,
	inkReach = true,
	hudRead = true,
	petsRead = true,
	plainWords = true,
	saveKeep = true,
	coinBand = true,
	carrierOneCat = true,
	starterStay = true,
	clawClear = true,
	petOddsRead = true,
	oddsCorner = true,
	bowFront = true,
	toastTop = true,
	stepHint = true,
	buildTrack = true,
	greenWords = true,
	petPerks = true,
	indexMilestones = true,
	crateMenu = true,
	questTabs = true,
	buildRead = true,
	takePill = true,
	takeTheme = true,
	leaveScreen = true,
	hudCompact = true,
	buildPin = true,
	showHand = true,
	handPicture = true,
	chipFit = true,
	localCustomers = true,
	flatCustomers = true,
	onePointer = true,
	figureWatch = true,
	counterSeat = true,
	bonusPics = true,
	dayEvents = true,
	equipBest = true,
	moreArrow = true,
	firstPointer = true,
	bigSteps = true,
	bowAtRest = true,
	washClear = true,
	spaSupplies = true,
	buildOrder = true,
	dailyThree = true,
	quietNotices = true,
	awayCoins = true,
	scrubReach = true,
	calmStart = true,
	guideQuest = true,
	crateRowFit = true,
	windowRefit = true,
	scrubWear = true,
	turnWait = true,
	checkinTap = true,
	boardFade = true,
	crateBanner = true,
	dayTheme = true,
	quickPrint = true,
	buildShow = true,
	toastUnderTip = true,
	pickTipClear = true,
	tipTray = true,
	foamBuild = true,
	hudRoom = true,
	petsTidy = true,
	dayCycle = true,
	catPoof = true,
	revealFx = true,
	starSplit = true,
	liftNear = true,
	washSeal = true,
	helperMud = true,
	petCard = true,
	clipperSoft = true,
	crateBuyRow = true,
	bowPop = true,
	settingsMain = true,
	indexNext = true,
	supplyRow = true,
	fuseShow = true,
	indexBonus = true,
	clawRingSmall = true,
	askCalm = true,
	checkinShow = true,
	builderRounds = true,
	helperPuff = true,
	tipToss = true,
	helperTubLife = true,
	stepCues = true,
	pickupPointer = true,
	petReveal = true,
	jarFullFx = true,
	helperPetFollow = true,
	buildSite = true,
	rinseLocal = true,
	pawCarry = true,
	badgeHammer = true,
	counterHop = true,
	stretchSoft = true,
	buildNudge = true,
	busyOffer = true,
	finishPill = true,
	fiveStars = true,
	mudSight = true,
	starterSolid = true,
	waitSign = true,
	hotelMenu = true,
	recapControls = true,
	showLit = true,
	buildTabPics = true,
	bowTable = true,
	guideSmall = true,
	spaTidy = true,
	indexSpecial = true,
	pillBell = true,
	walkAround = true,
	coinOffer = true,
	coinSideBySide = true,
	inviteChip = true,
	rareMore = true,
	stepOrder = true,
	starterSlow = true,
	rareSteps = true,
	litShown = true,
	pickTool = true,
	stepWords = true,
	questPictures = true,
	brushParts = true,
	joinQuiet = true,
	bowTableSeen = true,
	tubTapFar = true,
	indexCalm = true,
	buildPrice = true,
	busyBuy = true,
	slotPics = true,
	starsPlain = true,
	dayLower = true,
	fuseSoft = true,
	newCoats = true,
	jarFill = true,
	rarityMark = true,
	clawOne = true,
	fewToasts = true,
	crateWeek = true,
	supplyShop = true,
	crateBuyTidy = true,
	waitLeft = true,
	coinJar = true,
	helperTen = true,
	supplyStack = true,
	buildLines = true,
	waitSeats = true,
	guideGo = true,
	guideClaim = true,
	pawSmall = true,
	calmWords = true,
	redStrike = true,
	tipHintOff = true,
	petOneLine = true,
	cheerClear = true,
	busyRows = true,
	crateOpenNow = true,
	fingerHint = true,
	hintOnCat = true,
	specialGoal = true,
	rarityRing = true,
	spongeBig = true,
	catBack = true,
	checkinBest = true,
	buildPark = true,
	coinsAll = true,
	catVariants = true,
	checkinToday = true,
	catPass = true,
	catPassPaid = true,
	arrivalClock = true,
	trailDoor = true,
	firstCalm = true,
	barSpread = true,
	cratePics = true,
	hotelWing = true,
	counterGrow = true,
	passPaidEarly = true,
	spaTiers = true,
	hotelPets = true,
	toolAuto = true,
	backStands = true,
	dropButton = true,
	passWear = true,
	crateTypes = true,
	spaInside = true,
	bowClear = true,
	hotelBig = true,
	counterSteps = true,
	hotelRooms = true,
	buildBits = true,
	crateKinds = true,
	ownerSit = true,
	hotelRing = true,
	hotelRoll = true,
	goSmall = true,
	builtGone = true,
	starterTidy = true,
	toastNear = true,
	inkHoles = true,
	cardAfterCrate = true,
	passLayout = true,
	tubLookFx = true,
	hotelPetZ = true,
	crateRow = true,
	goalPics = true,
	builderAd = true,
	petFaces = true,
	tubLook = true,
	buildDay = true,
	storeTabs = true,
	streetBoard = true,
	boardNext = true,
	feedbackStand = true,
	codes = true,
	treatsBoard = true,
	helperLooks = true,
	streetArch = true,
	closedSpa = true,
	codeStall = true,
	winterFx = true,
	townRing = true,
	townMap = true,
	returnGift = true,
	christmasEvent = true,
	townBoards = true,
	townStall = true,
	eventBooth = true,
	foamSplit = true,
	washTool = true,
	popupHold = true,
	badges = true,
	playGifts = true,
	onboardingV2 = true,
	playtimeV2 = true,
	washFunnel = true,
	shopFunnel = true,
	starterFunnel = true,
	returnFunnel = true,
	washFunnelV2 = true,
	returnFunnelV2 = true,
	foamCoat = true,
	townSky = true,
	rareShout = true,
	advent = true,
	townGift = true,
	crateLuck = true,
	friendWash = true,
	profile = true,
	feedbackMailbox = true,
	indexTabs = true,
	eventGacha = true,
	eventGachaRobux = true,
	achievements = true,
	achievementTitles = true,
	goalPath = true,
	collectionBonus = true,
	cosmeticsMenu = true,
	spaHearts = true,
	stuckPointer = true,
	gettingStarted = true,
	hudQuick = true,
	toolLocks = true,
	buildPieces = true,
	questPassAwards = true,
	adventStar = true,
} :: { [string]: boolean }

-- (issue 2246) The two lists above are closed: never add a line to them. GitHub's merge ignores the union rule in
-- .gitattributes, so two pull requests that each appended a switch there conflicted every time one merged. A new
-- switch is one file of its own in the folder SWITCH_FOLDER beside this module (src/shared/LiveFlagSwitches/), named
-- after the switch, with what it does in a comment on top and one line of code:
--   return { default = "off" }   -- off unless the store says true (a new feature: copy exampleFeature.luau)
--   return { default = "on" }    -- on unless the store says false (a kill switch)
-- Its key joins KEYS after the closed list's keys, in name order, and an "off" one joins OFF_BY_DEFAULT, so the API
-- (KEYS, OFF_BY_DEFAULT, isOn) is the same. flags.sh, the UI gate and the line check read the folder the same way.
LiveFlags.SWITCH_FOLDER = "LiveFlagSwitches"

-- The folder's switches as (key, default) pairs, in name order. On a client this waits for the game to load first:
-- a switch whose file had not arrived yet would read as a plain key, which is ON, so an off-by-default feature could
-- show for a moment. A file that does not return { default = "off" | "on" } is skipped with a warning (the LiveFlags
-- spec fails on it, so it never merges).
local function folderSwitches(): { { key: string, off: boolean } }
	local out: { { key: string, off: boolean } } = {}
	local ok, loaded = pcall(function()
		return game:IsLoaded()
	end)
	if ok and loaded == false and RunService:IsClient() then
		game.Loaded:Wait()
	end
	local parent = script.Parent
	local folder = parent and parent:FindFirstChild(LiveFlags.SWITCH_FOLDER)
	if not folder then
		return out
	end
	local entries = folder:GetChildren()
	table.sort(entries, function(a: Instance, b: Instance): boolean
		return a.Name < b.Name
	end)
	for _, entry in entries do
		if entry:IsA("ModuleScript") then
			local spec: any = (require :: any)(entry)
			local default = type(spec) == "table" and spec.default or nil
			if default == "off" or default == "on" then
				table.insert(out, { key = entry.Name, off = default == "off" })
			else
				warn(
					"LiveFlags: "
						.. entry.Name
						.. ' does not return { default = "off" } or { default = "on" }; skipped'
				)
			end
		end
	end
	return out
end

for _, switch in folderSwitches() do
	table.insert(LiveFlags.KEYS, switch.key)
	if switch.off then
		LiveFlags.OFF_BY_DEFAULT[switch.key] = true
	end
end

-- What a stored value means for a key. `stored` is whatever the DataStore returned (nil when missing).
function LiveFlags.resolve(key: string, stored: unknown): boolean
	if LiveFlags.OFF_BY_DEFAULT[key] then
		return stored == true
	end
	return stored ~= false
end

-- What the ALL_ENTRY entry `all` stores for `key`: nil when `all` is not a table or has no such key, which then
-- means the same as a missing entry did in the one-entry-per-switch layout.
function LiveFlags.storedIn(all: unknown, key: string): unknown
	if type(all) ~= "table" then
		return nil
	end
	return (all :: { [any]: unknown })[key]
end

-- The switch as the store has it, the same in every server and on every client (no per-player answer).
function LiveFlags.isOnForAll(key: string): boolean
	return LiveFlags.resolve(key, ReplicatedStorage:GetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. key))
end

-- (issue 1398) On a client only: a per-player answer for a switch, given the store's. The split tests' controller
-- sets it once, so a switch in a running split is on for one half of players only. Nil everywhere else, and the
-- server never has one, so server code always reads the store's answer.
local override: ((key: string, on: boolean) -> boolean)? = nil
function LiveFlags.setOverride(fn: ((key: string, on: boolean) -> boolean)?)
	if RunService:IsServer() then
		return
	end
	override = fn
end

-- Is the switch on right now? Works on the server and the client. Before LiveFlagService's first read the
-- attribute is missing, which gives each switch its default. On a client, a split test can answer for this player
-- (setOverride); an override that errors falls back to the store's answer.
function LiveFlags.isOn(key: string): boolean
	local on = LiveFlags.isOnForAll(key)
	local fn = override
	if fn then
		local ok, answer = pcall(fn, key, on)
		if ok and type(answer) == "boolean" then
			return answer
		end
	end
	return on
end

-- Has this server read the switches yet (READ_ATTRIBUTE)?
function LiveFlags.read(): boolean
	return ReplicatedStorage:GetAttribute(LiveFlags.READ_ATTRIBUTE) == true
end

-- Yields until the first read is done, at most `seconds` (default READ_WAIT_SECONDS). True when it was read.
function LiveFlags.waitForRead(seconds: number?): boolean
	local deadline = os.clock() + (seconds or LiveFlags.READ_WAIT_SECONDS)
	while not LiveFlags.read() and os.clock() < deadline do
		task.wait(0.1)
	end
	return LiveFlags.read()
end

return LiveFlags
