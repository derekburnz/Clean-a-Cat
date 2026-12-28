--!strict
-- BuildRules: stations and rooms that take time to build. There is one build slot per kind (SLOTS): the builder
-- kitten builds one station at a time and the building site one room at a time, so a long room never blocks a
-- station and the spa never closes. The server sets every end time (os.time()), so a build also finishes while
-- the player is away. No paid skips. Pure, so tests/specs/BuildRules.spec.luau covers it; BuildService runs it.
-- Prices, times and bonuses are draft tuning from the first session plan; Design-Agent owns them.
--
-- Tubs, the VIP Room and the Garden (switch tubBuilds, issue 515; tuning section 8, "What each build does"): the
-- Second, Third and Fourth Tub (90 coins 15 s, 1,000 coins 30 min, 5,000 coins 4 h, in that order), the VIP Room at
-- 15,000 coins 12 h and the Garden at 6,000 coins 4 h (issue 2400: decor only, so cheaper). One builder: one build at a time. Each built tub adds a bench
-- place (3 to at most 6), takes 1 s off the bench refill (6 to 3) and adds TUB_HAND_BONUS coins to every cat washed by
-- hand (never a worker's); a tub is not a washer. The VIP Room brings special visitors every 5 to 10 minutes
-- of play instead of 8 to 15; the Garden is decor since the tip jar went (issue 2311). While dirtLevels is on too,
-- the Brush Table, Dryer, Bubble Bath and Pawdicure leave the board, stop standing in the plot and stop paying.
-- Every read of an item goes through BuildRules.item(id, isOn), which gives the VIP Room its new price and time.
-- With the switch noVipRoom on (issue 1063, Derek 2026-11-27: "remove the vip room entirely"), the VIP Room is out of
-- the game: not on the board or in the Build window, no special visitor boost, and its door is walled in
-- (StationService). A save that built it keeps it in `stations`, so the switch going off gives it back.
--
-- A finished build is saved as save.stations[id] = true. These ids are the only station keys in the save; the
-- tub and the hand brush are there from the start (CatRules.STARTING_STATIONS) and never saved. A key of a build taken
-- out of the game for good (the Rooftop Sun Deck, issue 2834) may stay in an old save: every read goes through
-- ITEMS, IDS or CatalogueRules.PERKS, so it is ignored, and a running build of one is a stranger (isStranger).

local ArrivalRules = require(script.Parent:WaitForChild("ArrivalRules"))
local BuildLineRules = require(script.Parent:WaitForChild("BuildLineRules"))
local CatalogueRules = require(script.Parent:WaitForChild("CatalogueRules"))
local SpaLayout = require(script.Parent:WaitForChild("SpaLayout"))
local SpaTierRules = require(script.Parent:WaitForChild("SpaTierRules"))
local WashDraft = require(script.Parent:WaitForChild("WashDraft"))

local BuildRules = {}

export type Item = {
	name: string, -- what the board and notices say
	slot: string, -- one of SLOTS
	price: number, -- coins
	seconds: number, -- build time
	requires: string?, -- an id that must be built first
	payBonus: number, -- extra coins every customer's cat pays once this is built
	flag: string?, -- a LiveFlags switch: while it is off the item is not offered (offered)
	alsoFlag: string?, -- a second switch that must be on as well
	hiddenWhen: { string }?, -- while every one of these switches is on, the item is gone (shown)
	windowOnly: boolean?, -- not a row on the builder board: started from the Build window or its own place (boardOffered)
	needs: { string }?, -- (spaTiers) a tier up: every one of these must be built first
	tier: number?, -- (spaTiers) the spa tier this build waits for (SpaTierRules.opensAt), when the switch is on
}

BuildRules.TUBS_FLAG = "tubBuilds"
local DIRT_FLAG = "dirtLevels" -- DirtRules.FLAG: every step is in from the start, so the old stations go
local OLD_STATION = table.freeze({ BuildRules.TUBS_FLAG, DIRT_FLAG })
-- (switch roomsGone, issue 4441) Expeditions took the place of hotel stays, so nobody can book a room and an extra one
-- gave nothing. While both are on, Hotel Rooms 3 and 4 are out of the game and paid back once (oldRefund).
BuildRules.ROOMS_GONE_FLAG = "roomsGone"
local ROOMS_GONE = table.freeze({ BuildRules.ROOMS_GONE_FLAG, "hotelExpeditions" })

-- A WashDraft station as a build item (#267).
local function later(draft: WashDraft.Station): Item
	return table.freeze({
		name = draft.name,
		slot = "station",
		price = draft.price,
		seconds = draft.seconds,
		requires = draft.requires,
		payBonus = draft.payBonus,
		flag = draft.flag,
		hiddenWhen = OLD_STATION,
	}) :: Item
end

-- Every key a save's running builds can have. "station" and "room" each hold a build of their own kind. "extra" is
-- the Second Builder's (switch anyTwoBuilds, issue 4049): a second build of a kind whose own slot is busy. It is read
-- and finished whatever the switch says; a server from before it parks it (saveKeep).
BuildRules.EXTRA = "extra"
BuildRules.ANY_TWO_FLAG = "anyTwoBuilds"
BuildRules.SLOTS = table.freeze({ "station", "room", BuildRules.EXTRA })

local function tub(name: string, price: number, seconds: number, requires: string?): Item
	return table.freeze({
		name = name,
		slot = "station",
		price = price,
		seconds = seconds,
		requires = requires,
		payBonus = 0, -- a tub's coins are TUB_HAND_BONUS, for hand washes only (handBonus)
		flag = BuildRules.TUBS_FLAG,
		alsoFlag = DIRT_FLAG,
	}) :: Item
end

-- A Build catalogue item (CatalogueRules): window only, behind buildCatalogue (and its own switch `also`, if any);
-- its perks are not coins a cat.
local function catalogue(
	name: string,
	slot: string,
	price: number,
	seconds: number,
	requires: string?,
	also: string?
): Item
	return table.freeze({
		name = name,
		slot = slot,
		price = price,
		seconds = seconds,
		requires = requires,
		payBonus = 0,
		flag = CatalogueRules.FLAG,
		alsoFlag = also,
		windowOnly = true,
	}) :: Item
end

-- A spa tier up (switch spaTiers, issue 1989; SpaTierRules has the rule and Derek's words): one build that needs a
-- list of builds, started from the Build window. It needs buildLines too, as the tiers are sections of its lines.
local function tierUp(up: SpaTierRules.Tier): Item
	return table.freeze({
		name = up.name,
		slot = "room",
		price = up.price,
		seconds = up.seconds,
		payBonus = 0,
		flag = SpaTierRules.FLAG,
		alsoFlag = BuildLineRules.FLAG,
		windowOnly = true,
		needs = up.needs,
	}) :: Item
end

BuildRules.ITEMS = table.freeze({
	SpaTier2 = tierUp(SpaTierRules.TIERS[1]),
	SpaTier3 = tierUp(SpaTierRules.TIERS[2]),
	BrushTable = table.freeze({
		name = "Brush Table",
		slot = "station",
		price = 40,
		seconds = 10,
		payBonus = 2,
		hiddenWhen = OLD_STATION,
	}) :: Item,
	Dryer = table.freeze({
		name = "Blow Dryer",
		slot = "station",
		price = 75,
		seconds = 60,
		requires = "BrushTable",
		payBonus = 5,
		hiddenWhen = OLD_STATION,
	}) :: Item,
	BubbleBath = later(WashDraft.BUBBLE_BATH),
	Pawdicure = later(WashDraft.PAWDICURE),
	VipRoom = table.freeze({
		name = "VIP Room",
		slot = "room",
		price = 100,
		seconds = 8 * 3600,
		requires = "Dryer",
		payBonus = 0,
		hiddenWhen = table.freeze({ "noVipRoom" }), -- issue 1063: out of the game, paid back once (oldRefund)
	}) :: Item,
	SecondTub = tub("Second Tub", 60, 15), -- 60 coins, about cat 5 (Design, #660); must stay 15 s or less: Finish now hides under 15 s left (issue 531)
	ThirdTub = tub("Third Tub", 1000, 30 * 60, "SecondTub"),
	FourthTub = tub("Fourth Tub", 5000, 4 * 3600, "ThirdTub"),
	-- (issue 2400) decor only since the tip jar went (issue 2311), so it costs less than any build with an effect in
	-- its band: 6,000 coins and 4 h (was 25,000 and 24 h). A save that built it keeps it.
	Garden = table.freeze({
		name = "Garden",
		slot = "room",
		price = 6000,
		seconds = 4 * 3600,
		payBonus = 0,
		flag = BuildRules.TUBS_FLAG,
		alsoFlag = DIRT_FLAG, -- the new board comes whole, so it never has more rows than MAX_ROWS
	}) :: Item,
	-- The Cat Hotel (switch catHotel with expansionDoor, issue 1049; HotelRules): opening it at the back door, then
	-- rooms 3 and 4. Timed builds like the rest (Derek, 2026-11-27: "Make it take construction time also like other
	-- builds"); started from the back door's prompt, the hotel or the Build window, never a board row.
	CatHotel = table.freeze({
		name = "Cat Hotel",
		slot = "room",
		price = 1500, -- hotel.unlock
		seconds = 20 * 60,
		payBonus = 0,
		flag = "catHotel",
		alsoFlag = "expansionDoor",
		windowOnly = true,
	}) :: Item,
	HotelRoom3 = table.freeze({
		name = "Hotel Room 3",
		slot = "room",
		price = 3000,
		seconds = 30 * 60,
		requires = "CatHotel",
		payBonus = 0,
		flag = "catHotel",
		alsoFlag = "expansionDoor",
		windowOnly = true,
		hiddenWhen = ROOMS_GONE,
	}) :: Item,
	HotelRoom4 = table.freeze({
		name = "Hotel Room 4",
		slot = "room",
		price = 8000,
		seconds = 3600,
		requires = "HotelRoom3",
		payBonus = 0,
		flag = "catHotel",
		alsoFlag = "expansionDoor",
		windowOnly = true,
		hiddenWhen = ROOMS_GONE,
	}) :: Item,
	-- The Build catalogue (switch buildCatalogue, claim issue 1374; CatalogueRules holds what each one adds and where
	-- its model stands): started from the Build window, never a board row. The Front Garden takes the room slot,
	-- the Counter tiers and the decor the station slot.
	FrontGarden = catalogue("Front Garden", "room", 2500, 3600),
	Counter1 = catalogue("Wood Counter", "station", 300, 5 * 60),
	Counter2 = catalogue("Painted Counter", "station", 1500, 30 * 60, "Counter1"),
	Counter3 = catalogue("Marble Counter", "station", 6000, 3 * 3600, "Counter2"),
	Counter4 = catalogue("Gold Marble Counter", "station", 20000, 12 * 3600, "Counter3"),
	PottedPlants = catalogue("Potted Plants", "station", 150, 2 * 60),
	BubbleWallpaper = catalogue("Bubble Wallpaper", "station", 600, 15 * 60),
	-- Growth on #1369 (Derek 2026-11-30: "go with all suggestions"): one 8 h build a new player can buy in their
	-- first 45 minutes, for a reason to come back tomorrow
	FishTank = catalogue("Fish Tank", "station", 800, 8 * 3600),
	Chandelier = catalogue("Chandelier", "station", 7500, 4 * 3600),
	RugSet = catalogue("Rug Set", "station", 400, 10 * 60),
	-- the Spa Sign over the door (switch doorSign): rarer customers, CatalogueRules.rarer
	SpaSign1 = catalogue("Wood Spa Sign", "station", 800, 10 * 60, nil, "doorSign"),
	SpaSign2 = catalogue("Neon Spa Sign", "station", 4000, 2 * 3600, "SpaSign1", "doorSign"),
	SpaSign3 = catalogue("Gold Spa Sign", "station", 15000, 8 * 3600, "SpaSign2", "doorSign"),
	-- the Rinser on each tub (switch rinser): the hand rinse goes faster, CatalogueRules.speed
	-- the Warm Towel Rack (switch towelRack) and the Grooming Room (switch groomingRoom): a wet cat's tips, a rare
	-- cat's coins
	TowelRack = catalogue("Warm Towel Rack", "station", 1800, 45 * 60, nil, "towelRack"),
	GroomingRoom = catalogue("Grooming Room", "room", 12000, 8 * 3600, nil, "groomingRoom"),
	-- the Cat Cafe Corner (switch cafeCorner): customers come sooner and wait longer
	CafeCorner = catalogue("Cat Cafe Corner", "room", 9000, 6 * 3600, nil, "cafeCorner"),
	-- the seats outside, left of the entrance (switch waitSeats, issues 1867 and 1864; Design-Agent's numbers on 1864):
	-- owners sit there while their cat is washed (WaitAreaRules), and the second and third add tips
	WaitSeats1 = catalogue("Waiting Chairs", "station", 200, 45, nil, "waitSeats"),
	WaitSeats2 = catalogue("Waiting Bench", "station", 1200, 5 * 60, "WaitSeats1", "waitSeats"),
	WaitSeats3 = catalogue("Covered Bench", "station", 5000, 3600, "WaitSeats2", "waitSeats"),
	-- the tub look (switch tubLook, issues 1864 and 1890; Design-Agent's Tub look line): the tubs start tin, and each
	-- step is a better material that pays more coins for every wash, at every tub (CatalogueRules pay)
	TubLook1 = catalogue("Wood Tubs", "station", 800, 45, nil, "tubLook"),
	TubLook2 = catalogue("Porcelain Tubs", "station", 4000, 5 * 60, "TubLook1", "tubLook"),
	TubLook3 = catalogue("Marble Tubs", "station", 12000, 3600, "TubLook2", "tubLook"),
	TubLook4 = catalogue("Gold Tubs", "station", 40000, 6 * 3600, "TubLook3", "tubLook"),
	Rinser1 = catalogue("Hand Jug", "station", 200, 10, nil, "rinser"),
	Rinser2 = catalogue("Hose", "station", 900, 5 * 60, "Rinser1", "rinser"),
	Rinser3 = catalogue("Rain Shower", "station", 3000, 30 * 60, "Rinser2", "rinser"),
	Rinser4 = catalogue("Spa Jets", "station", 9000, 2 * 3600, "Rinser3", "rinser"),
}) :: { [string]: Item }

-- The VIP Room while tubBuilds is on (tuning build.VipRoom): its own price and time, and nothing to build first.
local VIP_TUNED: Item = table.freeze({
	name = "VIP Room",
	slot = "room",
	price = 15000,
	seconds = 12 * 3600,
	requires = nil,
	payBonus = 0,
}) :: Item

-- The Garden while buildCatalogue is on: once 20 h, not 24 (Growth on #1369). Since issue 2400 the Garden is 4 h
-- either way, so this is the same as its ITEMS entry and stays only so the switch keeps one read path.
local GARDEN_SHORT: Item = table.freeze({
	name = "Garden",
	slot = "room",
	price = 6000,
	seconds = 4 * 3600,
	payBonus = 0,
	flag = BuildRules.TUBS_FLAG,
	alsoFlag = DIRT_FLAG,
}) :: Item

-- (switch bigSteps, issue 1594; tuning section 17) the builds whose bonus grew cost more to match; each is its
-- ITEMS entry with another price (and the first Rinser's and the Fish Tank's time kept). BuildRules.item gives these
-- with the switch on, so a flip brings the old prices back.
local function priced(id: string, price: number): Item
	local item = table.clone(BuildRules.ITEMS[id])
	item.price = price
	return table.freeze(item) :: Item
end
local BIG_ITEMS = (
	table.freeze({
		Counter1 = priced("Counter1", 600),
		Counter2 = priced("Counter2", 3000),
		Counter3 = priced("Counter3", 12000),
		Counter4 = priced("Counter4", 40000),
		PottedPlants = priced("PottedPlants", 400),
		BubbleWallpaper = priced("BubbleWallpaper", 1500),
		FishTank = priced("FishTank", 1600),
		Chandelier = priced("Chandelier", 15000),
		SpaSign1 = priced("SpaSign1", 1200),
		SpaSign2 = priced("SpaSign2", 6000),
		SpaSign3 = priced("SpaSign3", 22000),
		Rinser1 = priced("Rinser1", 300),
		Rinser2 = priced("Rinser2", 1200),
		Rinser3 = priced("Rinser3", 4000),
		Rinser4 = priced("Rinser4", 12000),
	}) :: any
) :: { [string]: Item }

-- board order; every id is a key of ITEMS
BuildRules.IDS = table.freeze({
	"SpaTier2", -- (spaTiers) the tier ups lead the Build window
	"SpaTier3",
	"SecondTub",
	"ThirdTub",
	"FourthTub",
	"BrushTable",
	"Dryer",
	"BubbleBath",
	"Pawdicure",
	"VipRoom",
	"Garden",
	"CatHotel",
	"HotelRoom3",
	"HotelRoom4",
	"FrontGarden",
	"Counter1",
	"Counter2",
	"Counter3",
	"Counter4",
	"WaitSeats1",
	"WaitSeats2",
	"WaitSeats3",
	"PottedPlants",
	"BubbleWallpaper",
	"FishTank",
	"Chandelier",
	"RugSet",
	"SpaSign1",
	"SpaSign2",
	"SpaSign3",
	"TubLook1",
	"TubLook2",
	"TubLook3",
	"TubLook4",
	"Rinser1",
	"Rinser2",
	"Rinser3",
	"Rinser4",
	"TowelRack",
	"GroomingRoom",
	"CafeCorner",
})
BuildRules.TUBS = table.freeze({ "SecondTub", "ThirdTub", "FourthTub" })
-- Rows the builder board can give their own key (BoardProp.rowKeys, issue 574), the bell's included: the offered
-- items plus the bell stay within it under every switch (tests/specs/BuildRules.spec.luau).
BuildRules.MAX_ROWS = 6
BuildRules.TUB_HAND_BONUS = 2 -- build.tub.effect: coins on every cat washed by hand, per built tub
BuildRules.BENCH_START = 3 -- bench.size before any tub
BuildRules.BENCH_MAX = 6
BuildRules.REFILL_START = 6 -- bench.refillSeconds before any tub
BuildRules.LONG_SECONDS = 3600 -- a build this long or longer logs long_build_started
BuildRules.PROMPT_REACH = 10 -- studs; the board's prompts show within this distance
BuildRules.SERVER_REACH = 16 -- studs; the server's distance check, with room for lag
-- (issue 751) With this switch on the HUD's Build window starts builds and buys tools and bows from anywhere: only the
-- distance to the board is not checked for those (RequestBuild, RequestBuyTool, RequestBuyBow); Finish now still is.
BuildRules.WINDOW_FLAG = "buildWindow"

export type Build = { item: string, endsAt: number }

export type State = {
	coins: number,
	stations: { [string]: boolean },
	builds: { [string]: Build },
}

-- The save's running builds that are well formed: a known slot holding a known item of that slot, with a real
-- end time. A save edited by an old or broken server can hold anything.
function BuildRules.cleanBuilds(raw: unknown): { [string]: Build }
	local out: { [string]: Build } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, slot in BuildRules.SLOTS do
		local entry = (raw :: { [string]: unknown })[slot]
		if type(entry) == "table" then
			local e = entry :: { [string]: unknown }
			local item = e.item
			local endsAt = e.endsAt
			if
				type(item) == "string"
				and BuildRules.ITEMS[item]
				and (slot == BuildRules.EXTRA or BuildRules.ITEMS[item].slot == slot)
				and type(endsAt) == "number"
				and endsAt == endsAt
				and endsAt < math.huge
			then
				out[slot] = { item = item, endsAt = endsAt }
			end
		end
	end
	return out
end

-- (switch saveKeep, issue 1469) Is `raw`, found in the save's builds under `slot`, a well formed running build that
-- this server does not know: an item or a slot a newer server has and this one has not? cleanBuilds leaves it out;
-- BuildService parks it (SaveKeep) instead of losing it. A known item in the wrong slot is broken, not a stranger.
function BuildRules.isStranger(slot: string, raw: unknown): boolean
	if type(raw) ~= "table" then
		return false
	end
	local e = raw :: { [string]: unknown }
	local item = e.item
	local endsAt = e.endsAt
	if
		type(item) ~= "string"
		or type(endsAt) ~= "number"
		or endsAt ~= endsAt
		or endsAt >= math.huge
	then
		return false
	end
	return BuildRules.ITEMS[item] == nil or table.find(BuildRules.SLOTS, slot) == nil
end

type IsOn = (flag: string) -> boolean

-- Item `id` as the switches `isOn` make it (the VIP Room's price and time under tubBuilds, the Garden's 20 h under
-- buildCatalogue), or nil.
-- (switch hotelQuick, issue 4188; Derek 2026-12-23: "lower the cat hotel upgrade to 10 seconds it unlocks a fun part
-- of the game that gets players to stay") with it on the Cat Hotel builds in HOTEL_QUICK_SECONDS, not 20 minutes. Its
-- price stays, and so do the times of Hotel Room 3 and 4: the hotel opens with rooms 1 and 2, so they do not hold it.
-- Under FinishRules.HIDE_UNDER, so the build never shows a Finish now price.
BuildRules.HOTEL_QUICK_FLAG = "hotelQuick"
BuildRules.HOTEL_QUICK_ID = "CatHotel"
BuildRules.HOTEL_QUICK_SECONDS = 10

-- (switch spaQuick, issue 4289; Derek 2026-12-24: "make spa level 2 30 seconds") with it on the Spa Level 2 build takes
-- SPA_QUICK_SECONDS, not 5 minutes. Its price, the pieces it needs and Spa Level 3 stay.
BuildRules.SPA_QUICK_FLAG = "spaQuick"
BuildRules.SPA_QUICK_ID = "SpaTier2"
BuildRules.SPA_QUICK_SECONDS = 30

-- The builds a switch of their own makes quick: item id to that switch and the build time it gives.
type Quick = { flag: string, seconds: number }
local QUICK: { [string]: Quick } = table.freeze({
	[BuildRules.HOTEL_QUICK_ID] = table.freeze({
		flag = BuildRules.HOTEL_QUICK_FLAG,
		seconds = BuildRules.HOTEL_QUICK_SECONDS,
	}),
	[BuildRules.SPA_QUICK_ID] = table.freeze({
		flag = BuildRules.SPA_QUICK_FLAG,
		seconds = BuildRules.SPA_QUICK_SECONDS,
	}),
}) :: any

-- (switch spaEarly, issue 4765) Spa Level 2 costs 250 coins and needs the Second Tub alone (SpaTierRules.EARLY), and the
-- Cat Hotel, the next thing it opens, costs HOTEL_EARLY_PRICE, not 1,500: about 3 washes away, not about 30.
BuildRules.HOTEL_EARLY_PRICE = 400
local EARLY_ITEMS = (
	table.freeze({
		SpaTier2 = tierUp(SpaTierRules.EARLY),
		CatHotel = priced("CatHotel", BuildRules.HOTEL_EARLY_PRICE),
	}) :: any
) :: { [string]: Item }

-- One frozen copy of each, made the first time it is asked for.
local quickItems: { [Item]: Item } = {}
local function quickItem(base: Item, seconds: number): Item
	local made = quickItems[base]
	if made == nil then
		local copy = table.clone(base)
		copy.seconds = seconds
		made = table.freeze(copy) :: Item
		quickItems[base] = made
	end
	return made
end

local function tuned(id: string, isOn: IsOn?): Item?
	local base = BuildRules.ITEMS[id]
	if base == nil then
		return nil
	end
	local early = EARLY_ITEMS[id]
	if early and isOn and isOn(SpaTierRules.EARLY_FLAG) then
		base = early
	end
	local quick = QUICK[id]
	if quick and isOn and isOn(quick.flag) then
		return quickItem(base, quick.seconds)
	end
	if id == "VipRoom" and isOn and isOn(BuildRules.TUBS_FLAG) then
		return VIP_TUNED
	end
	if id == "Garden" and isOn and isOn(CatalogueRules.FLAG) then
		return GARDEN_SHORT
	end
	if isOn and isOn(CatalogueRules.BIG_FLAG) then
		return BIG_ITEMS[id] or base
	end
	return base
end

-- (switch buildLines, issue 1864) an item as its line makes it: the time held to its step's most and what it needs
-- first (BuildLineRules). One frozen copy for each item and need, made the first time it is asked for.
-- (switch spaTiers, issue 1989) with it on, a row opens with the spa's tier and not behind another line's build, the
-- item carries the tier it waits for, and a tier up keeps of its needs only the builds that are in the game.
local lined: { [Item]: { [string]: Item } } = {}
local function onLine(id: string, item: Item, isOn: IsOn): Item
	local function inGame(other: string): boolean
		return BuildRules.shown(other, isOn)
	end
	local tiers = isOn(SpaTierRules.FLAG)
	local seconds = BuildLineRules.seconds(id, item.seconds, isOn(BuildLineRules.QUICK_FLAG))
	local early = isOn(BuildLineRules.EARLY_FLAG)
	local requires = BuildLineRules.requires(id, item.requires, inGame, tiers, early)
	local tier: number? = nil
	local needs: { string }? = item.needs
	local needsKey = ""
	if tiers then
		local opensAt = SpaTierRules.opensAt(id)
		tier = if opensAt > SpaTierRules.FIRST then opensAt else nil
		local up = SpaTierRules.up(id)
		if up then
			-- every need in the game, built or not: canStart reads the save
			local kept = SpaTierRules.missing(SpaTierRules.now(up, isOn), {}, inGame)
			needs = kept
			needsKey = table.concat(kept, ",")
			-- a tier up needs the one before it
			local before = SpaTierRules.next(up.tier - 2)
			requires = if before and inGame(before.id) then before.id else nil
		end
	end
	if
		seconds == item.seconds
		and requires == item.requires
		and tier == item.tier
		and needs == item.needs
	then
		return item
	end
	local byNeed = lined[item]
	if byNeed == nil then
		byNeed = {}
		lined[item] = byNeed
	end
	local key = `{requires or ""}|{tier or 0}|{needsKey}|{seconds}`
	local made = byNeed[key]
	if made == nil then
		local copy = table.clone(item)
		copy.seconds = seconds
		copy.requires = requires
		copy.tier = tier
		copy.needs = if needs then table.freeze(table.clone(needs)) else nil
		made = table.freeze(copy) :: Item
		byNeed[key] = made
	end
	return made
end

-- (switch spaTiersFree, issue 3420) a tier up as it is with no price: one frozen copy of each, made the first time.
local freeTier: { [Item]: Item } = {}
local function withoutPrice(item: Item): Item
	local made = freeTier[item]
	if made == nil then
		local copy = table.clone(item)
		copy.price = 0
		made = table.freeze(copy) :: Item
		freeTier[item] = made
	end
	return made
end

-- (switch tubNow, issue 3729, Derek 2026-12-21: "make these type of tub upgrades no timer and remove the timer bar")
-- A tub look step (Wood, Porcelain, Marble, Gold Tubs) is bought, not built: no time, built on purchase, and it neither
-- waits for nor holds the builder.
BuildRules.NOW_FLAG = "tubNow"

-- (switch buildInstant, issue 4733, Derek 2026-12-27: "make it show the build finish scene right away after buying a
-- build ... make everything purchased instant") every build is bought, not built: it stands finished the moment it is
-- paid for, and no builder or building area is drawn anywhere. It covers tubNow's tub looks too.
BuildRules.ALL_NOW_FLAG = "buildInstant"

function BuildRules.allNow(isOn: IsOn?): boolean
	return isOn ~= nil and isOn(BuildRules.ALL_NOW_FLAG)
end

function BuildRules.instant(id: string, isOn: IsOn?): boolean
	local base = BuildRules.ITEMS[id]
	if base == nil or isOn == nil then
		return false
	end
	return BuildRules.allNow(isOn) or (base.alsoFlag == "tubLook" and isOn(BuildRules.NOW_FLAG))
end

-- (tubNow) an item as it is with no time: one frozen copy of each, made the first time.
local noTime: { [Item]: Item } = {}
local function withoutTime(item: Item): Item
	local made = noTime[item]
	if made == nil then
		local copy = table.clone(item)
		copy.seconds = 0
		made = table.freeze(copy) :: Item
		noTime[item] = made
	end
	return made
end

function BuildRules.item(id: string, isOn: IsOn?): Item?
	local item = tuned(id, isOn)
	if item and isOn and isOn(BuildLineRules.FLAG) then
		item = onLine(id, item, isOn)
	end
	if item and isOn and isOn(SpaTierRules.FREE_FLAG) and SpaTierRules.up(id) then
		item = withoutPrice(item)
	end
	if item and BuildRules.instant(id, isOn) then
		return withoutTime(item)
	end
	return item
end

-- (tubNow, buildInstant) Running builds of instant items end now: each counts as built, so one started before the
-- switch went on is not waited for. Gives the ids it ended.
function BuildRules.endInstant(state: State, isOn: IsOn): { string }
	local ended: { string } = {}
	for _, slot in BuildRules.SLOTS do
		local build = state.builds[slot]
		if build and BuildRules.instant(build.item, isOn) then
			state.stations[build.item] = true
			state.builds[slot] = nil
			table.insert(ended, build.item)
		end
	end
	return ended
end

-- (hotelQuick, spaQuick) A quick build (QUICK) started with the old time ends at most its quick seconds after `now`, so
-- one that was running when its switch went on does not keep the long wait. Only ever moves an end time sooner. True
-- when it moved one.
function BuildRules.shortenQuick(state: State, now: number, isOn: IsOn): boolean
	local moved = false
	for _, slot in BuildRules.SLOTS do
		local build = state.builds[slot]
		local quick = if build then QUICK[build.item] else nil
		if build and quick and isOn(quick.flag) then
			local latest = now + quick.seconds
			if build.endsAt > latest then
				state.builds[slot] = { item = build.item, endsAt = latest }
				moved = true
			end
		end
	end
	return moved
end

-- Whether item `id` is in the game under the switches `isOn`: its own switches on and not hidden by others.
function BuildRules.shown(id: string, isOn: IsOn): boolean
	local item = BuildRules.ITEMS[id]
	if item == nil then
		return false
	end
	if
		(item.flag ~= nil and not isOn(item.flag))
		or (item.alsoFlag ~= nil and not isOn(item.alsoFlag))
	then
		return false
	end
	-- (spaTiers) a tier up is in the game only while its section's tub is (its first need): the tiers are sections of
	-- the tub game's lines, and with no tub to build there is no section to finish
	local needs = item.needs
	if needs then
		return needs[1] ~= nil and BuildRules.shown(needs[1], isOn)
	end
	local hidden = item.hiddenWhen
	if hidden then
		for _, flag in hidden do
			if not isOn(flag) then
				return true
			end
		end
		return false
	end
	return true
end

-- Whether switches have taken item `id` out of the game: it has hiddenWhen switches and all of them are on.
local function takenOut(id: string, isOn: IsOn): boolean
	local hidden = BuildRules.ITEMS[id] and BuildRules.ITEMS[id].hiddenWhen
	if hidden == nil then
		return false
	end
	for _, flag in hidden do
		if not isOn(flag) then
			return false
		end
	end
	return true
end

-- (roomsGone, issue 4441) Whether Hotel Rooms 3 and 4 are out of the game: the switch on while expeditions run.
function BuildRules.roomsGone(isOn: IsOn): boolean
	return takenOut("HotelRoom3", isOn)
end

-- Running builds of items switches have taken out of the game (the VIP Room's 12 hours under noVipRoom, issue 1063)
-- end now: each counts as built, so oldRefund pays it back, and the builder is free at once instead of held by a
-- build nobody can see. Gives the ids it ended.
function BuildRules.endTakenOut(state: State, isOn: IsOn): { string }
	local ended: { string } = {}
	for _, slot in BuildRules.SLOTS do
		local build = state.builds[slot]
		if build and takenOut(build.item, isOn) then
			state.stations[build.item] = true
			state.builds[slot] = nil
			table.insert(ended, build.item)
		end
	end
	return ended
end

BuildRules.REFUND_LOW_FLAG = "oldRefundLow" -- (issue 2971) refund the lower of the untuned and the tuned price

-- Coins owed back for builds a save paid for that switches have since taken out of the game (every hiddenWhen switch
-- on: the Brush
-- Table, Dryer, Bubble Bath and Pawdicure once tubBuilds and dirtLevels are both on; Review-QA on PR 581; the VIP Room
-- under noVipRoom, issue 1063): each one
-- built and not refunded before pays back its board price, once. Gives the coins and the ids to mark refunded. The
-- station stays in `stations`, so turning a switch back off gives it back as it was. Pure.
function BuildRules.oldRefund(
	stations: { [string]: boolean },
	refunded: { [string]: boolean },
	isOn: IsOn
): (number, { string })
	local coins = 0
	local ids: { string } = {}
	for _, id in BuildRules.IDS do
		local item = BuildRules.ITEMS[id]
		local hidden = item.hiddenWhen
		if hidden == nil or stations[id] ~= true or refunded[id] == true then
			continue
		end
		-- only taken out by its hiddenWhen switches, all on: an item whose own switch is off is not refunded
		local out = true
		for _, flag in hidden do
			if not isOn(flag) then
				out = false
				break
			end
		end
		if out then
			-- its price as the switches made it (a VIP Room bought under tubBuilds cost 15000). (switch oldRefundLow,
			-- issue 2971) the lower of that and its untuned price: the save does not say which it paid, and a VIP Room
			-- built for 100 before tubBuilds must not pay back 15000 under noVipRoom
			local price = (BuildRules.item(id, isOn) :: Item).price
			coins += if isOn(BuildRules.REFUND_LOW_FLAG) then math.min(item.price, price) else price
			table.insert(ids, id)
		end
	end
	return coins, ids
end

-- The running build of item `id` and the slot that holds it: its own slot, or the Second Builder's (EXTRA).
function BuildRules.buildOf(builds: { [string]: Build }, id: string): (Build?, string?)
	for _, slot in BuildRules.SLOTS do
		local build = builds[slot]
		if build and build.item == id then
			return build, slot
		end
	end
	return nil, nil
end

-- How many builds run.
function BuildRules.count(builds: { [string]: Build }): number
	local n = 0
	for _, slot in BuildRules.SLOTS do
		if builds[slot] then
			n += 1
		end
	end
	return n
end

-- The running build that holds back a new build of slot kind `slot`, or nil when a builder is free for it.
-- One builder (under tubBuilds): any running build. Two builders (the Second Builder pass): the build in its own
-- slot, and with anyTwoBuilds (issue 4049) only once two builds run, since the second builder takes a build of any
-- kind (it runs in EXTRA). Never more than two builds with the pass.
function BuildRules.blocker(
	builds: { [string]: Build },
	slot: string,
	isOn: IsOn?,
	builders: number?
): Build?
	local own = builds[slot]
	local first: Build? = nil
	local count = 0
	for _, each in BuildRules.SLOTS do
		local build = builds[each]
		if build then
			count += 1
			first = first or build
		end
	end
	if (builders or 1) < 2 then
		return own or (if isOn and isOn(BuildRules.TUBS_FLAG) then first else nil)
	end
	if count >= 2 then
		return own or first
	end
	if
		own ~= nil
		and isOn
		and isOn(BuildRules.ANY_TWO_FLAG)
		and builds[BuildRules.EXTRA] == nil
	then
		return nil
	end
	return own
end

-- Can `state` start building `id`? False plus a short reason the player can read. Under tubBuilds (with `isOn`)
-- there is one builder, so one build at a time whatever its slot; with `builders` 2 (the Second Builder pass, issue
-- 518) each slot builds on its own again, so a room and a station (a tub) can build at once, and with anyTwoBuilds
-- (issue 4049) any two builds can (`blocker`).
function BuildRules.canStart(
	state: State,
	id: string,
	isOn: IsOn?,
	builders: number?
): (boolean, string?)
	local item = BuildRules.item(id, isOn)
	if item == nil then
		return false, "Unknown build"
	end
	if state.stations[id] then
		return false, `{item.name} is already built`
	end
	-- a build that already runs is never started a second time (anyTwoBuilds: its own slot busy no longer says so)
	local running = BuildRules.buildOf(state.builds, id)
	-- (tubNow, buildInstant) an instant build takes no builder, so another running build does not hold it back; its
	-- own running build was paid for already and is never sold twice
	if running == nil and not BuildRules.instant(id, isOn) then
		running = BuildRules.blocker(state.builds, item.slot, isOn, builders)
	end
	if running ~= nil then
		local busy = BuildRules.ITEMS[running.item]
		return false, `Wait for the {if busy then busy.name else "build"} to finish`
	end
	local before = item.requires
	if before and not state.stations[before] then
		local first = BuildRules.ITEMS[before]
		return false, `Build the {if first then first.name else before} first`
	end
	-- (spaTiers) a tier up waits for every build of its list, and a later section's build for the spa's tier
	local needs: { string } = item.needs or {}
	for _, need in needs do
		if not state.stations[need] then
			local first = BuildRules.ITEMS[need]
			return false, `Build the {if first then first.name else need} first`
		end
	end
	local tier = item.tier
	if tier and SpaTierRules.tier(state.stations) < tier then
		return false, `Reach Spa Tier {tier} first`
	end
	if not (state.coins >= item.price) then
		return false, `Needs {item.price} coins`
	end
	return true, nil
end

-- Whether `id` may be built at once for a spa with `stations`, coins and running builds aside: not built yet, and what
-- canStart asks before it in place. (decorAny, issue 4522) `anyOrder` true leaves that last part out.
function BuildRules.canGive(
	stations: { [string]: boolean },
	id: string,
	isOn: IsOn?,
	anyOrder: boolean?
): boolean
	if anyOrder then
		return BuildRules.item(id, isOn) ~= nil and stations[id] ~= true
	end
	local free: State = { coins = math.huge, stations = stations, builds = {} }
	return (BuildRules.canStart(free, id, isOn, 2))
end

-- Starts `id` at `now` when canStart allows it: takes the price and sets the slot's end time. Returns the
-- coins spent (0 when refused).
function BuildRules.start(
	state: State,
	id: string,
	now: number,
	isOn: IsOn?,
	builders: number?
): number
	if not BuildRules.canStart(state, id, isOn, builders) then
		return 0
	end
	local item = BuildRules.item(id, isOn) :: Item
	state.coins -= item.price
	if BuildRules.instant(id, isOn) then
		-- (tubNow, buildInstant) built on purchase: the slot stays as it is, so a build running there goes on
		state.stations[id] = true
	else
		-- (anyTwoBuilds) its own slot busy: canStart allowed it, so it is the Second Builder's build
		local slot = if state.builds[item.slot] == nil then item.slot else BuildRules.EXTRA
		state.builds[slot] = { item = id, endsAt = now + item.seconds }
	end
	return item.price
end

-- Finishes every build whose end time has passed at `now` and returns their ids. Coming back late loses nothing.
function BuildRules.finish(state: State, now: number): { string }
	local done: { string } = {}
	for _, slot in BuildRules.SLOTS do
		local build = state.builds[slot]
		if build and now >= build.endsAt then
			state.stations[build.item] = true
			state.builds[slot] = nil
			table.insert(done, build.item)
		end
	end
	return done
end

-- True when a long build (LONG_SECONDS or more) was still running at time `at`. Read on join with `at` the save's
-- lastSeen, before finish, it says whether one was running when the player left (returned_day_2).
function BuildRules.longRunningAt(state: State, at: number, isOn: IsOn?): boolean
	for _, slot in BuildRules.SLOTS do
		local build = state.builds[slot]
		local item = if build then BuildRules.item(build.item, isOn) else nil
		if build and item and item.seconds >= BuildRules.LONG_SECONDS and build.endsAt > at then
			return true
		end
	end
	return false
end

-- Every switch an item's showing depends on (flag, alsoFlag, hiddenWhen), once each, for the redraws.
function BuildRules.itemFlags(): { string }
	local out: { string } = {}
	local function add(flag: string?)
		if flag and not table.find(out, flag) then
			table.insert(out, flag)
		end
	end
	for _, id in BuildRules.IDS do
		local item = BuildRules.ITEMS[id]
		add(item.flag)
		add(item.alsoFlag)
		local hidden: { string } = item.hiddenWhen or {}
		for _, flag in hidden do
			add(flag)
		end
	end
	return out
end

-- (switch hotelWing, issue 1987; Design-Agent 2026-12-07: "Park the Garden row on plots that have the wing, and
-- saves that already built it keep both perks") The hotel wing covers the side yard on the big and walk-in plots,
-- so there the Garden is parked as buildLines' loose builds are: not offered, and a save that built it keeps its
-- bonus (`shown` still counts it). `roomy` is SpaLayout.big() when nil.
BuildRules.WING_FLAG = "hotelWing"

function BuildRules.wingParks(id: string, isOn: IsOn, roomy: boolean?): boolean
	if id ~= "Garden" or not isOn(BuildRules.WING_FLAG) then
		return false
	end
	return if roomy == nil then SpaLayout.big() else roomy
end

-- The ids the board shows and the server takes: IDS less those the switches `isOn` leave out (shown). `roomy` is
-- SpaLayout.big() when nil (wingParks).
function BuildRules.offered(isOn: IsOn, roomy: boolean?): { string }
	local out: { string } = {}
	local lines = isOn(BuildLineRules.FLAG) or isOn(BuildLineRules.PARK_FLAG)
	for _, id in BuildRules.IDS do
		-- (buildLines, buildPark) a parked build is not offered; `shown` still counts one a save built
		if
			BuildRules.shown(id, isOn)
			and not (lines and BuildLineRules.parked(id))
			and not BuildRules.wingParks(id, isOn, roomy)
		then
			table.insert(out, id)
		end
	end
	return out
end

-- The rows the builder board shows: offered less the items that are never a board row (windowOnly).
function BuildRules.boardOffered(isOn: IsOn): { string }
	local out: { string } = {}
	for _, id in BuildRules.offered(isOn) do
		if not BuildRules.ITEMS[id].windowOnly then
			table.insert(out, id)
		end
	end
	return out
end

-- Extra coins a customer's cat pays for the stations built. A station whose switch is off pays nothing, so the off
-- switch takes its bonus away too (Review-QA on #269).
function BuildRules.payBonus(
	stations: { [string]: boolean },
	isOn: (flag: string) -> boolean
): number
	local bonus = 0
	for id, item in BuildRules.ITEMS do
		if stations[id] and BuildRules.shown(id, isOn) then
			bonus += item.payBonus
		end
	end
	return bonus
end

-- How many tubs are built and in the game now (switch tubBuilds).
function BuildRules.tubsBuilt(stations: { [string]: boolean }, isOn: IsOn): number
	local count = 0
	for _, id in BuildRules.TUBS do
		if stations[id] and BuildRules.shown(id, isOn) then
			count += 1
		end
	end
	return count
end

-- Extra coins on a cat washed by hand for the tubs built, added after rounding with the bow and the tip.
function BuildRules.handBonus(stations: { [string]: boolean }, isOn: IsOn): number
	return BuildRules.TUB_HAND_BONUS * BuildRules.tubsBuilt(stations, isOn)
end

-- The bench's places once the tutorial is over: 3 plus one per built tub, at most BENCH_MAX.
function BuildRules.benchSize(stations: { [string]: boolean }, isOn: IsOn): number
	return math.min(
		BuildRules.BENCH_START + BuildRules.tubsBuilt(stations, isOn),
		BuildRules.BENCH_MAX
	)
end

-- (switch counterSteps, issues 1864 and 1890; Derek 2026-12-06: "linear upgrades as in you start with 3 front desk
-- spots and can upgrade to 4 then 5 etc"; Design-Agent's Counter line in spa-lines.md: worn counter 3 places, then 4,
-- 5, 6 and 6.) With buildLines the counter's places follow the Counter line in place of benchSix's flat 6.
BuildRules.COUNTER_STEPS_FLAG = "counterSteps"
local COUNTER_LINE = "Counter"

-- The Counter steps are catalogue items (switch buildCatalogue): without it none can be bought, so the counter falls
-- back to benchSix or benchSize instead of staying at 3 places for good (issue 2956).
function BuildRules.counterStepsOn(isOn: IsOn): boolean
	return isOn(BuildRules.COUNTER_STEPS_FLAG)
		and isOn(BuildLineRules.FLAG)
		and isOn(CatalogueRules.FLAG)
end

-- (counterSteps) The cats that can wait on the counter once the tutorial is over: 3 plus one for each Counter step
-- built and in the game, at most BENCH_MAX.
function BuildRules.counterPlaces(stations: { [string]: boolean }, isOn: IsOn): number
	local steps = 0
	for _, line in BuildLineRules.LINES do
		if line.key == COUNTER_LINE then
			for _, id in line.ids do
				if stations[id] and BuildRules.shown(id, isOn) then
					steps += 1
				end
			end
		end
	end
	return math.min(BuildRules.BENCH_START + steps, BuildRules.BENCH_MAX)
end

-- (counterSteps) The places the counter has once step `id` of the Counter line is built, or nil for a build that
-- adds none (another line's, or the last counter, which keeps 6).
function BuildRules.counterStepPlaces(id: string): number?
	local line, step = BuildLineRules.lineOf(id)
	if line == nil or step == nil or line.key ~= COUNTER_LINE then
		return nil
	end
	local places = math.min(BuildRules.BENCH_START + step, BuildRules.BENCH_MAX)
	local before = math.min(BuildRules.BENCH_START + step - 1, BuildRules.BENCH_MAX)
	return if places > before then places else nil
end

-- Seconds before a new customer walks in after one is taken: 6 less one per built tub, and less the Cafe Corner's
-- (switch cafeCorner), never under REFILL_MIN.
BuildRules.REFILL_MIN = 2
function BuildRules.refillSeconds(stations: { [string]: boolean }, isOn: IsOn): number
	local sooner = CatalogueRules.extras(stations, function(id: string): boolean
		return BuildRules.shown(id, isOn)
	end)
	return math.max(
		BuildRules.REFILL_START - BuildRules.tubsBuilt(stations, isOn) - sooner,
		BuildRules.REFILL_MIN
	)
end

-- (switch arrivalClock, issue 2000) Seconds between two arrivals with these builds: ArrivalRules' START less one per
-- built tub and less the Cafe Corner's, never under its MIN. The same builds as refillSeconds, on the slower clock.
function BuildRules.arrivalSeconds(stations: { [string]: boolean }, isOn: IsOn): number
	local sooner = CatalogueRules.extras(stations, function(id: string): boolean
		return BuildRules.shown(id, isOn)
	end)
	return ArrivalRules.seconds(BuildRules.tubsBuilt(stations, isOn) + sooner)
end

-- Whether the tubBuilds VIP Room is built: it brings special visitors more often.
function BuildRules.hasVip(stations: { [string]: boolean }, isOn: IsOn): boolean
	return stations.VipRoom == true
		and isOn(BuildRules.TUBS_FLAG)
		and BuildRules.shown("VipRoom", isOn)
end

-- The Build catalogue's perks for the builds in `stations` that are in the game now (CatalogueRules.perks): the share
-- added to every tip and to every heart bar's length, each capped. Both 0 while buildCatalogue is off.
function BuildRules.cataloguePerks(
	stations: { [string]: boolean },
	isOn: IsOn,
	cat: CatalogueRules.CatFacts?
): (number, number)
	return CatalogueRules.perks(stations, function(id: string): boolean
		return BuildRules.shown(id, isOn)
	end, cat, isOn(CatalogueRules.BIG_FLAG))
end

-- The share the built Grooming Room adds to the coins of a cat of `rarity` (Rare and rarer); 0 otherwise.
function BuildRules.cataloguePay(
	stations: { [string]: boolean },
	isOn: IsOn,
	rarity: string?
): number
	return CatalogueRules.pay(stations, function(id: string): boolean
		return BuildRules.shown(id, isOn)
	end, rarity)
end

-- The share of each customer roll the built Spa Sign moves one rarity up (CatRules.shifted); 0 with none.
function BuildRules.catalogueRarer(stations: { [string]: boolean }, isOn: IsOn): number
	return CatalogueRules.rarer(stations, function(id: string): boolean
		return BuildRules.shown(id, isOn)
	end, isOn(CatalogueRules.BIG_FLAG))
end

-- The share faster the hand rinse goes with the built Rinser (CatalogueRules.speed); 0 with none.
function BuildRules.catalogueSpeed(stations: { [string]: boolean }, isOn: IsOn): number
	return CatalogueRules.speed(stations, function(id: string): boolean
		return BuildRules.shown(id, isOn)
	end, isOn(CatalogueRules.BIG_FLAG))
end

-- A running build's time left for a sign (issue 679): "2h 15m left" from an hour up, "15m left" from a minute up,
-- "40s left" under a minute and "Done" at 0. Minutes are rounded up, so a sign never reads 0m while time is left.
function BuildRules.leftText(seconds: number): string
	local left = math.max(math.ceil(seconds), 0)
	if left <= 0 then
		return "Done"
	end
	if left < 60 then
		return `{left}s left`
	end
	local minutes = math.ceil(left / 60)
	if minutes < 60 then
		return `{minutes}m left`
	end
	return `{minutes // 60}h {minutes % 60}m left`
end

return table.freeze(BuildRules)
