--!strict
-- The one list of RemoteEvents. The server (NetService) creates them in ReplicatedStorage.Remotes at start;
-- the client waits for them. Every client -> server call is validated and rate limited in NetService.
-- Write each remote's arguments and what the server checks beside its name, so a reviewer can compare.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

Remotes.FolderName = "Remotes"

-- Client -> server: (args) and what the server checks.
Remotes.ClientToServer = {
	"Ping", -- ()  an example to copy: no arguments, 2 a second at most
	"ClientReady", -- ()  1 a second; every controller has started, so what waited for this player is sent (switch
	-- readyFirst, NetService); a second one does nothing
	-- Owner tools (OwnerModeService, issues 3385 and 3386), the game owner's account only, checked on the server.
	"RequestOwnerMode", -- (mode: "on" | "off")  1 each 2 seconds (burst 2); switch ownerMode on, the owner, a known word:
	-- saved for the owner; the passes and free Finish now follow it at the next join
	"RequestSpectate", -- (userId: number?)  4 a second (burst 6); switch ownerSpectate on, the owner, a whole number that
	-- is another player here, or nil to stop: the owner's avatar is hidden while it is a player, shown again at nil
	"ReportWash", -- (wash: WashWatchRules.pack's list, or false: no wash on the screen)  12 a second (burst 15); switch
	-- ownerSpectateWash on, and only from a player the owner is spectating: every value checked (WashWatchRules.read),
	-- handed to the owner alone; it changes nothing in the game (issue 4754)
	"ReportWashShow", -- (done: 0 to 20, clean: 0 to 4, foam: 0 to 4, whole numbers)  3 a second (burst 4); switch washShow
	-- on and a cat in the player's own tub: how far their wash is, shown to the others (WashShowService); changes nothing
	-- Spa loop (SpaService, behind scrubPrototype). catId must be the player's current cat; order and timing are
	-- SpaRules' checks on the server. seq numbers the client's reports; the server echoes it in CatStage.
	"RequestCat", -- ()  1 a second; resends the current dirty cat or hands out a new one
	"ReportScrubbed", -- (catId: int, seq: int)  2 a second; dirty -> clean
	"ReportBrushStroke", -- (catId: int, seq: int)  8 a second; counts toward SpaRules.BRUSH_STROKES
	"RequestPickBow", -- (catId: int, seq: int, bowId: one of SpaRules.BOWS)  2 a second; fluffed -> styled
	"ReportPerfume", -- (catId: int, seq: int, perfect: int, good: int)  1 a second (burst 2); switch perfumeBeat, a brushed
	-- cat whose wash has the perfume, once: the circles hit, held to PerfumeBeatRules.allowed; only adds to the pay
	"RequestPhoto", -- (catId: int, seq: int)  2 a second; styled -> done and pays once, no sooner than MIN_VISIT_SECONDS
	"RequestPickCustomer", -- (index: int 2..SpaRules.QUEUE_SIZE)  1 a second; switches scrubPrototype, customers and
	-- queuePick on; moves that customer to the front of the door line and nothing else (SpaRules.pickNext)
	"RequestOpenBox", -- ()  1 a second; switches scrubPrototype, sudsWash and openingBox on, save loaded, and the server
	-- holding the kitten back for the box (SudsRules.waitsForBox): marks the box opened; the player then carries him
	"RequestPlaceKitten", -- ()  1 a second; the box opened this session and not yet handed out (SudsBox false), no cat
	-- out, and the player's character within SudsRules.PLACE_REACH studs of their tub: hands the kitten to the tub
	-- Carrying a customer's cat in (SpaService, switches scrubPrototype and customerCarry; CarryRules).
	"RequestTakeCat", -- (place: int?)  1 a second (burst 2); the next cat is with the front customer (CarryCat "door")
	-- and the player's character within CarryRules.TAKE_REACH studs of SpotQueue1, or with counterLine on of the cat at
	-- counter place `place` (1 to SpaRules.MAX_QUEUE + 1 of the line as shown; nil is 1): that cat goes into their arms
	-- (CarryCat "arms"). A place past 1 needs counterLine and a served customer (stars > 0), and is a pick: the front
	-- customer's cat goes back on the counter at the front of the line (CounterRules.swapIn)
	"RequestPlaceCat", -- ()  1 a second (burst 2); the cat is in their arms (CarryCat "arms") and the character within
	-- CarryRules.PLACE_REACH studs of their tub: the cat is in the tub and CatReady follows
	"RequestCatBack", -- ()  1 each 2 seconds; switch catBack on, the cat in their arms (CarryCat "arms"), a customer
	-- served before (stars > 0) and the character within CarryRules.TAKE_REACH studs of the counter's first place: the
	-- cat goes back to the counter place it came from (CounterRules.backIn) and the cat at the door is CarryCat "door";
	-- with dropButton on (issue 1981) from wherever the character stands
	"RequestGiveUp", -- ()  1 each 2 seconds (switches giveUp and customerCarry on); the cat in their own tub is a customer's
	-- cat in mid wash, not the kitten, a stray or a tutorial cat (GiveUpRules.allowed): it goes back to its owner at the
	-- door (CarryCat "door"), the wash starts over when it is taken again, nothing is paid (issue 3363)
	-- (catId: number?) with giveUpSure (issue 4169): the device names its cat; one the server does not have in the tub is
	-- answered with CatGaveUp for that id, so the device clears it (GiveUpRules.answer)
	-- Tools board (ToolService, behind toolsBoard).
	"RequestBuyTool", -- (toolId: one of ToolRules.IDS)  1 a second; switch on, save loaded, near the board (or anywhere
	-- with buildWindow), enough coins, not owned
	"RequestBuyBow", -- (tier: one of BowRules.TIERS)  1 a second; switches toolsBoard and bowTiers on, save loaded, near
	-- the board (or anywhere with buildWindow), the next tier in order, enough coins
	-- Workers (WorkerService, behind workers, scrubPrototype and customers). Each needs the save loaded; hiring also
	-- needs the character within WorkerRules.SERVER_REACH studs of that worker's pad (mode and level come from the HUD).
	"RequestHireWorker", -- (id: one of WorkerRules.IDS)  1 a second; near the pad (anywhere with menuOnly and
	-- helpersWindow: the Helpers window's Hire), not a pass worker, not hired, coins. A second argument "recap" (the
	-- result card's button, recapHireNow) only goes into the event worker_hired
	"RequestWorkerMode", -- (id, mode: one of WorkerRules.MODES)  2 a second; the worker is hired
	"RequestWorkerLevel", -- (id)  1 a second; the worker is hired, below the top level, enough coins
	-- Crates and pets (PetService, behind pets). Every pet id must be one of the player's own.
	"RequestClaimIndex", -- (key: a milestone key such as "Common.half" or "Index.all")  2 a second; switches catIndex and
	-- indexMilestones on, save loaded, the save's own stamps reach it and it is not claimed: pays it once (IndexService)
	"RequestBedCat", -- (cat: a CatRules name or "Suds")  2 a second (burst 3); switch bedCat on, save loaded, the Main
	-- Quests done, the save's own Index has the cat washed: it sits on the spa's bed and gives its bonus (BedCatService)
	"RequestGuideClaim", -- ()  4 a second (burst 6); switches guideQuest and guideClaim on, save loaded, the save's own
	-- current guide step is done (GuideRules.ready): pays its coins once and the next step starts (GuideService)
	"ReportQuestFinale", -- ()  1 a second (burst 2); switch questFinale on, save loaded, the save's final scene is due: it
	-- has begun on the player's screen and never comes again. It gives nothing (GuideService, QuestFinaleRules)
	-- CatPass (CatPassService, behind catPass).
	"RequestCatPassClaim", -- (track: "free" | "paid", level: int 1..30)  4 a second (burst 8); switch on, save loaded, a
	-- season running, the save's own points reach that level, it is not claimed, and for "paid" the save owns the
	-- paid track: gives that level's reward once
	"RequestCatPassBuy", -- ()  1 a second; switches catPass and catPassPaid on, save loaded, a season running, its
	-- product created and priced, the paid track not owned: opens Roblox's purchase prompt (PurchaseService grants it)
	"RequestPassWear", -- (kind: one of PassWearRules.KINDS, item: an id of PassWearRules.ITEMS or "none")  2 a second (burst 4);
	-- switches catPass and passWear on, save loaded, the save owns the item: puts it on, or takes the kind off for
	-- "none" (PassWearService)
	"RequestSignDecor", -- (id: one of SignDecorRules.IDS, on: boolean)  2 a second (burst 4); switches signDecor and
	-- catPass on, save loaded, the save owns that trim: shows it on the gate name sign or hides it (SignDecorService,
	-- issue 2611)
	"RequestPatternLook", -- (id: one of PatternLookRules.IDS)  1 a second (burst 2); switches patternLooks, passWear and
	-- catPass on, save loaded, not owned yet, enough coins: takes the coins once, keeps the look and puts it on
	-- (PatternLookService, issue 2997)
	"RequestOpenCrate", -- (kind: one of CrateRules.KINDS)  1 a second; the save holds one: the pet is rolled and kept
	"RequestPlacePet", -- (petId: int, slot: string?)  2 a second; one of CrateRules.slots, or nil for the pen
	"RequestEquipBest", -- (moves: array of up to 8 { id: int, slot: string })  1 a second (burst 2); switches equipBest and
	-- equipBestBatch on: each move is checked as RequestPlacePet is, all applied in order, one list sent back (issue 3384)
	"RequestFusePets", -- (a: int, b: int, c: int)  1 a second; three different pets, same kind and star, below star 3
	"RequestFuseAll", -- (sig: string up to FuseAllRules.MAX_SIG)  1 a second (burst 2); switches pets and fuseAll on: the
	-- server works out FuseAllRules.plan from the save and makes every fuse only when its sig is the one sent (issue 3519)
	-- Builds (BuildService, behind builds).
	"RequestBuild", -- (id: one of BuildRules.IDS)  1 a second; switch on, save loaded, near the board (or anywhere with
	-- buildWindow), slot free, order, coins
	"RequestFinish", -- (slot: one of BuildRules.SLOTS)  1 a second; switches builds and finishNow on, save loaded, near the
	-- board, a build running there with FinishRules.HIDE_UNDER seconds or more left: a saved credit that covers its
	-- tier finishes it at once, else Roblox's purchase prompt opens for that tier (PurchaseService grants it)
	-- (with finishPill, buildPin and buildWindow on as well the board's distance is not checked: the button is on the
	-- Build window's pill, issue 1755)
	"ReportFinishSeen", -- (slot: one of BuildRules.SLOTS)  1 a second; the switches of FinishPillRules.active on, save
	-- loaded, a build running there whose Finish now has a price: logged as skip_offer_seen, once a build; nothing
	-- else changes
	"RequestCollectBuild", -- (what: an item id that waits, or one of BuildRules.SLOTS)  2 a second; switches builds and
	-- buildTrack on, save loaded, that build's time ran out on the server's clock and it waits in the save: builds it
	-- Check in card (CheckinService, behind checkinCard).
	"RequestCheckin", -- ()  1 a second; switch on, save loaded, today's day not taken yet (and for a save that never
	-- took one, 3:45 of play): gives that day's reward once
	"ReportTimeZone", -- (hours: int -12..14)  1 a second; switch on, save loaded, no time zone saved yet: saves it once
	-- Playtime gift ladder (PlayGiftService, behind playGifts, issue 2060).
	"RequestPlayGift", -- ()  1 a second; switch on, save loaded, the next of today's five gifts reached on the server's
	-- own clock of today's play (PlayGiftRules.ready): pays it once, in order
	-- Claim all (ClaimAllService, behind claimAll, issue 2549).
	"RequestClaimAll", -- (what: one of ClaimAllRules.KINDS)  1 a second (burst 2); switch claimAll and that place's own
	-- switches on, save loaded: pays every reward of that place that is ready on the save, each with the same checks as
	-- its single claim, at most ClaimAllRules.MAX; one notice names them all
	-- Tiered achievements (AchievementService, behind achievements, issue 2184).
	"RequestAchievementClaim", -- (key: one of AchievementRules.TRACKS' keys)  3 a second (burst 6); switch on, save
	-- loaded, the card open (AchievementsOpen), the track shown and its next tier reached and not claimed: pays that
	-- one tier once
	"RequestWearTitle", -- (key: a TitleRules title key, or "" for none)  2 a second (burst 4); switches achievements and
	-- achievementTitles on, save loaded, the card open, the title owned (its tier claimed): wears it, or none
	-- Game passes (PassService, behind passes).
	"RequestPass", -- (key: one of Passes.KEYS, place: one of MomentOfferRules.PLACES or nil)  1 a second; switch on, save
	-- loaded, the pass created and priced, not owned yet: opens Roblox's purchase prompt for it (the only way one
	-- opens). The place is only for purchase_step (momentOffer)
	-- Robux crates (CrateShopService, behind crateShop and pets).
	"RequestBuyCrate", -- (key: one of CrateRules.SHOP_KEYS)  1 a second; switches on, save loaded, this player's
	-- PolicyService info allows paid random items, the product created and priced: opens Roblox's purchase prompt
	-- Starter pack (StarterService, behind starterPack and passes).
	"RequestStarter", -- ()  1 a second; switches on, save loaded, the pack offered (StarterRules.offered) and its product
	-- created and priced: opens Roblox's purchase prompt for it (PurchaseService grants it)
	"RequestStarterOpened", -- ()  1 a second; switch on, save loaded: the player opened the pack window, saved once
	-- Gift stand (GiftService, behind giftStand and pets).
	"RequestGiftFavourite", -- (favourited: true)  1 a second; switches on, save loaded: the player's own favourite prompt
	-- said yes (the device tells it; trusted for this one free pet), saved once
	"RequestHotelSkip", -- ()  1 every 2 s; switch hotelGroupSkip: the player pressed Join on the Cat Hotel skip card; the
	-- server asks Roblox whether they are in the group and, if so, finishes the running Cat Hotel build (issue 3371)
	"RequestGiftCheck", -- ()  1 every 2 s; switches on: asks Roblox whether the player is in the group, shown as GiftGroup
	"RequestGiftClaim", -- ()  1 every 2 s; switches on, save loaded, the stand lit for this player, the favourite saved
	-- and the player in the group (asked again on the server): gives Starcoat once and writes the save
	"VerifyGroup", -- ()  switch groupVerify, one answered tap per 10 s (else GroupVerify "wait"): the server asks Roblox
	-- whether the player is in the group; on a join, the stand's gift and 150 coins, each once per save (issue 1111)
	-- (afterPrompt: true | nil) switch joinPromptCheck (issue 2602): true when sent after Roblox's join prompt closed;
	-- that tap waits 3 s instead of 10 and the server reads the group afresh. The prompt's own answer is never trusted
	-- ("joined") switch groupAsk (issue 4507): as true, and the prompt said joined: when the server does not see it
	-- yet it looks again for up to 95 s and at the next join, and pays only once it does
	"ReportGroupAsk", -- (what: "shown" | "join" | "no")  1 a second; only while GroupAskDue is set: the group tile came
	-- on screen or its Join was tapped (logged once a save), or its X was (saved, the tile never comes back)
	-- Free Rewards rows on the gift card (FreeRewardService, behind freeRewards, giftStand and pets).
	"ReportAsk", -- (id: string, answer: "yes" | "no" | "closed" | nil)  2 a second; an AskRules id the queue showed
	-- (answer nil) or that was answered: logged as ask_shown / ask_answered, at most 60 a visit (AskReportService)
	"RequestLikeAsk", -- ()  1 a second; switches on, save loaded, never asked and not paid: stamps likeAskedAt once
	-- (server os.time()); FreeLikeReadyAt shows when Claim unlocks. The like itself is never read or needed
	"RequestLikeAnswer", -- (answer: "yes" | "no" | "closed")  1 a second; likeAsk on and the ask due (LikeAskDue):
	-- clears it; "no" saves the visit, so it is not asked again for three visits (LikeAskService)
	"RequestNotifyAskSeen", -- ()  1 a second; only while NotifyAskDue is set: saves Suds's notification ask as shown
	-- for good and clears it (NotifyAskService, switch notifyAsk)
	"RequestFavouriteAskSeen", -- ()  1 a second; only while FavouriteAskDue is set: saves the favourite reminder as
	-- shown for good and clears it (FavouriteAskService, switch favouriteAsk)
	"RequestTipsOfferSeen", -- ()  1 a second; only while TipsOfferDue is set: saves the "Turn off tips?" card as shown
	-- for good and clears it (TipsOfferService, switch tipsOffer)
	"RequestStepMet", -- (id: string)  2 a second; switch firstPointer, save loaded: remembers in the save that the
	-- player started wash step or spa task `id` (letters only, 2 to 24 long, at most 40 a save), for the first meeting
	-- pointer; pays and unlocks nothing (MetService, MetRules)
	-- Spa supplies (SupplyService, switch spaSupplies, issue 1615; SupplyRules). Each needs the save loaded.
	"RequestReadySupply", -- (item: one of SupplyRules.ITEMS, or nil; on: boolean?)  3 a second; readies an item the
	-- save has uses of, or puts the ready one away for nil; spends nothing. With supplyStack `on` false puts only
	-- that item away and anything else readies it beside the others; `on` is not read with that switch off
	"RequestBuySupply", -- (item: one of SupplyRules.ITEMS that has a pack, place: string?)  1 a second (burst 2); enough
	-- coins and room under SupplyRules.MAX: takes the pack's price and adds its uses. `place` ("recap", the result
	-- card's button, recapShampoo) only goes into the event supply_bought
	"RequestFreeReward", -- (key: "like" | "play")  1 a second; switches on, save loaded, that row not paid yet; like:
	-- asked FreeRewardRules.LIKE_WAIT (10) or more seconds ago, pays 150 coins; play: 1800 s of play in total, gives
	-- one normal crate. Each once per save
	-- Visiting (VisitService, behind visiting).
	"RequestVisiting", -- (allowed: boolean)  1 a second; switch on, save loaded: the owner lets other players into
	-- their spa or not (save.visiting); while not, visitors inside are moved out
	-- Staff names (StaffNameService, behind staffRename).
	"RequestRenameStaff", -- (workerId: one of WorkerRules.IDS, text: string of at most 100)  1 a second; switch on, save
	-- loaded, that worker hired: the cleaned name (StaffNameRules.clean; "" is the default) is saved raw and shown only
	-- after Roblox's text filter
	-- Helper looks (WorkerService, behind helperLooks, issue 1747).
	"SetHelperLook", -- (workerId: one of WorkerRules.IDS, look: one of HelperLookRules.LOOKS, smock: one of
	-- HelperLookRules.SMOCKS)  1 a second (burst 3); switch on, save loaded, that worker hired: saved on the worker
	-- (nil for their own look and the mint smock) and their model is swapped
	-- Town ring (TownMapService, behind townMap, issue 2047).
	"TownTravel", -- (spot: a TownMapRules station, "Home" or "Spa1" to "Spa6")  one each 2 s; switch and ring on, no cat
	-- carried: the server moves the character there
	-- Travelling Stall (TownStallService, behind townStall with the ring placed, issue 2050).
	"BuyStallItem", -- (slot: one of TownStallRules.SLOTS, window: int, the restock window the card shows)  1 a second
	-- (burst 2); switch and ring on, save loaded, within TownStallRules.REACH of Spot_Stall, the window running now,
	-- the slot not bought this window, a decor piece not already built and coins enough: the coins go, the item comes
	-- (marketFree, issue 4172) slot TownStallRules.FREE_SLOT: the player's free first item, once for good, no coins
	-- Decor Crates (DecorCrateService, behind decorCrates, issue 3582).
	"OpenDecorCrate", -- ()  1 a second (burst 2); switch on, save loaded, one held: a decor piece the player has not
	-- built is picked (each the same chance) and built at once, or DecorCrateRules.REFUND coins when all are built
	-- Cosmetic Crates (CosmeticCrateService, behind cosmeticCrates, issue 4743).
	"OpenCosmeticCrate", -- ()  1 a second (burst 2); switch on, save loaded, one held: one prize from the chance list
	-- the card shows, a look not owned (into the save, wearable at once) or a finished rarity's coins
	"OpenAllCrates", -- ()  1 every 2 seconds; switch crateOpenAll on, save loaded: every crate held is opened, up to
	-- OpenAllRules.MAX, each as its own open does (OpenAllService, issue 4589)
	-- Winter Bells (BellService, behind christmasEvent and inside its dates, issue 2051).
	"ClaimBellGift", -- ()  1 a second: today's booth gift, once a UTC day
	"BuyBellItem", -- (id: a ChristmasRules item id)  1 a second (burst 3): bells enough and not owned yet
	"ClaimBellPresent", -- (id: one of ChristmasRules.presentChoices)  1 a second: a waiting day 7, 14 or 21 present
	"BuySnowCrate", -- ()  1 a second (burst 2); switch snowCrate on, the event running, at the booth, fewer than
	-- ChristmasRules.SNOW_MAX bought this event (save.bellsSnow) and SNOW_PRICE bells: the bells go, a Snow Crate comes
	-- Snow globe rolls (EventGachaService, behind eventGacha and the running event, issue 2194).
	"RollEventGacha", -- (size: 1 | 5 | 10)  1 a second (burst 2): at the booth, bells enough (EventGachaRules.BELLS)
	"BuyGachaShardItem", -- (id: an EventGachaRules.FEATURED id)  1 a second (burst 2): not owned, shards enough
	"RequestBuyGachaRoll", -- (size: 1 | 5 | 10)  1 a second (burst 2): eventGachaRobux on and PolicyService allows
	-- paid random items for this player; opens Roblox's prompt for that roll's product
	-- Funnel (FunnelService, behind onboardingFunnel).
	"ReportStep", -- (step: one of TelemetryRules.CLIENT_STEPS, CLIENT_STEPS_V2, CLIENT_STEPS_V3 or CLIENT_STEPS_TABS) or ("shop", one of TelemetryRules.SHOP_REPORTS) or ("wash_v2", one of TelemetryRules.WASH_V2_REPORTS) or (name, detail: a pair in TelemetryRules.CLIENT_EVENTS)
	-- 2 a second (burst 4); logged once per save (first_move also once per session as playtime_v1's moved), side
	-- events only in the save's first session; nothing else changes. (issue 2061) Also ("loaded", device: one of
	-- TelemetryRules.DEVICES), kept for this session's onboarding_v2 fields only, and (step: one of
	-- TelemetryRules.CLIENT_STEPS_V2) for onboarding_v2, behind onboardingV2. (issue 4601) Also ("path_window", window: a
	-- key of OnboardingV4Rules.WINDOWS) for onboarding_v4, behind onboardingV4. (issue 5135) Also ("quest_window", quest: the
	-- GuideRules.TEN id the save stands on) for quest_steps_v1, behind questSteps
	-- Shop tabs and taps (ShopTrackService, behind shopTrack, issue 4610, or shopFunnelV2, issue 4711).
	"ReportShop", -- (what: one of ShopTrackRules.WHATS, key: one of ShopTrackRules.TABS or ITEMS, how: one of HOWS)
	-- 4 a second (burst 12); switch on; logged as shop_visit, shop_tab and shop_tap, nothing else changes
	-- (issue 5386) Also ("offer", key: one of CoinOfferRules.RUNGS, place: one of MomentOfferRules.PLACES), behind
	-- momentOffer: logged as offer_shown
	-- Build notification (NotifyService, behind longBuildOffer).
	"ReportOptIn", -- (result: one of NotifyRules.RESULTS)  1 a second; logged as notify_opt_in, nothing else changes
	-- Invite chip (VisitService, behind inviteChip, issue 1776).
	"ReportInvite", -- (result: one of FriendViewRules.INVITE_RESULTS)  1 a second (burst 2); switch on; logged as invite_shown or invite_opened, nothing else changes
	-- Friend washes (FriendWashService, behind friendWash, issue 2059).
	"RequestFriendWash", -- ()  1 a second (burst 2); switch on, both saves loaded, the character within FriendWashRules.REACH
	-- of another player's tub, Roblox friends, that spa open to visitors, nobody helping there, the helper not helping
	-- elsewhere and under today's FriendWashRules.DAY_CAP: starts a friend wash of the first customer that player's
	-- helpers may take; paid on the server only once the helper stayed by the tub until it filled
	-- Scene skips (SplitService, behind sceneSkip, issue 1398).
	"ReportSkip", -- (scene: one of SceneSkips.SCENES, seconds: number, step: number)  1 a second (burst 3); switch on;
	-- logged as scene_skip with the seconds watched; nothing else changes
	-- Suds's help bubble (BubbleService, behind sudsBubble).
	"ReportBubbleSeen", -- (id: one of BubbleRules.IDS)  2 a second; switch on, save loaded; marks that bubble shown in the
	-- save so it never shows again, nothing else changes
	-- The back door expansion (ExpansionService, behind expansionDoor, issue 1041).
	"RequestUnlockExpansion", -- ()  1 a second; switch on, save loaded, still locked, the character within
	-- ExpansionRules.SERVER_REACH studs of the plot's SpotGardenDoor, ExpansionRules.PRICE coins
	-- The Cat Hotel (HotelService, behind catHotel with expansionDoor, issue 1049).
	"BookStay", -- (room: int 1..4, hours: 1 | 4 | 8)  1 a second; save loaded, hotel open, within HotelRules.SERVER_REACH With hotelPets on, a third argument names the guest: (room, minutes, pet: the id of one of the player's own pets, int 1..1e9), which must be in the pen (no slot), not asleep in another room, and booked for one of HotelRules.MINUTES (HotelRules.canBookPet); the desk has no guest then
	-- of the back door, a guest waiting, the room open and free: the guest sleeps there for `hours` of server time
	"CollectRoom", -- (room: int 1..4?)  1 a second; the same checks of place; the ended stay in `room` (nil: every one)
	-- is taken out of the save, then pays HotelRules.pay and its gift
	-- Pet expeditions (ExpeditionService, behind hotelExpeditions with catHotel, issues 3414 to 3417).
	"StartExpedition", -- (key: string, petIds: { int 1..1e9 }, 1 to 4 of them)  1 a second; save loaded, hotel open, within
	-- ExpeditionRules.SERVER_REACH of the desk, the expedition unlocked, a crew slot free, every pet a spare one (no
	-- slot, not away), the required rarity in the crew: the crew goes out for its time of server time
	"CollectExpedition", -- (slot: int 1..2)  1 a second; the same checks of place; the ended crew in `slot` leaves the
	-- save first, then the server rolls success and reward and pays
	-- Send feedback (FeedbackService, behind feedback, issue 1081).
	"SendFeedback", -- (choice: one of FeedbackRules.CHOICES, note: string?)  3 a day; switch on; with feedbackText the note is needed and the choice may be NO_CHOICE;
	-- the note, at most FeedbackRules.noteMax characters, is filtered before it is kept; a bad note is dropped
	-- Codes in the store (CodeService, behind codes, issue 1769).
	"RedeemCode", -- (text: string)  one each 2 seconds and 10 a minute; switch on, save loaded; CodeRules.normalize,
	-- then the code list from the DataStore: a known, unended code this save has not used pays once; a wrong and a used
	-- code get the same answer (switch codeWhy: CodeResult names why)
	-- Reset my game (ResetService, behind resetSave, issue 1037).
	"RequestResetSave", -- ()  once in 5 seconds; switch on, save loaded, the dev game, Studio or the group's owner:
	-- the save goes back to a new one (receipts and passes kept) and the player is kicked to rejoin at the opening
	-- The dev game counts its own split customers (FigureWatchService, behind figureWatch, issue 1579).
	"FigureWatch", -- (looks: int 1..WatchRules.MAX_LOOKS, splits: int 0..looks, worst: int, own: boolean)  2 a minute;
	-- switch on; checked by WatchRules.clean and added to the day's totals, with nothing about the player kept
	-- The wash hold's cap (SpaService, behind washPause, issue 1247).
	"ReportWashBusy", -- (catId: int)  1 a second; the player touched their wash: the time is kept as their last wash
	-- input, so the bars' hold ends HeartRules.HOLD_IDLE seconds after the last one; nothing else changes
	-- The wash tools' pick (SpaService, behind pickTool, issue 1752).
	"ReportToolPick", -- (catId: int, picked: boolean)  2 a second, bursts of 4; false: a step's tool started to wait on
	-- the table, true: it was picked up. catId must be the player's cat in the tub with its hand work still on the
	-- clock. The server measures the wait itself and takes it off the wash's seconds, at most
	-- PickToolRules.CREDIT_MAX a pick and MAX_PICKS picks a wash; a wait with work reported inside it earns nothing
	-- The Profile card (ProfileService, behind profile, issue 2192).
	"RequestProfile", -- ()  1 a second (burst 2); switch on, save loaded: Profile answers with the player's own numbers
	-- Saved settings (SettingsService, behind saveSettings, issue 2316).
	"RequestSaveSettings", -- (settings: { music, sounds, lessShake, lessSparkle, hudSize, rareShouts })  1 a second
	-- (burst 2); switches saveSettings and settingsCard on, save loaded, a table holding exactly SettingsRules.KEYS with
	-- levels in 0..1, booleans and a HUD size of SettingsRules.HUD_SIZES (SettingsRules.parse), else refused: stored in
	-- save.settings
	-- Top Supporters board (SupporterService, behind topSupporters, issue 2351).
	"RequestSupporterHide", -- (hidden: boolean)  1 each 2 seconds; switch on, save loaded, a boolean
	-- (SupporterRules.parseHide), else refused: save.supporter.hidden, and the player's store entry is taken out
	-- (hidden) or written back (shown)
	-- Thank You item (ThankYouService, behind thankYouItem, issue 2359).
	"RequestThankYou", -- ()  1 each 2 seconds; switch on, save loaded, the product made and priced, under
	-- ThankYouRules.DAILY_MAX buys today and ThankYouRules.PROMPT_SECONDS since the last prompt: opens Roblox's prompt
	-- Roblox Plus perks card (PlusService, behind plusPerks, issue 2531).
	"RequestPlusPrompt", -- ()  1 each 2 seconds; switch on, the player not a Plus member (Player.HasRobloxSubscription)
	-- and PlusRules.PROMPT_SECONDS since their last prompt: opens Roblox's own Plus prompt
	-- Looks packs (LooksPackService, behind looksPacks, issue 2361).
	"RequestLooksPack", -- (key: one of LooksPackRules.KEYS)  1 each 2 seconds; switch on, save loaded, the pack not
	-- owned, the product made and priced, LooksPackRules.PROMPT_SECONDS since the last prompt: opens Roblox's prompt
	-- Helpers hand the clean cat to the customer waiting for it (WorkerService, behind helperHandOver, issue 3344).
	"ReportHelperOwnerSeat", -- (id: one of WorkerRules.IDS, spot: int 0..HelperReturnRules.MAX_SPOT)  2 a second
	-- (burst 4); switch on, save loaded, that helper hired: the waiting place their customer took (0: stopped waiting).
	-- Only where the helper walks the cat: the server works the position out itself, and pay is unchanged
}

-- Server -> client.
Remotes.ServerToClient = {
	"Notice", -- (kind: "info" | "warning", text: string, icon: string?)  a short line the client shows as a toast; icon is a cat name
	"CatReady", -- (catId: number, kind: string?, needs: { CatRules.Need }?, locked: { CatRules.Need }?, stray: boolean?, brushStrokes: number, dirt: number?, slow: boolean?, long: boolean?)
	-- a dirty cat is in the tub; kind and needs come with a customer's cat or a stray, locked lists needs whose station
	-- is not built, stray is true for a stray (switch strays) that moves into the window once clean; kind is SudsRules.NAME
	-- for the opening's kitten (switch sudsWash), who skips the bows; dirt is the cat's dirt level 1 to 4 (switch dirtLevels): the
	-- client takes off the mud and tangle pieces above it; long: this cat may get the longer wash (switch washThorough), false for a new save's first ones
	"CustomerQueue", -- (kinds: { string }, needs: { { string } }, dirt: { number }?, hearts: { { number } }?)  the cats waiting at the door, front first, what each needs, with dirtLevels on each one's dirt level, and with heartBar on each one's heart bar { since, lasts, stops, paused } in server time (switch customers)
	"CustomerLeft", -- (place: number, kind: string)  the customer at that place of the line as shown left with their cat, their heart bar empty (switch heartBar); sent before the line is redrawn
	"Residents", -- (list: { { cat: string, bow: string? } })  the display window's cats, in order (switch strays)
	"WindowTips", -- (coins: number, total: number)  window cats tipped; total is the save's coins (switch strays)
	"CatIndex", -- (index: { [cat]: { washed: boolean, resident: boolean } }, claims: { [key]: true }?)  the stamped cats
	-- (switch catIndex), and with indexMilestones on the milestone keys this save has claimed; a third value, marks:
	-- { [cat]: true }?, the hidden marks found (switch hiddenMarks, issue 3094)
	"Builds", -- (builds: { [slot]: { item, endsAt } }, built: { string }, serverNow: number, credits: { [tier]: count }, ready: { string })  for the
	-- board and countdowns; credits are the Finish now credits by tier "1" to "5" (empty while finishNow is off);
	-- ready are the item ids whose time is up and that wait for the player's tap, first ready first (empty while
	-- buildTrack is off)
	"BuildFinished", -- (id: string)  a build just finished, or finished while the player was away: celebrate (switch builds)
	"Hotel", -- (state: { open: boolean, rooms: number, stays: { [room string]: HotelRules.Stay }, guest: HotelRules.Guest?, now: number })
	-- the Cat Hotel as it is now, after every change (catHotel)
	"Expeditions", -- (view: { open: boolean, wins: { [key]: number }, crews: { [slot]: ExpeditionRules.Crew }, now: number })
	-- the pet expeditions as they are now, after every change (hotelExpeditions)
	"ExpeditionPaid", -- (slot: number, key: string, success: boolean, coins: number, reward: string, words: string, pets: { number })
	-- a crew checked in: for the result screen (hotelExpeditions)
	"EventGacha", -- (state: { open, rolls, sureIn, shards, robux, results: { EventGachaRules.Result }? }?)  (eventGacha,
	-- issue 2194) the player's snow globe rolls after a roll, a shard buy, a policy read and on join; nil while off
	"TownGiftOpened", -- (rewardId: a TownGiftRules reward id, at: Vector3, left: number, first: boolean (giftFirst,
	-- issue 3312: this was the player's first gift, rolled from the crates and pets))  (townGifts, issue 2560) this
	-- player walked into a town gift at `at`: the reward rolled and already paid, and how many more they may pick up today
	"BellItems", -- (owned: { string })  (christmasEvent, issue 2051) the Winter Bells items the player owns, after a
	-- buy or a present and on join
	"StallStock", -- (stock: TownStallRules.Stock)  (townStall, issue 2050) the Travelling Stall for this player: the
	-- window, the next restock's os.time() and each slot's offer, bought and open; on join, after a buy, at a restock
	"HotelPaid", -- (room: number, coins: number, gift: "coins" | "bow" | "crate", giftText: string, kind: string)  a stay
	-- checked out: its coins (the bonus included) and its thank-you gift, for the reward popup (catHotel)
	"PhotoPaid", -- (catId: number, coins: number, total: number, recap: RecapRules.Recap?)  the photo paid; total is the save's coins; recap for a customer, or the kitten's score card (mascot), while recapCard is on
	"Quests", -- (quests: { { id, text, goal, progress, coins, weekly: boolean, done: boolean } }, weeklyCrate: boolean, dayEnds: number)  the open
	-- quests, today's daily ones first, whether this week's crate is taken, and the os.time() the daily ones reset (switch quests)
	"Achievements", -- (rows: { AchievementRules.Row }, titles: { TitleRules.Entry }?)  the Trophies card's tracks: tier
	-- claimed, count, next target, ready, reward (switch achievements; sent once the card is open); and with
	-- achievementTitles the titles, owned or not, and the one worn
	"CatPass", -- (state: CatPassRules.State?)  the player's CatPass: season, days left, points, level, the levels
	-- claimed on each track, whether the paid track is owned and sells; nil with the switch off or between seasons
	"PassWear", -- (state: PassWearRules.State?)  the outfits and themes the save owns and the one of each that is on; nil
	-- with the switch off (switch passWear)
	"CrateOpened", -- (kind: string, pet: { id, kind, star })  the crate the player tapped and the pet in it (switch pets)
	"HelperPaid", -- (id: one of WorkerRules.IDS, coins: number)  that helper just finished a cat and paid this many coins
	-- into the save: a popup over their stand, only for the owner (switch helperPopups, issue 743)
	"HelperOwner", -- (what: "take" | "back", id: one of WorkerRules.IDS, a: number, kind: string)  "take": that helper
	-- takes the customer at line place a (as shown) and they go to wait; "back": that helper's wash is done and the cat
	-- is carried back in a seconds, so its waiting customer takes it home. Owner only (switch helperWait, issue 2893)
	"CodeResult", -- (ok: boolean?, icon: string?, used: { { code, icon, amount?, name? } }, why: string?, got: string?)
	-- (switch codeRewards: got is what a true answer paid, in words)  the answer to RedeemCode: true
	-- and the reward's picture, or false (wrong, ended, used and too fast look the same unless switch codeWhy, which
	-- adds why: one of CodeRules.WHY); nil with the used list alone when the save loads. To that player only (codes)
	"DecorCrateOpened", -- (piece: a DecorCrateRules piece id or "coins", pool: string)  the Decor Crate the player opened,
	-- already paid, and the pieces it could give, ids joined by ",", for the roll (decorRoll, issue 4508)
	"CosmeticCrateOpened", -- (prize: a CosmeticCrateRules look id or "CoinsRare", owned: string)  what the Cosmetic Crate
	-- the player opened gave, already in the save, and the looks owned before it, ids joined by ",", for the roll
	"AllCratesOpened", -- (haul: OpenAllRules.Haul)  Open all's summary: the pets, decor and coins that came out, already
	-- in the save (crateOpenAll, issue 4589)
	"PetFused", -- (pet: { id, kind, star })  three pets fused into this one, a star higher (switch pets)
	"Pets", -- (pets: { { id, kind, star, slot? } })  every pet the player owns, after each change (switch pets)
	"CatStage", -- (catId: number, seq: number, stage: SpaRules.Stage, strokes: number, photoWaiting: boolean)  the server's view
	-- after every spa report, so a client whose step was refused falls back to it instead of getting stuck
	"CatGaveUp", -- (catId: number)  the server sent that cat back to its owner (RequestGiveUp): the tub is empty (issue 3363)
	-- (catId, kind: string, home: boolean) with giveUpClear (issue 4170): the cat's kind, and whether its owner goes home
	-- with it (the counter is full) or stands at the counter again; the owner leaves the waiting area either way
	"RareShout", -- (who: string, what: string, sort: "pet" | "cat")  someone on some server got a Legendary pet from a
	-- crate or washed a Legendary customer: a 4 s gold banner with its picture (switch rareShout, issue 2057). Never a user id
	"Profile", -- (view: { name: string, all: { [key]: number }, week: { [key]: number } })  the answer to RequestProfile:
	-- the player's own display name and the Profile card's numbers (ProfileRules.view), to that player only (switch profile)
	"PlayerSettings", -- (settings: SettingsRules.Settings)  the player's saved Settings card values, cleaned
	-- (SettingsRules.clean), once when the save loads and only if it holds some (switches saveSettings and settingsCard)
	"SupporterTotal", -- (robux: number)  the Robux this player has spent in the game, as the Top Supporters board counts it,
	-- to that player alone, when the save loads and after each purchase (switch supporterAmounts, issue 4712)
	"SpectateTime", -- (userId: number, total: number, visit: number)  to the game's owner alone, after an accepted
	-- RequestSpectate: the seconds that player has played in all and this visit (switch ownerSpectateTime, issue 4714)
	"WashWatched", -- (watched: boolean)  to a player the game's owner starts or stops spectating, to them alone: their
	-- device sends ReportWash meanwhile (switch ownerSpectateWash, issue 4754)
	"SpectateWash", -- (userId: number, wash: WashWatchRules.pack's list, or false)  to the game's owner alone: the wash on
	-- the screen of the player he spectates, checked and built anew by the server (switch ownerSpectateWash, issue 4754)
	"JoinSent", -- ()  once, after everything the server sends when the save loads: the loading screen may leave (switch
	-- loadWhole, LoadWholeRules; sent with the switch off too, it changes nothing)
}

function Remotes.folder(): Folder
	local existing = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if existing ~= nil then
		return existing :: Folder
	end
	return ReplicatedStorage:WaitForChild(Remotes.FolderName) :: Folder
end

function Remotes.event(name: string): RemoteEvent
	return Remotes.folder():WaitForChild(name) :: RemoteEvent
end

return Remotes
