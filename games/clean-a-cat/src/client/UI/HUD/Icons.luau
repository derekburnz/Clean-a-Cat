--!strict
-- HUD icons: the ONE place an icon image is set (#210). Derek picked Model-Agent's 3D renders "for now"
-- (CleanACat_Icon_Hud_*, 512 px), so a later swap must touch only IMAGES. The ids are group-owned uploads (Creampuff
-- Games, 2026-11-24, Model-Agent); one without an upload yet stays "" and draws its stand-in: a glyph on a coloured
-- tile. A picture still in moderation draws blank until Roblox approves it. Model icons are drawn at 48 real px or
-- larger and are never scaled by TextSize.
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")

local Icons = {}

-- name -> "rbxassetid://<id>" once uploaded under the group (rule 18); "" draws the stand-in.
Icons.IMAGES = {
	-- the HUD coin with a star on its face (Model-Agent, Derek 2026-11-27 12:50 PM ET: "star is fine"; upload run 46046127946)
	Coins = "rbxassetid://108922632736355",
	Index = "rbxassetid://121227338658862",
	Settings = "rbxassetid://118282050361608",
	-- the wash tools (issue 1698; Model-Agent's pictures, upload runs 47410238186 and 47418513706)
	Sponge = "rbxassetid://137838826664888",
	Brush = "rbxassetid://137755714323755",
	-- a pink ribbon bow, redrawn (issue 4187: the first, two round puffs, did not read as a bow; gate PR 4209, group
	-- upload run 51494842164); was 134446077497785
	Bow = "rbxassetid://104454034210496",
	Camera = "rbxassetid://81858835488207",
	Perfume = "rbxassetid://110619578940495", -- the perfume step (rareSteps, issue 1721): Model-Agent's PR 1908, upload run 47706917390
	Star = "rbxassetid://79608175953496",
	-- (recapStars, issue 4762) the wash card's score: a big gold star with a dark edge and a shine, and the same star
	-- empty with a grey edge (library/areas/ui/tools/recap_star.py); upload run 52188154023
	StarBig = "rbxassetid://119743016995956",
	StarEmpty = "rbxassetid://114754636685306",
	Trophy = "rbxassetid://113654542158578", -- (achieveLook, issue 5174) the Achievements tab (library/areas/ui/tools/trophy.py)
	Paw = "rbxassetid://107223055953057",
	Heart = "rbxassetid://76458853696811",
	-- (feedbackPics, issue 3889) the Send feedback choices: a worried cat, a ladybug, a light bulb (hud_icons.py;
	-- gate PR 3902, group upload run 51088832925)
	Stuck = "rbxassetid://109487196574251",
	Bug = "rbxassetid://78923496344895",
	Idea = "rbxassetid://98420296585104",
	-- the like how-to's loop (issue 869): no hands (Model-Agent's PR 976); the filled heart is the approved Heart, the
	-- grey heart and the tap dot passed Review-QA's image gate (upload-asset run 45940088945)
	HeartFilled = "rbxassetid://76458853696811",
	RingPuff = "rbxassetid://113448726935917",
	HeartOutline = "rbxassetid://98146759736466", -- the like how-to's empty heart, no hands (issue 869)
	TapDot = "rbxassetid://112847264343092", -- the like how-to's tap dot (issue 869)
	Station = "rbxassetid://123888181775346",
	Gear = "rbxassetid://118282050361608", -- the Settings render
	Gift = "rbxassetid://111988171087116",
	Music = "rbxassetid://121194068527540",
	Speaker = "rbxassetid://86682357409787",
	Shake = "rbxassetid://85720072168320",
	Sparkle = "rbxassetid://109429421000897",
	Dice = "rbxassetid://129990093520857",
	Check = "rbxassetid://74659087291165",
	Crown = "rbxassetid://104854723012308",
	Lock = "rbxassetid://113173528545537",
	Calendar = "rbxassetid://114801365400867", -- the CatPass's days left (group upload 2026-12-07, gate PR 1943)
	Leaf = "rbxassetid://126530559715010", -- the Uncommon mark's leaf (issue 1724; group upload 2026-12-07, gate PR 2003)
	Mud = "rbxassetid://137792046843119",
	Tangles = "rbxassetid://115237769890322",
	Wet = "rbxassetid://94261429421876",
	Smell = "rbxassetid://90154094606142", -- the Bubble Bath's need (#267)
	Claws = "rbxassetid://103500513726470", -- the Pawdicure's need (#267)
	Pointer = "rbxassetid://86511050552339",
	-- the same arrow in white with a dark rim, the wash tips' finger (calmFinger, issue 5362; upload run 52808477566)
	PointerWhite = "rbxassetid://136802711655252",
	-- the show-how hand, a paw pointing up (handPicture, issue 1704; Model-Agent's picture, upload run 47425770134)
	Hand = "rbxassetid://118978981681317",
	-- CleanACat_Icon_Hud_Helper. No cheek blush on people (issue 1140, PR 1157); was 73988627805858 with blush (#784)
	Helper = "rbxassetid://123201195323322",
	Tools = "rbxassetid://100929090324662",
	Build = "rbxassetid://84861881998122",
	-- the Build window's tab pictures (issue 1716, style guide; gate passed), group uploads 2026-12-09 (upload-asset run
	-- 48363154424, issue 2601). TabUpgrades is the renamed Upgrades menu's own picture with menuIcons on.
	-- TabUpgrades was redrawn for issue 2718 (two green arrows and a gold star; gate PR 2769, group upload run
	-- 48540394144; the first arrow was 73710313969187).
	TabUpgrades = "rbxassetid://134380641621071",
	-- the friend bonus circle and the invite chip (issue 2718): two cats' heads under a red heart; same gate and run
	Friends = "rbxassetid://96216444735318",
	TabBuildings = "rbxassetid://113609679301322",
	TabDecor = "rbxassetid://140369410518367",
	-- the HUD buttons' own pictures (Model-Agent, PR 706, group uploads 2026-11-26)
	Quests = "rbxassetid://80864490324180", -- a clipboard with a tick
	-- (townMap, issue 2047) the town map card: Model-Agent's top down town picture (1024 px, north up) and the six
	-- station pins, group uploads 2026-12-08 (shared folder Review-QA-Agent/upload-ids-2026-12-08b.txt)
	TownMap = "rbxassetid://85277632935371",
	-- (issue 2403) the new town ring and its winter look, and the pins drawn from each stand's new model (TownPinGift:
	-- the group reward stand at Spot_Gift); group upload run 48297958839, gate PR 2458
	TownMapWinter = "rbxassetid://100556451601495", -- while the winter town stands
	TownPinLeaderboards = "rbxassetid://90693874360503",
	TownPinStall = "rbxassetid://126398733956785",
	TownPinEventBooth = "rbxassetid://93385685102911",
	TownPinCodes = "rbxassetid://91224893098737",
	TownPinBoard = "rbxassetid://122288092954762",
	TownPinGift = "rbxassetid://125038818381841",
	-- (feedbackMailbox) the pin with a square post box (issue 2465); group upload run 49146328867 (issue 3050)
	TownPinFeedback = "rbxassetid://95340976520419",
	Home = "rbxassetid://121229482717924", -- the Home button's butter house (group upload 2026-12-09, issue 2131)
	-- (profile, issue 2192) the Profile button: the player's own avatar face (Icons.draw: Roblox's thumbnail
	-- of them, no upload); the stand-in draws where it cannot load (the cloud UI gate)
	Profile = "",
	Shop = "rbxassetid://75206569453389", -- a shopfront with a striped awning; soft below 48 px, so keep it 48+
	Pets = "rbxassetid://112809586144557", -- a lilac cat's head in a collar with a bell
	Crate = "rbxassetid://79856687835511", -- the pet crate with cat ears and a paw latch
	-- (passButton, issue 2565) the CatPass top bar button: a mint ticket with cat ears, a gold star and a pink stub;
	-- "" until its group upload, so its stand-in (a ticket) draws
	-- (pawLess, issue 3777) a CatPass point: a mint token with cat ears and a gold star (hud_icons.py pass_star);
	-- image gate PR 3816, group upload run 50842264389
	PassStar = "rbxassetid://104163954608639",
	CatPassTicket = "rbxassetid://123377600699263", -- (passButton) gate PR 2582; group upload run 48457279447 (issue 2713)
	-- (issue 2464) Finish now on the CatPass credits and a build's pill: a little house under a scaffold with a gold
	-- fast-forward badge; group upload run 49146328867 (issue 3050)
	Finish = "rbxassetid://127656787384912",
	Drop = "rbxassetid://98890822135012", -- the Drop pill (issue 2494): a butter arrow down onto a pad; run 49146328867
	-- a picture for each crate type (switch cratePics, issue 1937; group upload 2026-12-07, gate PR 1943)
	CrateBubble = "rbxassetid://131291371266207",
	CrateGarden = "rbxassetid://120353575891550",
	CrateGift = "rbxassetid://74587881089553",
	-- (groupGift, issue 4748) the group's FREE gift: the gift crate open and heaped with coins and little crates
	GiftOpen = "rbxassetid://125858037736543",
	CrateRoyal = "rbxassetid://136379330031671",
	CrateStar = "rbxassetid://133692314302823",
	CrateSnow = "rbxassetid://116324925811525", -- (snowCrate) group upload 2026-12-10 (PR 2684)
	CrateCosmetic = "rbxassetid://119501453040174", -- (cosmeticCrates, issue 4743) the coral crate with a coat hanger, group upload 2026-12-28
	-- the CatPass spa themes (issues 1883 and 1983; group upload 2026-12-07, gate PR 1943)
	ThemeMint = "rbxassetid://76681052876828",
	ThemePeach = "rbxassetid://129881349592412",
	ThemeLilac = "rbxassetid://116001501750680",
	-- CatPass season 2 (issue 4769; pictures of issues 4803 and 4859, group uploads of 2026-12-28)
	ThemeMoonbeam = "rbxassetid://109934421233494",
	ThemeRainbow = "rbxassetid://131567427312504",
	ThemeStarryNight = "rbxassetid://91883428838488",
	OutfitMoonCollar = "rbxassetid://93358731878623",
	OutfitNightCap = "rbxassetid://93669675430597",
	OutfitRainbowCloud = "rbxassetid://91141020618984",
	OutfitShootingStar = "rbxassetid://111764640365493",
	OutfitStarShades = "rbxassetid://94233275969145",
	OutfitStargazerHat = "rbxassetid://120165237410026",
	-- two helpers side by side (CleanACat_Icon_Hud_HelpersTeam, Model-Agent, issue 1110, Derek 2026-11-27 on the apron:
	-- "this icon sucks remake it"; image gate passed). Was the staff apron 75869829179271, before that Jo's head
	-- Redrawn with no blush and no bun (issue 1140, PR 1157); was 97491083681037.
	Helpers = "rbxassetid://78834821759974",
	-- each helper's own smooth bust (issue 1036, Derek: "redo the picture for helpers it looks blocky and mid and it
	-- shouldn't be the same as the first worker"; Model-Agent's uploads to the group, 2026-11-27)
	-- No cheek blush (issue 1140, PR 1157); were 85051325996520, 73703341255691 and 114806114354624.
	StaffJo = "rbxassetid://86292066061547",
	StaffSam = "rbxassetid://137497050009536",
	StaffLou = "rbxassetid://100672899850632",
	-- (helperLooks, issue 1747) Model-Agent's six more staff looks and the four smock pictures (PR 2036), group uploads
	-- from Review-QA's run of 2026-12-08
	StaffAsh = "rbxassetid://113211965112160",
	StaffRobin = "rbxassetid://135657163932125",
	StaffNoor = "rbxassetid://129824895744826",
	StaffWren = "rbxassetid://85680849160628",
	StaffMax = "rbxassetid://125676539851475",
	StaffRemy = "rbxassetid://97560749803430",
	StaffSmockMint = "rbxassetid://92128490170019",
	StaffSmockSky = "rbxassetid://125109936802451",
	StaffSmockButter = "rbxassetid://101863168843687",
	StaffSmockSage = "rbxassetid://114632986185194",
	-- the shop's big card pictures (issues 1030 and 1031, Model-Agent): their x2, x3 or +1 is drawn in the picture
	ShopExtraWorker = "rbxassetid://78948647848298", -- the slim girl (issue 5175), as ShopCardExtraWorker; was 72323313233502
	-- 2x and 3x remade so the two look apart (issue 1122): two coin stacks, and a chest
	ShopCoins2x = "rbxassetid://71955337810834",
	ShopCoins3x = "rbxassetid://118344697143431",
	ShopCoins4x = "rbxassetid://127052290549461", -- 4x Coins (issue 2368): a mint wagon heaped with coins and "4x"
	ShopCatPass = "rbxassetid://78439581687613", -- (issue 2720) the CatPass card and tab: a white cat-eared ticket, pink paw, gold stub
	ShopEveryPass = "rbxassetid://107961307994183", -- Every Pass (issue 2475): a gold crown on a lilac cushion
	ShopBuilder2 = "rbxassetid://105410384504894", -- no blush (issue 1140); was 79901743380915
	ShopGoldenSponge = "rbxassetid://89559848537020",
	ShopPetSlot2 = "rbxassetid://114149856510592",
	-- Midas, the starter pack's golden pet, whole with sparkles (issue 1090, Model-Agent's PR 1093, group upload run
	-- 46012351823 after Review-QA's image gate)
	ShopStarterPet = "rbxassetid://75389504028903",
	-- (starterPlain, issue 4190) Midas whole with nothing round him: the whole-pet portrait the Pets window already
	-- draws (PortraitIds PetWhole_Midas, CleanACat_UI_Portrait_PetWhole_Midas), so no new upload
	ShopStarterPetPlain = "rbxassetid://135116722117675",
	-- (dailyRich, issue 4739) the Daily card's two pet days (CheckinViewRules.icon): the whole-pet portraits the Pets
	-- window already draws (PortraitIds, the same names), so no new upload
	PetWhole_Dragon = "rbxassetid://75767336271883",
	PetWhole_King = "rbxassetid://71021851709328",
	-- each build, tool and paid bow its own picture (issue 1122, Model-Agent's group uploads 2026-11-27 after the image
	-- gate; BuildViewRules.buildIcon, toolIcon and bowIcon pick these names)
	ShopBuildBrushTable = "rbxassetid://134838156181235",
	ShopBuildDryer = "rbxassetid://113752193949870",
	ShopBuildBubbleBath = "rbxassetid://119011776128951",
	ShopBuildPawdicure = "rbxassetid://103012559669119",
	ShopBuildSecondTub = "rbxassetid://107311962709814",
	ShopBuildThirdTub = "rbxassetid://70697308780805",
	ShopBuildFourthTub = "rbxassetid://127426724307729",
	ShopBuildGarden = "rbxassetid://123151974285073",
	ShopBuildCatHotel = "rbxassetid://118129881118187",
	ShopBuildHotelRoom3 = "rbxassetid://91255774144520",
	ShopBuildHotelRoom4 = "rbxassetid://79200153366694",
	-- the Build catalogue's rows (switch buildCatalogue, issue 1374; Model-Agent's group uploads, run 46411638118)
	ShopBuildFrontGarden = "rbxassetid://120397455963285",
	ShopBuildCounter1 = "rbxassetid://127895734248569",
	ShopBuildCounter2 = "rbxassetid://99913627851056",
	ShopBuildCounter3 = "rbxassetid://97635439484189",
	ShopBuildCounter4 = "rbxassetid://98877085709702",
	ShopBuildPottedPlants = "rbxassetid://110671557503518",
	ShopBuildBubbleWallpaper = "rbxassetid://102222727545388",
	ShopBuildFishTank = "rbxassetid://102206964286819",
	ShopBuildChandelier = "rbxassetid://88996364713452",
	ShopBuildRugSet = "rbxassetid://71416731886622",
	-- (expeditionBoard, issue 3622) the Expedition Desk's theme pictures, CleanACat_Icon_Expedition_*: a cat in the
	-- explorer hat in a garden, at a fish stall, on a roof under the moon, on a cloud island. Group upload run
	-- 50576195189 (image gate PR 3643); ExpeditionBoardRules.picture draws the theme stand-in where an id is blank
	ExpeditionGarden = "rbxassetid://74641766996741",
	ExpeditionFish = "rbxassetid://105101053954173",
	ExpeditionRooftops = "rbxassetid://96998995731561",
	ExpeditionCloud = "rbxassetid://82354466634226",
	-- the catalogue's later rows (switches doorSign, rinser, towelRack, groomingRoom, cafeCorner; Model-Agent's
	-- group uploads, run 46450933124)
	-- the seats outside (switch waitSeats; upload run 47709891389)
	ShopBuildWaitSeats1 = "rbxassetid://83928355723194",
	ShopBuildWaitSeats2 = "rbxassetid://124817245620921",
	ShopBuildWaitSeats3 = "rbxassetid://86802156084702",
	ShopBuildSpaSign1 = "rbxassetid://80287511783388",
	ShopBuildSpaSign2 = "rbxassetid://81955730751533",
	ShopBuildSpaSign3 = "rbxassetid://76120021736394",
	ShopBuildRinser1 = "rbxassetid://72853845462758",
	ShopBuildRinser2 = "rbxassetid://118580889490527",
	ShopBuildRinser3 = "rbxassetid://91288173877791",
	ShopBuildRinser4 = "rbxassetid://86167192586381",
	-- the tub look (switch tubLook; Review-QA's id list of 2026-12-07, gate PR 1943): wood, porcelain, marble, gold
	ShopBuildTubLook0 = "rbxassetid://120798843135856", -- the tin tubs (helperTabs' first card, issue 2218; PR 2221)
	ShopBuildTubLook1 = "rbxassetid://84347953960441",
	ShopBuildTubLook2 = "rbxassetid://98285400734172",
	ShopBuildTubLook3 = "rbxassetid://102543636277159",
	ShopBuildTubLook4 = "rbxassetid://88186612383513",
	-- the spa tier ups (switch spaTiers; Review-QA's fourth id list of 2026-12-07): the spa front at that tier
	ShopBuildSpaTier2 = "rbxassetid://120590146035413",
	ShopBuildSpaTier3 = "rbxassetid://127321651874421",
	ShopBuildTowelRack = "rbxassetid://105197892347977",
	ShopBuildCafeCorner = "rbxassetid://114146956431280",
	ShopBuildGroomingRoom = "rbxassetid://122784039223041",
	ShopToolBubbleSoap = "rbxassetid://130017740181643",
	ShopToolProBrush = "rbxassetid://73568133107511",
	-- (toolLevels, issue 2935) the tool level board pictures (issue 2916), group owned
	ShopToolSpongeL3 = "rbxassetid://100365446926568",
	ShopToolBrushL3 = "rbxassetid://119963452604796",
	ShopToolClipperL2 = "rbxassetid://109612737890813",
	ShopToolClipperL3 = "rbxassetid://80035627078187",
	ShopToolDryerL2 = "rbxassetid://83727962702681", -- the two faster dryers, issue 4729, group owned
	ShopToolDryerL3 = "rbxassetid://86747675359522",
	ShopToolShowerL2 = "rbxassetid://84532522864003", -- (issue 2934) redrawn, group owned
	ShopToolShowerL3 = "rbxassetid://87716928199999",
	ShopBowSilk = "rbxassetid://121705774267123", -- stood up, tails hanging (issue 2720); was 95988167326795
	ShopBowSatin = "rbxassetid://130744690884967", -- stood up, tails hanging (issue 2720); was 128022272665511
	ShopBowGolden = "rbxassetid://102213468786682", -- stood up, tails hanging (issue 2720); was 113725361249226
	-- the four spa supplies (Model-Agent, issue 1654; group upload run 47395263966, 2026-12-04)
	SupplyShampoo = "rbxassetid://71843308511052",
	SupplySoap = "rbxassetid://93304195258997",
	SupplyRibbon = "rbxassetid://132217858312817",
	SupplyBomb = "rbxassetid://127716124412761",
	-- the six quest row pictures (switch questPictures, issue 1718; Model-Agent's pictures from PRs 1822 and 1832,
	-- group upload run 47657619288, 2026-12-06; QuestViewRules.picture picks these names)
	QuestWash = "rbxassetid://74628291077243", -- a cat in a bath
	QuestBow = "rbxassetid://83109426053458", -- a cat with a bow
	QuestMuddy = "rbxassetid://73847286773790", -- a smudged cat and a sponge
	QuestStars = "rbxassetid://89813104783902", -- three stars
	QuestEarly = "rbxassetid://114406984035500", -- a cat and a clock with time left
	QuestSpecial = "rbxassetid://131557553685975", -- a cat in a crown
	-- two goal pictures and the six CatPass outfits (Model-Agent's PR 2012; group upload of 2026-12-07, Review-QA's
	-- third id list; GuideRules and CatPassRules name them)
	QuestFuse = "rbxassetid://97039910392586", -- three pets becoming one with a star
	QuestJoPet = "rbxassetid://132349098356933", -- Jo with a pet beside her
	OutfitBowTie = "rbxassetid://134647464428361",
	OutfitCrown = "rbxassetid://126042113275277",
	OutfitFlowerCrown = "rbxassetid://136780672100108",
	OutfitSailorHat = "rbxassetid://77770101682238",
	OutfitScarf = "rbxassetid://105603857302896",
	OutfitTopHat = "rbxassetid://110183630410985",
	-- (looksPacks, issue 2361) the looks packs' pictures, group uploads of 2026-12-10 (Review-QA); ThemeDisco,
	-- ThemeRoyal, ShopPackRoyal and OutfitTiara redrawn in PR 2701
	ShopPackStylish = "rbxassetid://95850096904560",
	ShopPackRoyal = "rbxassetid://90527580665050",
	ThemeDisco = "rbxassetid://104909671314119",
	ThemeRoyal = "rbxassetid://71866613918136",
	OutfitCoolCap = "rbxassetid://131256181439633",
	OutfitGoldChain = "rbxassetid://131660449949339",
	OutfitTiara = "rbxassetid://99999987178310",
	OutfitPearlCollar = "rbxassetid://107415562181411",
	-- (patternLooks, issue 2997) the pattern wallpaper rolls, group uploads of 2026-12-13
	ThemeCandyStripes = "rbxassetid://123833932128850",
	ThemePicnicPlaid = "rbxassetid://104528492785580",
	ThemeDiamonds = "rbxassetid://75586565597558",
	ThemePawPrints = "rbxassetid://82207800602575",
	-- (moreWalls, issue 5199) group upload run 52597224362
	ThemeHearts = "rbxassetid://86155669049176",
	ThemeClouds = "rbxassetid://124994889150272",
	ThemeDaisies = "rbxassetid://103211760250848",
	ThemeCheckers = "rbxassetid://78948430953454",
	ThemeFish = "rbxassetid://120034835791656",
	ThemeRainbowStripes = "rbxassetid://138311294513113",
	-- (petAccessories, issue 2996) the accessory pictures, group uploads of 2026-12-13 (Review-QA run 49064649550);
	-- Snow goggles' and the Cozy cape's Winter Bells tiles use their own pictures (the cape's third drawing, PR 3022).
	OutfitBandana = "rbxassetid://120469347870920",
	OutfitBellCollar = "rbxassetid://98664805918765",
	OutfitExplorerPack = "rbxassetid://133383577619822",
	OutfitFairyWings = "rbxassetid://129223228902995",
	OutfitHeartShades = "rbxassetid://117071586529988",
	OutfitRoundSpecs = "rbxassetid://85012908396707",
	OutfitSnowGoggles = "rbxassetid://125267341635660",
	BellsSnowGoggles = "rbxassetid://125267341635660",
	ShopPackAdventure = "rbxassetid://74061510652829",
	ShopPackDreamy = "rbxassetid://116668347525283",
	-- (issue 4753) the vibrant set for the one page Shop (issue 4752): glossy cartoons with a fat x2 or +1. Nothing
	-- draws them until that page does, and PreloadRules.SHOP_CARDS keeps them out of the join preload till then
	ShopCardCoins2x = "rbxassetid://120974921306062",
	ShopCardCoins3x = "rbxassetid://89182507880535",
	ShopCardCoins4x = "rbxassetid://130650752174566",
	ShopCardPetSlot2 = "rbxassetid://140533191353279",
	ShopCardExtraWorker = "rbxassetid://78948647848298", -- a slim, cute girl (issue 5175); was 115818497565448
	ShopCardGoldenSponge = "rbxassetid://113456423630516",
	ShopCardEveryPass = "rbxassetid://135751097091060",
	ShopCardCatPass1 = "rbxassetid://83521600234073",
	ShopCardThankYou = "rbxassetid://112852016599450",
	ShopCardStarterPet = "rbxassetid://113821912089009",
	ShopCardPackStylish = "rbxassetid://96371316284901",
	ShopCardPackRoyal = "rbxassetid://128784585070404",
	ShopCardPackAdventure = "rbxassetid://114922439629828",
	ShopCardPackDreamy = "rbxassetid://120496039898068",
	OutfitCozyCape = "rbxassetid://97178023636134",
	-- (packPreview, issue 3899) each looks pack in the game, from assets/clean-a-cat/ui/icons/packs (UI/PackPreview).
	-- The two spa pictures were drawn again with the one-door back wall (issue 3971).
	-- The PreviewPet_ pictures are close-ups for the Shop (issue 5178, assets/clean-a-cat/blender/pack_closeups.py).
	PreviewPet_StylishPack = "rbxassetid://97481648097671",
	PreviewSpa_StylishPack = "rbxassetid://125764840448463",
	PreviewPet_RoyalPack = "rbxassetid://114374857597822",
	PreviewSpa_RoyalPack = "rbxassetid://105986616035012",
	PreviewPet_AdventurePack = "rbxassetid://82451129444367",
	PreviewBack_AdventurePack = "rbxassetid://94591028863666",
	PreviewPet_DreamyPack = "rbxassetid://71004141930160",
	PreviewBack_DreamyPack = "rbxassetid://115752690109417",
	BellsCozyCape = "rbxassetid://97178023636134",
	-- (christmasEvent, issue 2051) Winter Bells: the HUD bell and the Christmas shop's pictures (Model-Agent's PR for
	-- issue 2073, group uploads 2026-12-08, shared folder upload-ids-2026-12-08b.txt).
	WinterBell = "rbxassetid://138983469521330",
	-- (cameraLook, issue 2795) camera mode's Time of day and Zoom rows, group upload run 48571594286 (PR 2811)
	Moon = "rbxassetid://73422364244463",
	Sun = "rbxassetid://79254381013349",
	Dusk = "rbxassetid://136321606721064",
	SkyAuto = "rbxassetid://90115926579225",
	Zoom = "rbxassetid://95120646611656",
	GachaGlobe = "rbxassetid://90344274175496", -- (eventGacha, issues 2194, 2242) the snow globe
	-- (issue 3050) the last names that drew an emoji: hud_icons.py's pictures, gate PR 3068, group upload run
	-- 49148670836; the stand-ins in STAND_INS stay as the fallback
	GachaShard = "rbxassetid://129339291796901", -- (eventGacha) three ice crystals on a snow mound
	Clock = "rbxassetid://102778658499194", -- a round mint clock, a green wedge of time left
	Bolt = "rbxassetid://83435976110551", -- a fat gold lightning bolt
	Hotel = "rbxassetid://111071712359990", -- a lilac cat bed under a crescent moon
	ThankYouHeart = "rbxassetid://117464012671473", -- a gold heart
	Bell = "rbxassetid://99044185543195", -- CleanACat_Icon_Hud_BuildBell, a plain bell ringing (not WinterBell)
	Pencil = "rbxassetid://109878409789435", -- a pencil across a name tag
	Skip = "rbxassetid://104574666313485", -- two arrows and a bar on a lilac badge
	Shuffle = "rbxassetid://119918059745872", -- two crossing arrows on a blue badge
	-- (roofSplit, issue 3924) the roof looks, each its own picture
	-- (assets/clean-a-cat/ui/icons/shop/CleanACat_UI_Shop_Roof<look>.png, roof_pics.py)
	RoofMint = "rbxassetid://112954731861571",
	RoofPeach = "rbxassetid://72739647296378",
	RoofLilac = "rbxassetid://118386411440127",
	-- CatPass season 2 (issue 4927; group uploads of 2026-12-28)
	RoofMoonbeam = "rbxassetid://91155599602471",
	RoofRainbow = "rbxassetid://84301510236394",
	RoofStarryNight = "rbxassetid://78690924841710",
	RoofWreath = "rbxassetid://118060165276486",
	RoofLitTree = "rbxassetid://79339763327390",
	RoofGingerbreadCounter = "rbxassetid://109177275961755",
	RoofBubbleWallpaper = "rbxassetid://129343438648537",
	RoofDisco = "rbxassetid://91509384387299",
	RoofRoyal = "rbxassetid://92494137429971",
	RoofCandyStripes = "rbxassetid://133109955372906",
	RoofPicnicPlaid = "rbxassetid://108662134042380",
	RoofDiamonds = "rbxassetid://116409503631978",
	RoofPawPrints = "rbxassetid://140591494252011",
	-- (moreWalls, issue 5199) group upload run 52597224362
	RoofHearts = "rbxassetid://80325493189353",
	RoofClouds = "rbxassetid://111522160301925",
	RoofDaisies = "rbxassetid://128842429341681",
	RoofCheckers = "rbxassetid://96508587384952",
	RoofFish = "rbxassetid://107496068392511",
	RoofRainbowStripes = "rbxassetid://110105735309998",
	BellsSantaHat = "rbxassetid://133536134954789",
	BellsKnitScarf = "rbxassetid://96839142388489",
	BellsReindeerAntlers = "rbxassetid://113148718530460",
	BellsElfHat = "rbxassetid://96821066411149",
	BellsSnowflakeCollar = "rbxassetid://74083734791391",
	BellsWreath = "rbxassetid://80862651098226",
	BellsStringLights = "rbxassetid://75996220245113",
	BellsSnowyRoof = "rbxassetid://95451526062205",
	BellsLitTree = "rbxassetid://139310284101976",
	BellsGingerbreadCounter = "rbxassetid://137094778928278",
	BellsJingle = "rbxassetid://76885529263466",
} :: { [string]: string }

local INK = Color3.fromHex("45226B")

-- The stand-in for an icon with no image yet.
-- `bare` draws the glyph alone, with no tile (a star or a row's small icon).
type StandIn = { glyph: string, fill: Color3, round: boolean, bare: boolean? }
local STAND_INS: { [string]: StandIn } = {
	Coins = { glyph = "", fill = Color3.fromHex("FFC94D"), round = true }, -- a plain gold coin
	Sponge = { glyph = "🧽", fill = Color3.fromHex("FFE98F"), round = false },
	Brush = { glyph = "🖌", fill = Color3.fromHex("FFB3C7"), round = false },
	Bow = { glyph = "🎀", fill = Color3.fromHex("FFD6E7"), round = false },
	-- (spaSupplies, issue 1616) the four spa supplies until Model-Agent's pictures are uploaded
	Hand = { glyph = "👆", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the show-how hand (handPicture), until its picture lands
	-- (christmasEvent, issue 2051) Winter Bells, for a picture that will not load
	WinterBell = { glyph = "🔔", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Moon = { glyph = "🌙", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	BellsSantaHat = { glyph = "🎅", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	BellsKnitScarf = { glyph = "🧣", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	BellsReindeerAntlers = {
		glyph = "🦌",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	BellsElfHat = { glyph = "🧝", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	BellsSnowflakeCollar = {
		glyph = "❄️",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	BellsWreath = { glyph = "💐", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	BellsStringLights = {
		glyph = "💡",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	BellsSnowyRoof = { glyph = "🏠", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	BellsLitTree = { glyph = "🎄", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	BellsGingerbreadCounter = {
		glyph = "🍪",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	BellsJingle = { glyph = "🐱", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	GachaGlobe = { glyph = "🔮", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- (eventGacha) for a picture that will not load
	GachaShard = { glyph = "💎", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- (eventGacha) until its render lands
	Clock = { glyph = "⏱️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the steady pace star (fiveStars, issue 1751); no render yet
	Bolt = { glyph = "⚡", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the quick pace star (fiveStars)
	-- camera mode's Time of day and Zoom rows in Settings (cameraLook, issue 2793); no render yet
	SkyAuto = { glyph = "🔄", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Sun = { glyph = "☀️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Dusk = { glyph = "🌇", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Zoom = { glyph = "🔍", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- the music player's buttons in Settings (musicPlayer, issue 2514); no render yet
	Skip = { glyph = "⏭️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Shuffle = { glyph = "🔀", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Finish = { glyph = "⏩", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- Finish now on a build's pill (finishPill, issue 1755) and the CatPass credits; the stand-in until its upload (issue 2464)
	Perfume = { glyph = "🌸", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the perfume step (rareSteps, issue 1721): the flower if the picture fails to load
	Friends = { glyph = "👥", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the invite chip (inviteChip, issue 1776)
	Bell = { glyph = "🔔", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the long build bell on a build's pill (pillBell, issue 1837); no render yet
	SupplyShampoo = { glyph = "🧴", fill = Color3.fromHex("FFC4D8"), round = false },
	SupplySoap = { glyph = "🧼", fill = Color3.fromHex("A9DDFF"), round = false },
	SupplyRibbon = { glyph = "🎀", fill = Color3.fromHex("FFE98F"), round = false },
	SupplyBomb = { glyph = "🟣", fill = Color3.fromHex("D9C7F5"), round = true },
	-- (questPictures, issue 1718) a quest row whose picture fails as it is drawn; the next draw is the row's old icon
	Trophy = { glyph = "🏆", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- (achieveLook) if the picture fails
	QuestWash = { glyph = "🛁", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	QuestBow = { glyph = "🎀", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	QuestMuddy = { glyph = "🧽", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	QuestStars = { glyph = "⭐", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	QuestEarly = { glyph = "⏱️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	QuestSpecial = { glyph = "👑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- the two goal pictures and the CatPass outfits, if a picture fails to load
	QuestFuse = { glyph = "⭐", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	QuestJoPet = { glyph = "🐾", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitBowTie = { glyph = "🎀", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitCrown = { glyph = "👑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitFlowerCrown = {
		glyph = "🌸",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitSailorHat = { glyph = "⚓", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitScarf = { glyph = "🧣", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitTopHat = { glyph = "🎩", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitMoonCollar = {
		glyph = "🌙",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitNightCap = { glyph = "🌙", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitRainbowCloud = {
		glyph = "🌈",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitShootingStar = {
		glyph = "⭐",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitStarShades = { glyph = "⭐", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitStargazerHat = {
		glyph = "🎩",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	Camera = { glyph = "📷", fill = Color3.fromHex("8FD3FE"), round = false },
	Star = { glyph = "⭐", fill = Color3.fromHex("FFC94D"), round = true, bare = true },
	StarBig = { glyph = "⭐", fill = Color3.fromHex("FFC94D"), round = true, bare = true },
	StarEmpty = { glyph = "☆", fill = Color3.fromHex("EFEFEF"), round = true, bare = true },
	Paw = { glyph = "🐾", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	PassStar = { glyph = "⭐", fill = Color3.fromHex("BFF5E6"), round = true }, -- (pawLess) until its upload lands
	Heart = { glyph = "💗", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Stuck = { glyph = "😿", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- (feedbackPics)
	Bug = { glyph = "🐞", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Idea = { glyph = "💡", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- (thankYouItem, issue 2426) the Thank You card's gold heart: a glyph only, nothing to upload
	ThankYouHeart = { glyph = "💛", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- the like how-to's loop (issue 869) until Model-Agent's icons are uploaded
	HeartOutline = { glyph = "🤍", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	HeartFilled = { glyph = "💗", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TapDot = { glyph = "", fill = Color3.fromHex("FFF6EC"), round = true },
	RingPuff = { glyph = "✨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Station = { glyph = "🛁", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Index = { glyph = "📖", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Settings = { glyph = "⚙️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Gift = { glyph = "🎁", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Gear = { glyph = "⚙️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Music = { glyph = "🎵", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Speaker = { glyph = "🔊", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Shake = { glyph = "📳", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Sparkle = { glyph = "✨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Dice = { glyph = "🎲", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- the odds sign (switch oddsLook): a percent on a mint tile until Model-Agent's icon is uploaded
	Odds = { glyph = "%", fill = Color3.fromHex("BFF0DA"), round = true },
	Check = { glyph = "✅", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Crown = { glyph = "👑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Lock = { glyph = "🔒", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- (passButton) the CatPass top bar button's ticket
	CatPassTicket = { glyph = "🎫", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Calendar = { glyph = "📅", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the CatPass's days left
	Leaf = { glyph = "🍃", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the Uncommon mark
	Mud = { glyph = "🟤", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Tangles = { glyph = "🧶", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Wet = { glyph = "💧", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Smell = { glyph = "🧼", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Claws = { glyph = "💅", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Pencil = { glyph = "✏️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- rename a helper
	Quests = { glyph = "📋", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Shop = { glyph = "🏪", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Pets = { glyph = "🐱", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Crate = { glyph = "📦", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Drop = { glyph = "⬇️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- (issue 2494) until uploaded
	CrateBubble = { glyph = "📦", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	CrateGarden = { glyph = "📦", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	CrateGift = { glyph = "🎁", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	GiftOpen = { glyph = "🎁", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- (groupGift)
	CrateRoyal = { glyph = "📦", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	CrateStar = { glyph = "📦", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	CrateSnow = { glyph = "📦", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	CrateCosmetic = { glyph = "👗", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- (roofSplit, issue 3924) the roof looks
	RoofMint = { glyph = "🏠", fill = Color3.fromHex("BFF0DA"), round = true },
	RoofPeach = { glyph = "🏠", fill = Color3.fromHex("FFD9BC"), round = true },
	RoofLilac = { glyph = "🏠", fill = Color3.fromHex("DCCBF5"), round = true },
	RoofMoonbeam = { glyph = "🏠", fill = Color3.fromHex("FAE28C"), round = true },
	RoofRainbow = { glyph = "🏠", fill = Color3.fromHex("96D4F6"), round = true },
	RoofStarryNight = { glyph = "🏠", fill = Color3.fromHex("968CDC"), round = true },
	RoofWreath = { glyph = "🏠", fill = Color3.fromHex("FFFFFF"), round = true },
	RoofLitTree = { glyph = "🏠", fill = Color3.fromHex("FFFFFF"), round = true },
	RoofGingerbreadCounter = { glyph = "🏠", fill = Color3.fromHex("FFFFFF"), round = true },
	RoofBubbleWallpaper = { glyph = "🏠", fill = Color3.fromHex("C2E3F4"), round = true },
	RoofDisco = { glyph = "🏠", fill = Color3.fromHex("3E4A68"), round = true },
	RoofRoyal = { glyph = "🏠", fill = Color3.fromHex("DEB2C0"), round = true },
	RoofCandyStripes = { glyph = "🏠", fill = Color3.fromHex("FFD6E2"), round = true },
	RoofPicnicPlaid = { glyph = "🏠", fill = Color3.fromHex("CFEBDD"), round = true },
	RoofDiamonds = { glyph = "🏠", fill = Color3.fromHex("D6C8F0"), round = true },
	RoofPawPrints = { glyph = "🏠", fill = Color3.fromHex("FBE3C6"), round = true },
	ThemeMint = { glyph = "🏠", fill = Color3.fromHex("BFF0DA"), round = true },
	ThemePeach = { glyph = "🏠", fill = Color3.fromHex("FFD9C2"), round = true },
	ThemeLilac = { glyph = "🏠", fill = Color3.fromHex("E3D5FF"), round = true },
	ThemeMoonbeam = { glyph = "🏠", fill = Color3.fromHex("FAE28C"), round = true },
	ThemeRainbow = { glyph = "🏠", fill = Color3.fromHex("96D4F6"), round = true },
	ThemeStarryNight = { glyph = "🏠", fill = Color3.fromHex("968CDC"), round = true },
	-- (patternLooks, issue 2997) until the swatch pictures are uploaded (switch held off on dev till then)
	ThemeCandyStripes = { glyph = "🏠", fill = Color3.fromHex("FFC4D6"), round = true },
	ThemePicnicPlaid = { glyph = "🏠", fill = Color3.fromHex("B2DEC8"), round = true },
	ThemeDiamonds = { glyph = "🏠", fill = Color3.fromHex("D6C8F0"), round = true },
	ThemePawPrints = { glyph = "🏠", fill = Color3.fromHex("F6D6B2"), round = true },
	-- (moreWalls, issue 5199) until their rolls are uploaded (switch held off on dev till then)
	ThemeHearts = { glyph = "🏠", fill = Color3.fromHex("FFAABE"), round = true },
	ThemeClouds = { glyph = "🏠", fill = Color3.fromHex("86C8F6"), round = true },
	ThemeDaisies = { glyph = "🏠", fill = Color3.fromHex("FFCE6E"), round = true },
	ThemeCheckers = { glyph = "🏠", fill = Color3.fromHex("B092E2"), round = true },
	ThemeFish = { glyph = "🏠", fill = Color3.fromHex("62CEC8"), round = true },
	ThemeRainbowStripes = { glyph = "🏠", fill = Color3.fromHex("FFA68C"), round = true },
	RoofHearts = { glyph = "🏠", fill = Color3.fromHex("FFAABE"), round = true },
	RoofClouds = { glyph = "🏠", fill = Color3.fromHex("86C8F6"), round = true },
	RoofDaisies = { glyph = "🏠", fill = Color3.fromHex("FFCE6E"), round = true },
	RoofCheckers = { glyph = "🏠", fill = Color3.fromHex("B092E2"), round = true },
	RoofFish = { glyph = "🏠", fill = Color3.fromHex("62CEC8"), round = true },
	RoofRainbowStripes = { glyph = "🏠", fill = Color3.fromHex("FFA68C"), round = true },
	Helpers = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Pointer = { glyph = "👈", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the tutorial's arrow
	PointerWhite = { glyph = "👈", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Helper = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffJo = { glyph = "👩", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffSam = { glyph = "👨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffLou = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffAsh = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffRobin = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffNoor = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffWren = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffMax = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffRemy = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	StaffSmockMint = { glyph = "👕", fill = Color3.fromHex("A8E6CF"), round = true },
	StaffSmockSky = { glyph = "👕", fill = Color3.fromHex("8FD3FE"), round = true },
	StaffSmockButter = { glyph = "👕", fill = Color3.fromHex("F6DFA0"), round = true },
	StaffSmockSage = { glyph = "👕", fill = Color3.fromHex("A4C08F"), round = true },
	ShopExtraWorker = { glyph = "🧑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopCoins2x = { glyph = "🪙", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopCoins3x = { glyph = "💰", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopCatPass = { glyph = "🎫", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopCoins4x = { glyph = "💰", fill = Color3.fromHex("FFE08A"), round = true, bare = true },
	ShopEveryPass = { glyph = "👑", fill = Color3.fromHex("FFE08A"), round = true, bare = true },
	ShopBuilder2 = { glyph = "🔨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopGoldenSponge = {
		glyph = "🧽",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopPetSlot2 = { glyph = "🐾", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopStarterPet = { glyph = "🐱", fill = Color3.fromHex("FFE98F"), round = true, bare = true },
	ShopStarterPetPlain = {
		glyph = "🐱",
		fill = Color3.fromHex("FFE98F"),
		round = true,
		bare = true,
	},
	PetWhole_Dragon = { glyph = "🐱", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	PetWhole_King = { glyph = "🐱", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- (looksPacks, issue 2361) until the pictures are uploaded: the packs and their six looks
	ShopPackStylish = { glyph = "🕶️", fill = Color3.fromHex("FFB3C7"), round = true },
	ShopPackRoyal = { glyph = "👑", fill = Color3.fromHex("F2C1D0"), round = true },
	OutfitCoolCap = { glyph = "🧢", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitGoldChain = { glyph = "⭐", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitTiara = { glyph = "👑", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- (petAccessories, issue 2995) stand-ins until the pictures from issue 2996 are uploaded
	OutfitRoundSpecs = {
		glyph = "👓",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitHeartShades = {
		glyph = "🕶",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitSnowGoggles = {
		glyph = "🥽",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	BellsSnowGoggles = {
		glyph = "🥽",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitExplorerPack = {
		glyph = "🎒",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitFairyWings = {
		glyph = "🦋",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitCozyCape = { glyph = "⭐", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	BellsCozyCape = { glyph = "⭐", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitBandana = { glyph = "🧣", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	OutfitBellCollar = {
		glyph = "🔔",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopPackAdventure = { glyph = "🎒", fill = Color3.fromHex("BFE8D4"), round = true },
	PreviewPet_StylishPack = { glyph = "🐾", fill = Color3.fromHex("BFE8D4"), round = false },
	PreviewSpa_StylishPack = { glyph = "🏠", fill = Color3.fromHex("FFE3B8"), round = false },
	PreviewPet_RoyalPack = { glyph = "🐾", fill = Color3.fromHex("BFE8D4"), round = false },
	PreviewSpa_RoyalPack = { glyph = "🏠", fill = Color3.fromHex("FFE3B8"), round = false },
	PreviewPet_AdventurePack = { glyph = "🐾", fill = Color3.fromHex("BFE8D4"), round = false },
	PreviewBack_AdventurePack = { glyph = "🎒", fill = Color3.fromHex("FFE3B8"), round = false },
	PreviewPet_DreamyPack = { glyph = "🐾", fill = Color3.fromHex("BFE8D4"), round = false },
	PreviewBack_DreamyPack = { glyph = "🎒", fill = Color3.fromHex("FFE3B8"), round = false },
	ShopPackDreamy = { glyph = "🦋", fill = Color3.fromHex("E2D4F5"), round = true },
	-- (issue 4753) the one page Shop's cards
	ShopCardCoins2x = { glyph = "🪙", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopCardCoins3x = { glyph = "💰", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopCardCoins4x = { glyph = "💰", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopCardPetSlot2 = {
		glyph = "🐾",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardExtraWorker = {
		glyph = "🧑",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardGoldenSponge = {
		glyph = "🧽",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardEveryPass = {
		glyph = "👑",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardCatPass1 = {
		glyph = "🎫",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardThankYou = {
		glyph = "💛",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardStarterPet = {
		glyph = "🐱",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardPackStylish = {
		glyph = "🕶️",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardPackRoyal = {
		glyph = "👑",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardPackAdventure = {
		glyph = "🎒",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopCardPackDreamy = {
		glyph = "🦋",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	OutfitPearlCollar = {
		glyph = "📿",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ThemeDisco = { glyph = "🪩", fill = Color3.fromHex("C9D3F2"), round = true },
	ThemeRoyal = { glyph = "🏰", fill = Color3.fromHex("F2C1D0"), round = true },
	Tools = { glyph = "🧴", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopBuildBrushTable = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildDryer = { glyph = "🔨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopBuildBubbleBath = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildPawdicure = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildSecondTub = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildThirdTub = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildFourthTub = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildGarden = { glyph = "🔨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- (expeditionBoard, issue 3622) only drawn once uploaded; ExpeditionBoardRules.picture keeps the theme stand-ins
	ExpeditionGarden = {
		glyph = "🌼",
		fill = Color3.fromHex("DDF5D2"),
		round = true,
		bare = true,
	},
	ExpeditionFish = { glyph = "🐟", fill = Color3.fromHex("D6EEFB"), round = true, bare = true },
	ExpeditionRooftops = {
		glyph = "🌙",
		fill = Color3.fromHex("E3DDF7"),
		round = true,
		bare = true,
	},
	ExpeditionCloud = {
		glyph = "☁️",
		fill = Color3.fromHex("FFF0C9"),
		round = true,
		bare = true,
	},
	ShopBuildCatHotel = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildHotelRoom3 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildHotelRoom4 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildFrontGarden = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildCounter1 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildCounter2 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildCounter3 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildCounter4 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildPottedPlants = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildBubbleWallpaper = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildFishTank = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildChandelier = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildRugSet = { glyph = "🔨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- the seats outside (switch waitSeats): the hammer if a picture fails to load
	ShopBuildWaitSeats1 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildWaitSeats2 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildWaitSeats3 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	-- the Spa Sign (switch doorSign): the hammer if a picture fails to load
	ShopBuildSpaSign1 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildSpaSign2 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildSpaSign3 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	-- the Rinser and the last four builds: the hammer if a picture fails to load
	ShopBuildTowelRack = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildGroomingRoom = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildCafeCorner = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildRinser1 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildRinser2 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildRinser3 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildRinser4 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	-- the tub look (switch tubLook): the hammer if a picture fails to load
	ShopBuildTubLook0 = {
		glyph = "🛁",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildTubLook1 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildTubLook2 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildTubLook3 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildTubLook4 = {
		glyph = "🔨",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	-- the spa tier ups (switch spaTiers): the star if a picture fails to load
	ShopBuildSpaTier2 = {
		glyph = "⭐",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBuildSpaTier3 = {
		glyph = "⭐",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopToolBubbleSoap = {
		glyph = "🧴",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopToolProBrush = {
		glyph = "🖌",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopToolSpongeL3 = {
		glyph = "🧽",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopToolBrushL3 = { glyph = "🖌", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopToolClipperL2 = {
		glyph = "✂️",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopToolClipperL3 = {
		glyph = "✂️",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopToolDryerL2 = { glyph = "💨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- issue 4729
	ShopToolDryerL3 = { glyph = "💨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopToolShowerL2 = {
		glyph = "🚿",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopToolShowerL3 = {
		glyph = "🚿",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	ShopBowSilk = { glyph = "🎀", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopBowSatin = { glyph = "🎀", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	ShopBowGolden = { glyph = "🎀", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Build = { glyph = "🔨", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TabUpgrades = { glyph = "⬆️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- (menuIcons) #2601
	TabBuildings = { glyph = "🏠", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TabDecor = { glyph = "🌸", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	-- (townMap) the map button and the trips, until their own pictures land
	TownMap = { glyph = "🗺️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TownMapWinter = {
		glyph = "🗺️",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	Home = { glyph = "🏠", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	Profile = { glyph = "🙂", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TownPinLeaderboards = {
		glyph = "🏆",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	TownPinStall = { glyph = "🛒", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TownPinEventBooth = {
		glyph = "🎪",
		fill = Color3.fromHex("FFFFFF"),
		round = true,
		bare = true,
	},
	TownPinCodes = { glyph = "🎟️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TownPinBoard = { glyph = "📋", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TownPinGift = { glyph = "🎁", fill = Color3.fromHex("FFFFFF"), round = true, bare = true },
	TownPinFeedback = { glyph = "📮", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- (feedbackMailbox) until its own picture lands
	Hotel = { glyph = "🛏️", fill = Color3.fromHex("FFFFFF"), round = true, bare = true }, -- the Cat Hotel's card (1051)
}
Icons.STAND_INS = STAND_INS

-- Ids that would not load on this device (issue 1034, Derek: "tons of missing hud and ui images"): a rejected,
-- deleted or not group-owned picture fails its fetch and drew a blank square. Once one fails it draws its stand-in, here
-- and on every later draw, so a button is never empty.
local failed: { [string]: boolean } = {}

local drawStandIn: (name: string, parent: GuiObject, fade: number) -> GuiObject

-- Calls `fallback` once if `image` on `label` fails to load (Roblox reports its fetch as Failure), and remembers the id
-- as failed. Only in a running game. Portraits uses it too.
function Icons.onFail(label: ImageLabel, image: string, fallback: () -> ())
	if not RunService:IsRunning() then
		return
	end
	local done = false
	local function fail()
		if done then
			return
		end
		done = true
		failed[image] = true
		if label.Parent then
			fallback()
		end
	end
	task.spawn(function()
		if Icons.check(label, image, ContentProvider :: any) then
			fail()
		end
	end)
end

-- The part of the provider Icons.check uses (ContentProvider, or a stand-in in tests).
export type Provider = {
	PreloadAsync: (self: any, items: { Instance }) -> (),
	GetAssetFetchStatus: (self: any, id: string) -> Enum.AssetFetchStatus,
}

-- Whether `image` on `label` failed to load. Preloads the LABEL, never the bare "rbxassetid://" string: for image ids
-- the string form always reports Failure, which swapped every picture for its stand-in (Sync on #1054). Then only a
-- fetch Roblox reports as Failure for this id counts; a slow or timed out fetch, or a hidden label not drawn yet, never
-- does. Yields while it preloads.
-- The odds sign: a percent badge with the switch oddsLook (Derek 2026-11-29: "add a better symbol for odds not
-- dice"), else the old dice. Odds are about chances shown up front, never about rolling.
function Icons.oddsIcon(): string
	local LiveFlags = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags")
	)
	return if LiveFlags.isOn("oddsLook") then "Odds" else "Dice"
end

function Icons.check(label: ImageLabel, image: string, provider: Provider): boolean
	local ok = pcall(function()
		provider:PreloadAsync({ label })
	end)
	if not ok or label.Parent == nil then
		return false
	end
	local read, status = pcall(function(): Enum.AssetFetchStatus
		return provider:GetAssetFetchStatus(image)
	end)
	return read and status == Enum.AssetFetchStatus.Failure
end

-- Whether `name` is an icon this game draws (a picture or its own stand-in), not some other name.
function Icons.has(name: string): boolean
	return Icons.IMAGES[name] ~= nil or STAND_INS[name] ~= nil
end

function Icons.hasFailed(image: string): boolean
	return failed[image] == true
end

-- Swaps `label` for its stand-in when its picture fails to load, keeping the ZIndex a caller gave it.
local function watch(label: ImageLabel, name: string, image: string, fade: number)
	Icons.onFail(label, image, function()
		local parent = label.Parent
		if parent == nil or not parent:IsA("GuiObject") then
			return
		end
		local z = label.ZIndex
		label:Destroy()
		local drawn = drawStandIn(name, parent :: GuiObject, fade)
		drawn.ZIndex = z
		for _, d in drawn:GetDescendants() do
			if d:IsA("GuiObject") then
				(d :: GuiObject).ZIndex = z
			end
		end
	end)
end

-- Puts icon `name` inside `parent`, filling it, and returns it. `faded` dims it (a step already done).
-- (profile, issue 2192) the local player's own avatar face, Roblox's thumbnail of them; "" where there is no player
local function ownFace(): string
	local ok, me = pcall(function(): Player?
		return game:GetService("Players").LocalPlayer
	end)
	if ok and me and me.UserId > 0 then
		return `rbxthumb://type=AvatarHeadShot&id={me.UserId}&w=150&h=150`
	end
	return ""
end

-- (plusPerks, issue 2531) the Roblox Plus mark: a bold gold "+" with an ink outline, drawn in code (no upload, so no
-- image gate), as the Thank You heart is
local PLUS_MARK = "PlusMark"
local PLUS_GOLD = Color3.fromHex("F5C542")
local function drawPlus(parent: GuiObject, fade: number): GuiObject
	local label = Instance.new("TextLabel")
	label.Name = "Icon"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(1.15, 1.15) -- the glyph's own side bearings leave room: this fills the box
	label.Font = Enum.Font.FredokaOne
	label.Text = "+"
	label.TextColor3 = PLUS_GOLD
	label.TextScaled = true -- a mark, not words: it fills its box
	label.TextTransparency = fade
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.Thickness = 2
	edge.Transparency = fade
	edge.Parent = label
	label.Parent = parent
	return label
end

local function passTicketOn(): boolean
	local LiveFlags = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags")
	)
	return LiveFlags.isOn("passBanner")
end

-- (starterPlain, issue 4190; Derek 2026-12-23: "the sparkling gold part around starter pack is just obnoxious") the
-- Starter Pack's Midas picture everywhere it is drawn: the one with no painted sparkles while the switch is on.
local function starterPicture(name: string): string
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))
	if name ~= StarterViewRules.PET_ICON then
		return name
	end
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	return StarterViewRules.picture(name, LiveFlags.isOn(StarterViewRules.PLAIN_FLAG))
end

-- (crateNow, issue 4617) the plain crate's picture as it is now: the Bubble Crate's
local function crateNow(name: string): string
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	return require(Shared:WaitForChild("CrateRules")).drawn(name)
end

-- (inviteTop, issue 3290; Derek 2026-12-16: "a simple 2 person outline like most roblox games use") the invite
-- button's picture: two people side by side as plain white outlines, a round head over round shoulders each, the
-- second one smaller. Drawn in code (no upload, so no image gate) from round frames with a UIStroke and nothing
-- clipped, so Roblox draws it as the gate does. All in shares of the square box, so it draws at any size; the
-- line's width follows the box (2 px at 30).
local PEOPLE_MARK = "Invite"
local PEOPLE = table.freeze({
	line = 1 / 15, -- the outline's width, of the box's side
	-- each person: the head's centre and width, then the shoulders' left, top, width and height
	first = { 0.31, 0.29, 0.26, 0.08, 0.57, 0.46, 0.28 },
	second = { 0.79, 0.40, 0.19, 0.65, 0.63, 0.28, 0.22 },
})
local function drawPeople(parent: GuiObject, fade: number): GuiObject
	local box = Instance.new("Frame")
	box.Name = "Icon"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	local edges: { UIStroke } = {}
	local function outline(name: string, position: UDim2, size: UDim2)
		local shape = Instance.new("Frame")
		shape.Name = name
		shape.BackgroundTransparency = 1
		shape.Position = position
		shape.Size = size
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = shape
		local edge = Instance.new("UIStroke")
		edge.Color = Color3.new(1, 1, 1)
		edge.Thickness = 2
		edge.Transparency = fade
		edge.Parent = shape
		table.insert(edges, edge)
		shape.Parent = box
	end
	for index, at: { number } in { PEOPLE.first, PEOPLE.second } do
		outline(
			`Head{index}`,
			UDim2.fromScale(at[1] - at[3] / 2, at[2] - at[3] / 2),
			UDim2.fromScale(at[3], at[3])
		)
		outline(`Shoulders{index}`, UDim2.fromScale(at[4], at[5]), UDim2.fromScale(at[6], at[7]))
	end
	local function fit()
		local side = box.AbsoluteSize.X
		local line = if side > 0 then math.max(1.5, side * PEOPLE.line) else 2
		for _, edge in edges do
			edge.Thickness = line
		end
	end
	box:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	box.Parent = parent
	fit()
	return box
end

-- (phoneMenu, issue 3834; Derek 2026-12-21: "move 2x money (and change image)") the HUD's 2x money button picture:
-- the coin players know from the coin pill, with a big bold "x2" (x3, x4) in green with the ink outline across its
-- bottom right, slightly tilted, so it reads as "double coins" at 45 px. Drawn in code over the coin's own picture (no
-- upload, so no image gate); PhoneMenuRules.BOOST_WORDS names them. The word is sized from the box, so it draws at
-- any size; nothing is clipped, so Roblox draws it as the gate does.
local BOOST_WORDS: { [string]: string } = {
	Boost2x = "x2",
	Boost3x = "x3",
	Boost4x = "x4",
}
local BOOST_GREEN = Color3.fromHex("7BE85A")
local BOOST = table.freeze({
	coin = 0.8, -- the coin's side, of the box's
	word = 0.5, -- the word's letter height, of the box's side
	line = 0.07, -- its outline, of the box's side
	tilt = -10, -- degrees
})
Icons.BOOST_WORD_ENDS = 0.9 -- where the word's box ends, of the box's side: the price stands there (offerSmall)
local function drawBoost(parent: GuiObject, word: string, fade: number): GuiObject
	local box = Instance.new("Frame")
	box.Name = "Icon"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	local coinBox = Instance.new("Frame")
	coinBox.Name = "Coin"
	coinBox.BackgroundTransparency = 1
	coinBox.Size = UDim2.fromScale(BOOST.coin, BOOST.coin)
	coinBox.Parent = box
	local mark = Instance.new("TextLabel")
	mark.Name = "Word"
	mark.BackgroundTransparency = 1
	mark.AnchorPoint = Vector2.new(1, 1)
	mark.Position = UDim2.fromScale(1.02, Icons.BOOST_WORD_ENDS) -- clear of the caption that hangs on the bottom edge
	mark.Size = UDim2.fromScale(0.78, BOOST.word + 0.08)
	mark.Rotation = BOOST.tilt
	mark.Font = Enum.Font.FredokaOne -- Kit.FONT
	mark.Text = word
	mark.TextColor3 = BOOST_GREEN
	mark.TextTransparency = fade
	mark.TextXAlignment = Enum.TextXAlignment.Center
	mark.ZIndex = 2
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.LineJoinMode = Enum.LineJoinMode.Round
	edge.Transparency = fade
	edge.Parent = mark
	mark.Parent = box
	local function fit()
		local side = box.AbsoluteSize.X
		if side <= 0 then
			return
		end
		mark.TextSize = math.max(12, math.floor(side * BOOST.word + 0.5))
		edge.Thickness = math.max(2, math.floor(side * BOOST.line + 0.5))
	end
	box:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	box.Parent = parent
	Icons.draw("Coins", coinBox, fade > 0)
	fit()
	return box
end

-- (buildName, issue 3939; Derek 2026-12-22: "maybe change upgrade icon/menu to be "build"") the Build menu's picture:
-- the pink house with the blue hammer in front of its left corner. The two pictures are the Buildings tab's and the
-- first Build button's, both past the image gate, so there is nothing to upload. A house alone is the Home button's.
local BUILD_HOUSE = "BuildHouse"
local BUILD_PARTS: { [string]: string } = { House = "TabBuildings", Hammer = "Build" }
local function drawBuildHouse(parent: GuiObject, faded: boolean): GuiObject
	local box = Instance.new("Frame")
	box.Name = "Icon"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = parent
	local function layer(name: string, side: number, x: number, y: number)
		local part = Instance.new("Frame")
		part.Name = name
		part.BackgroundTransparency = 1
		part.Position = UDim2.fromScale(x, y)
		part.Size = UDim2.fromScale(side, side)
		part.Parent = box
		Icons.draw(BUILD_PARTS[name], part, faded)
	end
	layer("House", 0.84, 0.16, 0)
	layer("Hammer", 0.62, 0, 0.38)
	return box
end

function Icons.draw(name: string, parent: GuiObject, faded: boolean?): GuiObject
	local old = parent:FindFirstChild("Icon")
	if old then
		old:Destroy()
	end
	local fade = if faded then 0.55 else 0
	if name == "CatPassTicket" and passTicketOn() then
		name = "ShopCatPass" -- (passBanner, issue 3376) Derek: the white cat-eared ticket for the CatPass everywhere
	end
	name = starterPicture(name)
	if name == "Crate" then
		name = crateNow(name)
	end
	if name == PLUS_MARK then
		return drawPlus(parent, fade)
	end
	if name == PEOPLE_MARK then
		return drawPeople(parent, fade)
	end
	if name == BUILD_HOUSE then
		return drawBuildHouse(parent, faded == true)
	end
	local boostWord = BOOST_WORDS[name]
	if boostWord then
		return drawBoost(parent, boostWord, fade)
	end
	local image = Icons.IMAGES[name] or ""
	if name == "Profile" then
		image = ownFace()
	end
	if image ~= "" and not failed[image] then
		local label = Instance.new("ImageLabel")
		label.Name = "Icon"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Image = image
		label.ScaleType = Enum.ScaleType.Fit
		label.ImageTransparency = fade
		label.Parent = parent
		watch(label, name, image, fade)
		return label
	end
	return drawStandIn(name, parent, fade)
end

-- (issue 3999; Derek 2026-12-22: "dev has random placeholder images on top of the proper images") Roblox turns a
-- picture's IsLoaded true with no changed signal (seen in Studio for UI/PadKey too, issue 3882), so nothing here waits
-- for that signal: whatever waits for a picture is looked at once a frame until it says it is done, and the frame
-- hook is only there while something waits.
local waiting: { () -> boolean } = {}
local beat: RBXScriptConnection? = nil
local function eachFrame(still: () -> boolean)
	table.insert(waiting, still)
	if beat then
		return
	end
	beat = RunService.Heartbeat:Connect(function()
		for i = #waiting, 1, -1 do
			-- taken out before it is asked: one that errors is gone, and the rest are still looked at next frame
			local still = table.remove(waiting, i) :: () -> boolean
			if still() then
				table.insert(waiting, still)
			end
		end
		if #waiting == 0 and beat then
			beat:Disconnect()
			beat = nil
		end
	end)
end

-- Calls `fn` once when `label`'s picture can be drawn: at once when it is in already (or where IsLoaded is not known,
-- the UI gate), else in the frame it lands. Never for a label that is destroyed first. `label` stands in its parent.
function Icons.whenIn(label: ImageLabel, fn: () -> ())
	-- read as any: false until Roblox can draw it, nil where IsLoaded is not known
	if (label :: any).IsLoaded ~= false then
		fn()
		return
	end
	eachFrame(function(): boolean
		if label.Parent == nil then
			return false
		end
		if (label :: any).IsLoaded ~= false then
			fn()
			return false
		end
		return true
	end)
end

-- (switch hudReady, issue 3872) Icon `name` in `parent` as Icons.draw puts it, with its drawn stand-in over it for as
-- long as `late(image)` is true and the picture has not come down, so the place is never empty. While the stand-in is
-- up the picture is looked at every frame, so it goes in the frame the picture lands (issue 3999). Returns what
-- draws the cover again when `late` changes.
function Icons.drawCovered(
	name: string,
	parent: GuiObject,
	late: (image: string) -> boolean
): () -> ()
	local icon = Icons.draw(name, parent)
	if name == BUILD_HOUSE then
		-- two pictures, each with its own cover (issue 3982)
		local looks: { () -> () } = {}
		for part, art in BUILD_PARTS do
			local place = icon:FindFirstChild(part)
			if place and place:IsA("GuiObject") then
				table.insert(looks, Icons.drawCovered(art, place :: GuiObject, late))
			end
		end
		return function()
			for _, look in looks do
				look()
			end
		end
	end
	if not icon:IsA("ImageLabel") then
		return function() end
	end
	local label = icon :: ImageLabel
	local cover: Frame? = nil
	local watched = false
	local look: () -> ()
	-- the frame look, for as long as the stand-in is up
	local function still(): boolean
		look()
		watched = cover ~= nil
		return watched
	end
	function look()
		-- read as any: false until Roblox can draw it, nil where IsLoaded is not known (the UI gate)
		local want = label.Parent ~= nil and (label :: any).IsLoaded == false and late(label.Image)
		if want and cover == nil then
			local box = Instance.new("Frame")
			box.Name = "Cover"
			box.BackgroundTransparency = 1
			box.Size = UDim2.fromScale(1, 1)
			box.Parent = parent
			drawStandIn(name, box, 0)
			cover = box
		elseif not want and cover then
			cover:Destroy()
			cover = nil
		end
		if cover and not watched then
			watched = true
			eachFrame(still)
		end
	end
	label.AncestryChanged:Connect(look) -- failed: Icons put the stand-in in its place, so the cover goes
	look()
	return look
end

function drawStandIn(name: string, parent: GuiObject, fade: number): GuiObject
	local standIn: StandIn = STAND_INS[name]
		or { glyph = "?", fill = Color3.new(1, 1, 1), round = true, bare = false }
	if standIn.bare then
		local glyph = Instance.new("TextLabel")
		glyph.Name = "Icon"
		glyph.BackgroundTransparency = 1
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.Text = standIn.glyph
		glyph.TextScaled = true -- an emoji stand-in, not words: it fills its box
		glyph.TextTransparency = fade
		glyph.Parent = parent
		return glyph
	end
	local tile = Instance.new("Frame")
	tile.Name = "Icon"
	tile.Size = UDim2.fromScale(1, 1)
	tile.BackgroundColor3 = standIn.fill
	tile.BackgroundTransparency = fade
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if standIn.round then UDim.new(0.5, 0) else UDim.new(0.25, 0)
	corner.Parent = tile
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = 3
	stroke.Transparency = fade
	stroke.Parent = tile
	if standIn.glyph ~= "" then
		local glyph = Instance.new("TextLabel")
		glyph.Name = "Glyph"
		glyph.BackgroundTransparency = 1
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Size = UDim2.fromScale(0.72, 0.72)
		glyph.Text = standIn.glyph
		glyph.TextScaled = true -- an emoji stand-in, not words: it fills its tile
		glyph.TextTransparency = fade
		glyph.Parent = tile
	end
	tile.Parent = parent
	return tile
end

return Icons
