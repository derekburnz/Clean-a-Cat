--!strict
-- FIXTURE, not game code: src/shared/SaveSchema.luau as the build on live has it.
-- Live build: c38a234dcb887b2ca6477fe626478fa0ff056e38
-- Written by tools/live-save-fixture.sh; never edit by hand. tests/specs/SaveCompat.spec.luau reads it.
-- SaveSchema: what one player's save holds, and how an old save is brought up to date. Pure (no Roblox services),
-- so tests/specs/SaveSchema.spec.luau checks it.
--
-- Adding a field:
-- 1. Add it to Save and to template() with its starting value.
-- 2. If old saves need a value other than the template's, raise VERSION and add a step to migrate().
-- 3. A field old saves can simply lack (read as nil until first written) needs no VERSION bump. Then keep the
--    feature that writes it behind a live switch (shared/LiveFlags) that stays off until every running server has
--    the new code: an old server loads the save without that field and writes it back without it.
-- Never rename or reuse a field: old saves still hold the old name.

-- A cat living in the display window. `cat` is a coat name from the Cat Index (for example "Smudge").
export type Resident = {
	cat: string,
	bow: string?, -- one of SpaRules.BOWS, or nil
	since: number, -- os.time() it moved in
}

-- A build running in one slot. The server sets endsAt (os.time()); it finishes when os.time() passes it, so it
-- also finishes while the player is away.
export type Build = {
	item: string, -- what is being built, for example "BrushTable" or "VipRoom"
	endsAt: number,
}

-- One cat's Cat Index stamps.
export type IndexEntry = {
	washed: boolean,
	resident: boolean,
}

-- A worker the player hired (WorkerRules, issue 509), by id ("Jo", "Sam", "Lou").
export type Worker = {
	mode: string, -- which cat they take next: "first", "leaving", "rarest" or "dirtiest"
	level: number, -- 1 to 5
	name: string?, -- the name the player typed, raw; filtered again on every load (#487); nil for the default
	station: string?, -- the plot spot their station stands on, nil until it is placed
	hiredAt: number, -- os.time()
	look: string?, -- (helperLooks, issue 1747) one of HelperLookRules.LOOKS; nil for their own look
	smock: string?, -- (helperLooks) one of HelperLookRules.SMOCKS; nil for the mint smock
}

-- A pet from a crate (issues 511 and 512). `id` is unique in this save (nextPetId).
export type Pet = {
	id: number,
	kind: string, -- the pet's name in the crate tables
	star: number, -- 1, 2 or 3 after star ups
	slot: string?, -- who it stays beside: "player", "player2" (second slot pass) or a worker id plus "1" or "2"; nil
	-- in the pen
}

-- The quest book (issue 516). Days count in the player's own time zone (tz, hours, saved once and never changed);
-- weeks from Monday 00:00 UTC.
export type Quests = {
	tz: number?, -- whole hours from -12 to +14; nil until the first join after quests switch on
	day: number, -- the day the daily quests were drawn for
	daily: { string }, -- today's quest ids
	progress: { [string]: number }, -- by quest id, daily and weekly
	claimed: { [string]: boolean }, -- rewards taken, by quest id
	week: number, -- the week the weekly quests are for
	weeklyCrate: boolean, -- the crate for finishing every weekly quest is taken
}

-- The check in card (issue 517): days played, not days in a row.
export type CheckIn = {
	days: number, -- rewards taken on this card, 0 to 7; the card starts again after 7
	lastDay: number, -- the day number (SaveSchema.day, the player's own time zone as quests use) of the last reward,
	-- so one a day
	weeks: number?, -- (checkinPlus, issue 1286) cards finished, for the week count CheckinRules.weekTimes
	lucky: number?, -- (checkinPlus) seconds of play left of Lucky Hour (double coins from washes)
}

-- A cat waiting on the bench, so the bench survives a rejoin (issue 523).
export type BenchCat = {
	kind: string,
	dirt: number,
	needs: { string },
}

export type Save = {
	version: number,
	createdAt: number, -- os.time() of the first join
	lastSeen: number, -- os.time() of the last save
	playSeconds: number,
	coins: number, -- paid by SpaService (photo, customers)
	funnel: { [string]: boolean }, -- Telemetry funnel steps this save already logged
	-- First slice (#31). Each is filled in by its own feature behind its own switch.
	stars: number, -- customer stars
	residents: { Resident }, -- window cats, in the order they moved in
	tools: { [string]: boolean }, -- bought tools, for example BubbleSoap = true
	stations: { [string]: boolean }, -- finished stations and rooms, for example BrushTable = true
	builds: { [string]: Build }, -- running builds by slot name ("station", "room")
	keptBuilds: { { key: string, value: any } }?, -- running builds of items this server does not know, parked until a
	-- server that knows them loads the save (SaveKeep, issue 1469). Not in a new save.
	codesUsed: { string }?, -- (switch codes, issue 1769) the store codes this save has used, the newest CodeRules.USED_MAX;
	-- nil in a save that never used one
	returnGift: boolean?, -- (switch returnGift, issue 2055) true once the come back tomorrow crate was given; nil before
	-- (switch christmasEvent, issue 2051; ChristmasRules) Winter Bells: the bells held, today's bells day (UTC day,
	-- earned today, gift taken, event days played, presents given), the shop items owned and whether the bells left
	-- at the end were turned into coins. All nil in a save that never played the event.
	bells: number?,
	bellsDay: { [string]: any }?,
	bellsItems: { string }?,
	bellsEnded: boolean?,
	-- (issue 3393) true once the Event Booth intro scene began. The scene is out of the game (issue 4699): nothing reads
	-- or writes it now, and it is kept so a save that has it loads the same on every server.
	bellsIntro: boolean?,
	-- (switch snowCrate, issue 2673; ChristmasRules.snowBought) Snow Crates bought at the Event Booth this event, 0 to
	-- ChristmasRules.SNOW_MAX. Nil in a save that never bought one; an old server keeps it untouched. The part bell of
	-- the Snow pets' bonus lives in bellsDay (key part), not here.
	bellsSnow: number?,
	-- (switch advent, issue 2178; AdventRules) the advent calendar doors opened, 1 to 24. Door 24 in it means the big
	-- star is owned. nil in a save that never opened one; a missed door is never added.
	adventOpened: { number }?,
	-- (switch eventGacha, issue 2194; EventGachaRules) the snow globe rolls: { rolls, pity (rolls since the last
	-- Legendary), shards }. Nil in a save that never rolled; an old server keeps it untouched.
	bellsGacha: { [string]: any }?,
	-- (switch globeGift, issue 3752; EventGachaRules.giveWelcome) true once the one free welcome Snow Globe roll was
	-- given. Top level, not in bellsGacha, because an old server rewrites bellsGacha without unknown keys on every roll.
	-- Nil in a save that never got it; an old server keeps it untouched (and gives no welcome roll itself).
	bellsGlobeGift: boolean?,
	-- (issue 2235; ChristmasRules.cleanSources) where each owned Winter Bells item came from, by item id: "bells",
	-- "present", "shards" or "robux". Nil in a save that never got one after this field; an item with no entry counts
	-- as "bells". Only the server writes it. Robux items add no collection luck.
	bellsSource: { [string]: string }?,
	-- (switch townGifts, issue 2560; TownGiftRules) town gifts picked up today: { day (UTC day), count }. Nil in a save
	-- that never picked one up; an old server keeps it untouched.
	townGifts: { [string]: any }?,
	-- (switch goalVariety, issue 3365; GoalVarietyRules) what the variety goals saw: { gift = true, stands = { Stall =
	-- true } }. Nil in a save that did none; an old server keeps it untouched.
	goalMore: { [string]: any }?,
	-- (switch marketFree, issue 4172; TownStallRules) true once the Market's free first item is taken, for good. Top
	-- level, not in goalMore, because an old server rewrites goalMore without unknown keys on every stand visit. Nil in
	-- a save that never took it; an old server keeps it untouched (and offers no free item itself).
	marketFree: boolean?,
	-- (switch shampooFirst, issue 4700; ShampooFirstRules) true from the first pack of Bubble Shampoo bought in the
	-- Supplies tab on, so the cheap first pack is sold once. Nil in a save that bought none since this field; an old
	-- server keeps it untouched (and sells every pack at the full price).
	shampooFirst: boolean?,
	-- (switch questTapClaim, issue 4297; QuestClaimRules) the finished Main Quest that waits for its Claim, and what was
	-- counted for the quest after it meanwhile. Top level, not in guide, because an old server rebuilds guide without
	-- unknown keys. Nil while none waits; an old server keeps it untouched. Read with QuestClaimRules.read.
	guideWait: { id: string, nextId: string?, count: number }?,
	-- (switch questFinale, issue 4761; QuestFinaleRules) "due" once the tenth Main Quest was paid with its Royal Crate and
	-- its final scene has still to play, "seen" from the scene's start on. Nil in every other save, one that was past the
	-- tenth quest before the switch too; an old server keeps it untouched (and plays no scene).
	questFinale: string?,
	readyBuilds: { [string]: number }?, -- builds whose time is up and that wait for the player's tap, item id = the
	-- os.time() they were ready (BuildReadyRules, switch buildTrack, issue 1511). Not in a new save; nil when none wait.
	oldRefunds: { [string]: boolean }, -- builds whose coins were paid back once a switch took them out (BuildRules.oldRefund)
	index: { [string]: IndexEntry }, -- Cat Index stamps by coat name
	indexBonusPaid: boolean, -- the full set bonus, paid once
	indexClaims: { [string]: boolean }, -- Cat Index milestones claimed, by key ("Common.half", "Index.all"); a claim
	-- is kept for good, and its permanent bonus with it (IndexMilestones, switch indexMilestones, issue 1506)
	-- (switch hiddenMarks, issue 3094; HiddenMarkRules) the hidden marks found under cats' mud, by coat name, each its
	-- own Cat Index stamp. Nil in a save that never found one; an old server keeps it untouched.
	indexMarks: { [string]: boolean }?,
	tutorialStep: number, -- the highest first session step reached (0 before the first scrub)
	suds: number, -- how far the opening's kitten got: SudsRules.NONE, BOX (box opened) or DONE (washed and named)
	-- (switch bedCat, issue 5185; BedCatRules) the washed cat the player put on the spa's bed in Suds's place, by coat name.
	-- Nil for Suds; an old server keeps it untouched (and shows Suds). Read with BedCatRules.clean.
	bedCat: string?,
	bubbles: { [string]: boolean }, -- Suds's help bubbles this save already showed, by BubbleRules id (switch sudsBubble)
	-- The agreed design (issue 523). Each is written only by its own feature behind its own switch.
	bows: { [string]: boolean }, -- bow tiers bought (issue 508); the plain ribbon is everyone's and not stored
	bow: string, -- the bow tier tied on every hand washed cat
	workers: { [string]: Worker }, -- hired workers by id
	pets: { Pet }, -- every pet owned, doubles too, until three fuse
	nextPetId: number,
	crates: { [string]: number }, -- unopened crates by kind ("normal", "good")
	boughtCrates: number?, -- (issue 4369) how many of the unopened Bubble Crates (kind "normal") were bought with Robux, so a
	-- reset keeps them (ResetRules). May be more than are held: read with CrateRules.boughtHeld. Not in a new save; nil
	-- until the first buy.
	quests: Quests,
	checkin: CheckIn,
	eventWashes: { [string]: number }, -- (switch liveEvents, issue 1399) hand washes during each freeBow live event,
	-- by event id; at EventRules.FREE_BOW_WASHES its bow was given, and it counts no further
	receipts: { string }, -- the newest PurchaseIds already granted (at most RECEIPTS_KEPT), so a product is never
	-- granted twice
	starterEndsAt: number, -- os.time() the starter pack offer ends: stamped once by SaveSchema.stampStarter as
	-- createdAt + 72 hours (the owner's call: 72 hours from first join) while it is 0, and moved once
	-- after: (starterTwenty, issue 4746) to 20 minutes from the group offer's answer (StarterRules.startTwenty)
	starterPet: boolean, -- the starter pack's golden pet was given (StarterRules.givePet, issue 1090)
	starterOpened: boolean, -- the player opened the starter pack window once: its button never bobs again (issue 528)
	visits: number, -- joins of this save, the first included (the starter pack button bobs on visits 2 to 4)
	asks: { [string]: boolean }, -- first session asks and HUD unlocks already shown, by ask id (issue 522)
	met: { [string]: boolean }, -- wash steps and spa tasks the player has started, by step id (MetRules, issue 1583)
	supplies: { [string]: number }, -- spa supplies: uses held by item id, 1 to 99 (SupplyRules, issue 1615)
	supplyReady: string, -- the supply item readied for its next job, "" for none (SupplyRules.readied)
	giftClaimed: boolean, -- the gift stand's pet (issue 521) is granted
	giftFavourite: boolean, -- the player said they favourited, as the client told it (only for that cosmetic)
	freeRewards: { play: boolean, like: boolean }, -- the gift card's Free Rewards rows already paid (issue 730)
	likeAskedAt: number, -- os.time() the card's like ask was first opened, 0 before (FreeRewardRules; never a like)
	likeNoVisit: number, -- the visit the like ask was last answered "Not now", 0 before (LikeAskRules)
	likeNos: number, -- how many times the like ask was answered "Not now" (LikeAskRules.MAX_NOS)
	likeYes: boolean, -- the like ask was once answered "yes": it never comes again
	visiting: boolean, -- others may visit this spa (issue 520)
	expansionUnlocked: boolean, -- the back door expansion is unlocked with coins (ExpansionRules, issue 1041)
	hotel: { stays: { [string]: any }, kept: { { key: string, value: any } }? }, -- the Cat Hotel's stays by room "1"
	-- to "4" (HotelRules.Stay; issue 1049). `kept`: stays this server does not know, parked (SaveKeep, issue 1469)
	-- (switch hotelExpeditions, issues 3414 to 3417; ExpeditionRules.State) the pet expeditions: wins by expedition key and
	-- the crews away by slot "1" or "2". Nil until the first expedition; an old server ignores it.
	expeditions: { wins: { [string]: number }, crews: { [string]: any } }?,
	-- (switch firstSure, issues 4234 and 4257; ExpeditionRules.SureMark) which crew away is the sure first expedition:
	-- its slot and the second it left. Top level, not in expeditions.crews, because an old server rewrites the crews
	-- without unknown keys on every read. Nil when no sure crew is out; an old server keeps it untouched (and rolls
	-- that crew's real chance if the player collects there).
	expeditionSure: { slot: string, startAt: number }?,
	jarCoins: number, -- the tip jar's coins waiting (issue 517). The jar is gone (issue 2311): JarService pays what is
	-- left once on load and sets this to 0. Kept so old saves load; nothing else reads it.
	jarTips: { count: number, coins: number }?, -- the tips hand washes dropped in the jar (issue 1870); paid and
	-- cleared on load with jarCoins (issue 2311). Not in a new save; nil is an empty jar.
	jarAt: number, -- os.time() the jar was last filled or emptied; no longer read (issue 2311)
	bench: { BenchCat }, -- the cats waiting, front first, as last saved
	reopens: number, -- Grand Reopenings done (none at launch; see reopen)
	finishCredits: { [string]: number }, -- Finish now bought with nothing left to finish, by tier "1" to "5": the next
	-- one it covers is free (FinishRules, issue 515)
	passes: { [string]: boolean }, -- game passes this save knows the player owns, by Passes key (issue 518): set when a
	-- purchase completes or Roblox says so on a join, and never taken back, so a slow ownership check loses nothing
	guide: { at: number, count: number }?, -- where the save is in the guide quest (GuideRules.Guide, switch guideQuest,
	-- issue 1581). Not in a new save; nil until the switch is first on for it. Read with GuideRules.clean.
	crateLuck: { [string]: number }?, -- crates of each kind opened since its last Epic or better, 0 to 9 (the luck
	-- counter, CrateRules.open, switch crateTypes, issue 1892). Not in a new save; nil until the first such crate.
	catPass: { [string]: any }?, -- the CatPass: season, points, levels claimed on each track, the paid track owned,
	-- today's counts and the things owned for good (CatPassRules.Pass, switch catPass, issue 1883). Not in a new save;
	-- nil until the switch is first on for it. Read with CatPassRules.clean.
	badges: { got: { [string]: boolean }, washes: number, fiveStar: boolean }?, -- (switch badges, issue 2054) the
	-- Roblox badges this save was awarded, by Badges key (never taken back), the hand washes counted for the wash
	-- badges (up to Badges.WASHES_MAX) and whether a wash scored five stars. Not in a new save; read with Badges.clean.
	playGifts: { day: number, seconds: number, got: number }?, -- (switch playGifts, issue 2060) today's playtime
	-- gift ladder: the player's calendar day (SaveSchema.day), seconds played that day and gifts taken that day. Not in
	-- a new save; nil until the switch is first on for it. Read with PlayGiftRules.clean.
	stall: { window: number, bought: { string } }?, -- (switch townStall, issue 2050) the Travelling Stall's restock
	-- window last bought in and the slots ("pet", "supply", "decor") bought in it; an older window is a restock. Not in
	-- a new save; nil until the first buy. Read with TownStallRules.clean. (stallStock, issue 3576) the stock stall's
	-- slots "s1" to "s6", one entry per buy; read with TownStallRules.cleanBuys.
	decorCrates: number?, -- (switch decorCrates, issue 3582) Decor Crates held, 0 to DecorCrateRules.MAX. Not in a new
	-- save; nil until the first one. Read with DecorCrateRules.clean.
	-- (switch bellsGone, issue 4744; BellSwapRules) true once the bells, globe rolls, presents and shards left in this save
	-- became Cosmetic Crates and coins. Nil until then; an old server keeps it untouched.
	bellsSwapped: boolean?,
	-- (switch cosmeticCrates, issue 4743; CosmeticCrateRules) Cosmetic Crates held, 0 to 99, and the crates opened in a
	-- row with no Legendary, 0 to 19. Nil until the first crate; an old server keeps both untouched.
	cosmeticCrates: number?,
	cosmeticLuck: number?,
	friendWash: { day: number, count: number }?, -- (switch friendWash, issue 2059) friend washes this player finished
	-- today at friends' tubs: the player's calendar day (SaveSchema.day) and the count, at most FriendWashRules.DAY_CAP.
	-- Not in a new save; read with FriendWashRules.clean.
	spaHearts: { count: number, likers: { string } }?, -- (issue 2187) hearts other players gave this
	-- spa. The heart signs are gone (issue 4738): nothing reads or writes it, and an old save keeps what it holds.
	achievements: { counts: { [string]: number }, tiers: { [string]: number }, worn: string? }?, -- (switch
	-- achievements, issue 2184) tiered achievements: each track's count and tiers claimed, by AchievementRules track
	-- key, and (achievementTitles) the worn title's TitleRules key. Not in a new save; nil until the switch is first on
	-- for it. Read with AchievementRules.clean and TitleRules.cleanWorn.
	profile: { week: number, all: { [string]: number }, wk: { [string]: number } }?, -- (switch profile, issue 2192)
	-- the Profile card's counters, all time and this week (the leaderboards' UTC week): washes, coins earned, best
	-- stars, Legendary cats, friend washes and the week's time, pets and builds. Not in a new save; nil until the
	-- switch is first on for it. Read with ProfileRules.clean.
	settings: { [string]: any }?, -- (switch saveSettings, issue 2316) the Settings card's values: music, sounds,
	-- lessShake, lessSparkle, hudSize and rareShouts (SettingsRules.KEYS). Only SettingsService writes it, with values
	-- SettingsRules.parse checked. Not in a new save; nil until the player first changes one. Read with
	-- SettingsRules.clean.
	supporter: { spent: number, hidden: boolean }?, -- (switch topSupporters, issue 2351) Robux this player spent in
	-- the game (counted by the server from Roblox's receipts and in-game pass purchases only) and whether they hide
	-- themselves on the Top Supporters board. Not in a new save; nil until the first purchase or hide with the switch
	-- on. Read with SupporterRules.clean.
	thanks: { count: number, day: number, today: number }?, -- (switch thankYouItem, issue 2359) Thank You items
	packs: { string }?, -- (switch looksPacks, issue 2361) the looks packs bought (LooksPackRules keys), kept for good
	-- bought: all time, and how many on UTC day `day` (the daily cap on prompts). Only a granted receipt adds to it.
	-- Not in a new save; nil until the first buy. Read with ThankYouRules.clean.
}

local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)

local SaveSchema = {}

SaveSchema.VERSION = 1

function SaveSchema.template(now: number): Save
	return {
		version = SaveSchema.VERSION,
		createdAt = now,
		lastSeen = now,
		playSeconds = 0,
		coins = 0,
		funnel = {},
		stars = 0,
		residents = {},
		tools = {},
		stations = {},
		builds = {},
		oldRefunds = {},
		index = {},
		indexBonusPaid = false,
		indexClaims = {},
		tutorialStep = 0,
		suds = 0,
		bubbles = {},
		bows = {},
		bow = "Ribbon",
		workers = {},
		pets = {},
		nextPetId = 1,
		crates = {},
		quests = {
			day = 0,
			daily = {},
			progress = {},
			claimed = {},
			week = 0,
			weeklyCrate = false,
		},
		checkin = { days = 0, lastDay = 0, weeks = 0, lucky = 0 },
		eventWashes = {},
		receipts = {},
		starterEndsAt = 0,
		starterOpened = false,
		starterPet = false,
		visits = 0,
		asks = {},
		met = {},
		supplies = {},
		supplyReady = "",
		giftClaimed = false,
		giftFavourite = false,
		freeRewards = { play = false, like = false },
		likeAskedAt = 0,
		likeNoVisit = 0,
		likeNos = 0,
		likeYes = false,
		visiting = true,
		expansionUnlocked = false,
		hotel = { stays = {} },
		jarCoins = 0,
		jarAt = 0,
		bench = {},
		reopens = 0,
		finishCredits = {},
		passes = {},
	}
end

-- Receipts kept so a repeated purchase callback is never granted twice; older ones are long settled.
SaveSchema.RECEIPTS_KEPT = 100

-- What a Grand Reopening would reset: the spa's layout and progress. Everything else is what the player owns for good
-- (pets, crates, the Cat Index, passes, the quest book, the check in card, settings) and is kept. Not at launch; the
-- owner has not decided it, so this list is a draft to change when he does. Two paid things sit in reset fields and
-- need care before this is ever used: Lou is a paid helper (a pass) in `workers`, so the reopen must grant him again
-- from the pass, and a build finished with Robux (Finish now, issue 515) is in `builds`, so it would be lost.
SaveSchema.REOPEN_RESETS = table.freeze({
	"coins",
	"stars",
	"residents",
	"tools",
	"stations",
	"builds",
	"bows",
	"bow",
	"workers",
	"bench",
	"jarCoins",
	"jarAt",
}) :: { string }

-- A Grand Reopening of `save`: the REOPEN_RESETS fields go back to a new save's, a pet beside a worker goes back to
-- the pen (the worker is gone), and the count goes up. Pure; nothing calls it at launch.
function SaveSchema.reopen(save: Save, now: number): Save
	local fresh = SaveSchema.template(now) :: any
	local data = save :: any
	for _, key in SaveSchema.REOPEN_RESETS do
		data[key] = fresh[key]
	end
	data.keptBuilds = nil -- parked builds go with `builds`
	data.readyBuilds = nil -- and so do builds that wait for a tap
	data.jarTips = nil -- and the jar's tips go with `jarCoins`
	for _, pet in save.pets do
		if pet.slot ~= nil and string.sub(pet.slot, 1, 6) ~= "player" then
			pet.slot = nil
		end
	end
	save.reopens += 1
	return save
end

-- How long the starter pack offer lasts from first join (tuning: starter pack, 72 hours).
SaveSchema.STARTER_SECONDS = 72 * 60 * 60

-- Stamps the starter pack's end once, from first join; a save stamped already keeps its end. With `now`, a save from
-- before the pack existed starts its 72 hours at this join instead (Growth-Agent's rule), never earlier than its
-- first join. Returns the end.
function SaveSchema.stampStarter(save: Save, now: number?): number
	if save.starterEndsAt == 0 then
		save.starterEndsAt = math.max(save.createdAt, now or 0) + SaveSchema.STARTER_SECONDS
	end
	return save.starterEndsAt
end

-- The day number at `now` in the player's own time zone (quests.tz, UTC until it is saved), for the quest book and
-- the check in card alike.
function SaveSchema.day(save: Save, now: number): number
	return (now + (save.quests.tz or 0) * 60 * 60) // 86400
end

-- Records `id` as granted; false when it was granted already. Keeps the newest RECEIPTS_KEPT.
function SaveSchema.addReceipt(save: Save, id: string): boolean
	if table.find(save.receipts, id) then
		return false
	end
	table.insert(save.receipts, id)
	while #save.receipts > SaveSchema.RECEIPTS_KEPT do
		table.remove(save.receipts, 1)
	end
	return true
end

-- Steps from each old version to the next. migrate() runs them in order. Example for VERSION 2:
--   [1] = function(data) data.gems = 0 end,
local STEPS: { [number]: (data: { [string]: any }) -> () } = {}

-- Takes whatever the DataStore held and returns a save of the current shape, or nil plus a reason when the save
-- is newer than this server understands (an old server must never load and overwrite a newer save).
function SaveSchema.migrate(raw: unknown, now: number): (Save?, string?)
	if type(raw) ~= "table" then
		return SaveSchema.template(now), nil
	end
	local data = raw :: { [string]: any }
	local version = if type(data.version) == "number" then data.version else 0
	if version > SaveSchema.VERSION then
		return nil, `save version {version} is newer than this server's {SaveSchema.VERSION}`
	end
	for v = version, SaveSchema.VERSION - 1 do
		local step = STEPS[v]
		if step ~= nil then
			step(data)
		end
	end
	-- Missing fields take the template's value, so a save from before a field existed still works. A field of the
	-- wrong kind (a damaged save) takes it too, so code can trust the types above. Keys this server does not know
	-- are left alone: a newer server's fields survive an older server loading and writing the save back.
	-- Number fields must also be finite: NaN or infinity would poison every sum they touch.
	local function fill(into: { [string]: any }, template: { [string]: any })
		for key, value in template do
			local current = into[key]
			local wrongKind = type(current) ~= type(value)
			local badNumber = type(current) == "number"
				and (current ~= current or math.abs(current) == math.huge)
			if current == nil or wrongKind or badNumber then
				into[key] = value
			elseif type(value) == "table" and type((next(value))) == "string" then
				-- a record with fields of its own (quests, checkin): its missing or broken fields are filled too
				fill(current, value)
			end
		end
	end
	fill(data, SaveSchema.template(now) :: any)
	-- (issue 883) the old eight crate pets' names become the new eight's (CrateRules.RENAMED). No VERSION bump: an
	-- older server keeps a pet whose name it does not know as it is, so a save loaded there loses nothing either.
	for _, pet in data.pets do
		if type(pet) == "table" and type(pet.kind) == "string" then
			pet.kind = CrateRules.renamed(pet.kind)
		end
	end
	data.version = SaveSchema.VERSION
	return (data :: any) :: Save, nil
end

return SaveSchema
