--!strict
-- HotelRules: the Cat Hotel behind the back door (issue 1049, Derek's pick of 2026-11-27 for issue 1042; spec by
-- Design-Agent in the shared files, Design-Agent/cat-hotel/cat-hotel-spec.md). Behind the switch catHotel, off by
-- default, which needs expansionDoor (ExpansionRules) and builds (BuildRules) on too.
--
-- Opening the hotel is a timed build, like the other builds (Derek, plan page "hotelnums": "Make it take construction
-- time also like other builds"): the back door's prompt starts the build CatHotel (BuildRules: 1,500 coins, 20 min,
-- with Finish now), the door shows Model-Agent's building look while it runs, then stands open with the hotel behind
-- it. Rooms 1 and 2 are open at once; rooms 3 and 4 are the builds HotelRoom3 (3,000 coins, 30 min) and HotelRoom4
-- (8,000 coins, 1 h). A save that unlocked the door before this switch (expansionUnlocked) has the hotel open.
--
-- A stay: while a room is free a guest waits at the desk, rolled on the server like the bench (CatRules.roll at the
-- player's star tier, never a special visitor). BookStay(room, hours) puts it to bed for 1, 4 or 8 hours, on server
-- time, online or away. Once it ends, CollectRoom(room) (nil: every ready room) pays STAY_PAY times the rarity's
-- RARITY_TIMES and a thank-you gift rolled from GIFT_CHANCES: bonus coins (+25%), the next bow tier, or a normal
-- crate. The stay is cleared before the pay is added, so it pays once. No Robux inside the hotel.
--
-- While catHotel is on, the Garden leaves the back door for the side yard spot GARDEN_SPOT (Model-Agent's, #1050),
-- in its side yard looks GARDEN_*_ASSET. That spot is the old VIP door's site, so the side Garden needs noVipRoom on
-- too; with catHotel on and noVipRoom off there is no Garden at all (the hotel holds the back door).
-- Pure, so tests/specs/HotelRules.spec.luau covers it; HotelService and StationService use it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local SpaLayout = require(script.Parent:WaitForChild("SpaLayout"))

local HotelRules = {}

HotelRules.FLAG = "catHotel"
HotelRules.ID = "CatHotel" -- the BuildRules item that opens the hotel
HotelRules.ROOM_BUILDS =
	table.freeze({ [3] = "HotelRoom3", [4] = "HotelRoom4" }) :: { [number]: string }
HotelRules.START_ROOMS = 2
HotelRules.MAX_ROOMS = 4

-- Model-Agent's looks (#1050, PR 1079): the hotel pivots at the back door's spot, as the door looks do.
HotelRules.AREA_ASSET = "CleanACat_Area_Hotel"
-- (hotelBig, issue 1860) Model-Agent's bigger hotel: the same pivot and spot names, 5.6 studs deeper into the yard,
-- with rooms 5 and 6 as two roped alcoves for later. It stands where HotelRules.bigHere says, once it is in Assets.
HotelRules.BIG_AREA_ASSET = "CleanACat_Area_HotelBig"
-- (switch hotelWing, issue 1987; Derek on dev, 2026-12-07: "the cat hotel area in the back still feels way cramped
-- ... expanding the cat hotel area by at least 3x maybe just make it the entire back half of store, and make it
-- blend in with the spa build nicer") Model-Agent's wing: the whole back of the building on the big and walk-in
-- plots, three times the first hotel's floor, the same pivot and spot names, rooms 5 to 8 taped off for later. It
-- covers the side Garden's site, so the side Garden is not drawn where the wing stands (HotelRules.wingHere).
HotelRules.WING_FLAG = "hotelWing"
HotelRules.WING_AREA_ASSET = "CleanACat_Area_HotelWing"
-- (switch hotelPlay, issue 2544) Derek, 2026-12-09: "make the cat hotels nicer. You can expand the back again to be like
-- 2 times longer. It just feels very cramped with all the stalls" and "Don't want the cat hotel to be like stalls".
-- Model-Agent's playroom: the wing twice as deep with no rooms, a lobby with the desk and a check-out rug, and an open
-- playroom of cat trees, beds, a tunnel, bowls, shelves, perches and toys, where the guests wander (HotelPlayRules).
-- Only on the walk-in plots: the deep street's hedge stands back far enough for it (street.DEEP_YARD).
HotelRules.PLAY_FLAG = "hotelPlay"
HotelRules.PLAY_AREA_ASSET = "CleanACat_Area_HotelPlay"
HotelRules.AREA_NAME = "Hotel" -- in the plot's stations folder
HotelRules.DOOR_BUILDING_ASSET = "CleanACat_Area_BackDoorBuilding" -- the door while CatHotel builds
HotelRules.SUITCASE_ASSET = "CleanACat_Prop_Suitcase"
HotelRules.DESK_SPOT = "SpotHotelDesk"
HotelRules.ROOM_SPOT_PREFIX = "SpotHotelRoom" -- .. 1 to 4: a bed top
HotelRules.LOCK_DECOR = "Room%dLock_Decor" -- the end of a child model's name: shown until that room is built
HotelRules.BUILD_DECOR = "Room%dBuild_Decor" -- the end of a child model's name: shown only while that room builds
HotelRules.GUEST_SCALE_ATTRIBUTE = "GuestScale"
HotelRules.GARDEN_SPOT = "SpotGardenSide"
HotelRules.GARDEN_LOCKED_ASSET = "CleanACat_Area_GardenSideLocked"
HotelRules.GARDEN_BUILDING_ASSET = "CleanACat_Area_GardenSideBuilding"
HotelRules.GARDEN_AREA_ASSET = "CleanACat_Area_GardenSide"
HotelRules.NO_VIP_FLAG = "noVipRoom" -- the VIP Room taken out (issue 1063): its site is free for the side Garden

-- Attributes the server keeps for the client.
HotelRules.GUEST_ATTRIBUTE = "HotelGuest" -- on the guest model, and on the stay's sleeping cat: the cat's kind
HotelRules.ROOM_ATTRIBUTE = "HotelRoom" -- on a sleeping guest model: its room
HotelRules.PET_GUEST_ATTRIBUTE = "HotelPet" -- (hotelPets) on a guest model that is the player's own pet: its id
HotelRules.ENDS_ATTRIBUTE = "EndsAt" -- on a sleeping guest model: os.time() the stay ends
HotelRules.BUILDING_ATTRIBUTE = "HotelBuilding" -- Player attribute: true while the CatHotel build runs

HotelRules.BOOK_REMOTE = "BookStay"
HotelRules.COLLECT_REMOTE = "CollectRoom"
HotelRules.STATE_EVENT = "Hotel" -- server to client: the hotel's state (HotelRules.view)
HotelRules.SERVER_REACH = 26 -- studs from the hotel's pivot: anywhere inside it, with room for lag

-- Stays (tuning hotel.stay and hotel.rarity).
HotelRules.HOURS = table.freeze({ 1, 4, 8 }) :: { number }
HotelRules.STAY_PAY = table.freeze({ [1] = 60, [4] = 200, [8] = 360 }) :: { [number]: number }
HotelRules.RARITY_TIMES = table.freeze({
	Common = 1,
	Uncommon = 1.25,
	Rare = 1.5,
	Epic = 2,
	Legendary = 3,
}) :: { [string]: number }

-- The thank-you gift (tuning hotel.gift), in percent per stay length; each row sums to 100. Shown on the stay card.
HotelRules.GIFTS = table.freeze({ "coins", "bow", "crate" }) :: { string }
HotelRules.GIFT_CHANCES = table.freeze({
	[1] = table.freeze({ coins = 90, bow = 8, crate = 2 }),
	[4] = table.freeze({ coins = 75, bow = 18, crate = 7 }),
	[8] = table.freeze({ coins = 65, bow = 23, crate = 12 }),
}) :: { [number]: { [string]: number } }
HotelRules.BONUS_SHARE = 0.25 -- hotel.bonusCoins: the coins gift is this share of the stay's pay
HotelRules.GIFT_CRATE = "normal" -- CrateRules kind

-- (switch hotelBig, issue 1860) Derek, 2026-12-06: "cat hotel needs a complete rework much bigger its way too
-- cramped and a much cooler design, way more coins with chance of rare loot/rewards shown better ... have a
-- animation/vfx scene with a roll for what you get when you claim them, the longer the stay the better the rewards
-- chances don't make low amount of coins like 60/200/360 also maybe don't make the stays so long make it like 10
-- minutes, 30minutes, 1h, 8h". Design-Agent's spec is docs/design/clean-a-cat/features/cat-hotel-2.md. With the
-- switch on:
--   * the stays are 10 and 30 minutes, 1 hour and 8 hours, paying 150, 400, 750 and 4,000 coins before the rarity
--     (MINUTE_PAY); the 4 hour stay goes;
--   * every checkout rolls one reward on top of the coins (ROLL_CHANCES), the longer the stay the better the list;
--   * the list a stay can win is shown with pictures and percents on its button before it is picked, and the shown
--     list is the rolled one (rollList).
-- A stay costs nothing and cannot be bought or hurried with Robux, so this is not a paid random item.
-- A stay keeps its length in minutes, so a new stay carries `minutes` and `hours` both: an older server reads the
-- hours it knows, or parks the stay (isStranger, SaveKeep) when the length is one it has never heard of.
HotelRules.BIG_FLAG = "hotelBig"

-- (hotelBig) Are the new lengths and the checkout roll on here? The switch alone is not enough: the bigger hotel
-- model grows backwards to y 18.0 and the small plot reaches only 13.5 (Model-Agent, 2026-12-07), so the small plot
-- keeps the three hour stays whatever the switch says. The big and walk-in plots have the yard for it, and
-- SpaLayout.big() is true for both.
function HotelRules.bigHere(isOn: (flag: string) -> boolean): boolean
	return isOn(HotelRules.BIG_FLAG) and SpaLayout.big()
end

-- (hotelWing) Does the wing stand here? The switch, and a plot with the back yard for it: the big and walk-in plots
-- (the small plot keeps the first hotel). `roomy` is SpaLayout.big() when nil.
function HotelRules.wingHere(isOn: (flag: string) -> boolean, roomy: boolean?): boolean
	local fits = if roomy == nil then SpaLayout.big() else roomy
	return isOn(HotelRules.WING_FLAG) and fits
end
-- (hotelPlay) Does the playroom stand here? The switch, and the walk-in plots (`inside` is SpaLayout.inside() when nil).
function HotelRules.playHere(isOn: (flag: string) -> boolean, inside: boolean?): boolean
	local fits = if inside == nil then SpaLayout.inside() else inside
	return isOn(HotelRules.PLAY_FLAG) and fits
end
HotelRules.MINUTES = table.freeze({ 10, 30, 60, 8 * 60 }) :: { number }
HotelRules.MINUTE_PAY = table.freeze({
	[10] = 150,
	[30] = 400,
	[60] = 750,
	[8 * 60] = 4000,
}) :: { [number]: number }

-- Switch hotelPets (issue 2001; Design-Agent's numbers on the issue, 2026-12-07). Derek on dev, 2026-12-07: "maybe make
-- hotel where you send your spare pets instead of random cats", "make rewards based on their rarity and time" and
-- "also their star level from fusing". With the switch on (it needs hotelBig, so the big and walk-in plots):
--   * a room takes one of the player's spare pets (a pet in the pen: in no slot) in place of a random cat, and no
--     guest waits at the desk;
--   * the pet is away until checkout. It never leaves the save's pets: the stay only names its id, so a stay that
--     is lost can never lose a pet. While its id is in a stay it cannot be put in a slot or fused (away);
--   * a stay pays the pet base for its length (PET_BASE: a quarter of a cat's base, to the nearest 10) times the
--     pet's rarity (PET_RARITY_TIMES) times its stars (PET_STAR_TIMES): 2.4 times the pet base at the most. Passes
--     do not change it. Design-Agent, 2026-12-07: "a spare pet is free to send and never runs out, unlike a cat, so
--     the hotel must stay a side income";
--   * the checkout roll and its shown chances do not change. A cat's stay keeps its numbers.
-- The rail (tests/specs/HotelRules.spec.luau), against washing by hand at 1,764 coins an hour (tuning section 7):
-- four rooms of pets at times 1 rebooked on the shortest stay pay at most 0.55 of it, and on 8 hour stays at most
-- 0.3. Four Legendary 3 star pets rebooked every 10 minutes may pass the hand rate; Design-Agent accepts that, as
-- it takes the rarest pets and a tap every 10 minutes.
HotelRules.PETS_FLAG = "hotelPets"
HotelRules.PET_RARITY_TIMES = table.freeze({
	Common = 0.6,
	Uncommon = 0.8,
	Rare = 1,
	Epic = 1.3,
	Legendary = 1.6,
}) :: { [string]: number }
HotelRules.PET_STAR_TIMES = table.freeze({ 1, 1.25, 1.5 }) :: { number }
HotelRules.PET_BASE_SHARE = 0.25

-- (hotelPets) Do the rooms take the player's pets here? The switch, and the new stay lengths (hotelBig on a plot
-- with the yard for it), as a pet's pay is built on their base.
function HotelRules.petsHere(isOn: (flag: string) -> boolean): boolean
	return isOn(HotelRules.PETS_FLAG) and HotelRules.bigHere(isOn)
end

-- (hotelPets) A pet's base pay for a stay of `minutes`: PET_BASE_SHARE of a cat's base, to the nearest 10 (10 minutes
-- 40, 30 minutes 100, 1 hour 190, 8 hours 1,000). nil for a length that is not one of the new ones.
function HotelRules.petBase(minutes: number): number?
	local base = HotelRules.MINUTE_PAY[minutes]
	if base == nil then
		return nil
	end
	return math.floor(base * HotelRules.PET_BASE_SHARE / 10 + 0.5) * 10
end

-- (hotelPets) The coins a stay of `minutes` pays a pet of `rarity` with `star` stars, before any reward. 0 for a
-- length that is not one of the new ones. A rarity or a star count this table does not know pays as the lowest.
function HotelRules.petPay(minutes: number, rarity: string, star: number): number
	local base = HotelRules.petBase(minutes)
	if base == nil then
		return 0
	end
	local byRarity = HotelRules.PET_RARITY_TIMES[rarity] or HotelRules.PET_RARITY_TIMES.Common
	local byStar = HotelRules.PET_STAR_TIMES[star] or HotelRules.PET_STAR_TIMES[1]
	return math.floor(base * byRarity * byStar + 0.5)
end

-- (hotelPets; Design-Agent, 2026-12-07) What a guest cat's stay pays while the rooms are for pets and the player has
-- no spare pet: the Common one star pet's pay, whatever the cat (10 minutes 24, 30 minutes 60, 1 hour 114, 8 hours
-- 600). So the desk is never a dead end, and owning a spare pet is never worse than having none.
function HotelRules.leanPay(minutes: number): number
	return HotelRules.petPay(minutes, "Common", 1)
end

-- (hotelPets) Do the rooms take the player's own pets now? The switch here (`petsOn` is petsHere) and a spare pet to
-- send. With the switch and no spare pet a guest cat comes as before and its stay is lean.
function HotelRules.petsOnly(
	petsOn: boolean,
	pets: { CrateRules.Pet },
	stays: { [string]: Stay }
): boolean
	return petsOn and #HotelRules.spare(pets, stays) > 0
end

-- One reward a checkout can roll. "none" is no extra, and every other one is paid at checkout.
HotelRules.REWARDS = table.freeze({
	"payFive",
	"crateRoyal",
	"crateGarden",
	"crateBubble",
	"supply3",
	"payTwice",
	"none",
}) :: { string }
-- Percents per stay length (minutes), each row summing to 100. Rarest first, as REWARDS is: the roll walks this
-- order, so a longer stay's better rewards are read first.
local function row(chances: { [string]: number }): { [string]: number }
	return table.freeze(chances) :: any
end
HotelRules.ROLL_CHANCES = table.freeze({
	[10] = row({ payTwice = 15, supply3 = 5, none = 80 }),
	[30] = row({ payTwice = 20, supply3 = 10, crateBubble = 5, none = 65 }),
	[60] = row({ payTwice = 25, supply3 = 12, crateBubble = 10, crateGarden = 3, none = 50 }),
	[8 * 60] = row({
		payTwice = 30,
		crateBubble = 20,
		crateGarden = 12,
		crateRoyal = 6,
		payFive = 2,
		none = 30,
	}),
}) :: { [number]: { [string]: number } }
HotelRules.PAY_TWICE = 2 -- the coins again reward pays the stay's coins this many times in all
HotelRules.PAY_FIVE = 5
HotelRules.SUPPLY_USES = 3 -- uses of one spa supply
HotelRules.REWARD_CRATES = table.freeze({
	crateBubble = "normal",
	crateGarden = "garden",
	crateRoyal = "good", -- CrateRules.ROYAL_KIND: the Royal Crate is the good crate under its new name
}) :: { [string]: string }
-- The crate kinds that need crateTypes: without it their share goes to the Bubble Crate, which every server has.
HotelRules.TYPED_CRATES = table.freeze({ crateGarden = true, crateRoyal = true }) :: {
	[string]: boolean,
}

-- Whether a stay can roll the Garden and Royal crates here: crateTypes on, and each of them a crate this server can
-- really give (CrateRules.cleanKind). Until both kinds exist their share is the Bubble Crate's, on the list and in
-- the roll alike: a reward on the list that the server could not give would make the shown chances untrue (found
-- 2026-12-07: with crateTypes on, a rolled Garden or Royal crate gave nothing, as neither kind is a crate yet).
function HotelRules.typesHere(isOn: (flag: string) -> boolean): boolean
	-- (switch crateKinds) the two crates are in play only with their own switch on top of crateTypes
	if not (isOn(CrateRules.TYPES_FLAG) and isOn(CrateRules.KINDS_FLAG)) then
		return false
	end
	for reward in HotelRules.TYPED_CRATES do
		local kind = HotelRules.REWARD_CRATES[reward]
		if kind == nil or CrateRules.cleanKind(kind) == nil then
			return false
		end
	end
	return true
end

export type Stay = {
	kind: string,
	rarity: string,
	hours: number,
	minutes: number?, -- (hotelBig) the stay's length in minutes; without it the length is `hours` hours
	endsAt: number,
	pet: number?, -- (hotelPets) the id of the player's own pet asleep here; `kind` is then the pet's kind
	star: number?, -- (hotelPets) that pet's stars when it went to bed: the stay pays by them
	lean: boolean?, -- (hotelPets) a guest cat booked while the player had no spare pet: paid as a Common pet (leanPay)
}
-- `pet` and `star` (hotelPets): the guest is the player's own pet of that id, picked on the client; the server
-- takes the id on BookStay and reads the pet from the save. `lean` (hotelPets, on the client): a guest cat while the
-- rooms are for pets and the player has none to spare; its stay pays leanPay, which the stay buttons show.
export type Guest = { kind: string, rarity: string, pet: number?, star: number?, lean: boolean? }
export type Save = {
	stations: { [string]: boolean },
	expansionUnlocked: boolean,
	hotel: { stays: { [string]: Stay } }?,
}

-- Whether the hotel is open for this save: the CatHotel build done, or the back door unlocked before this switch.
function HotelRules.open(stations: { [string]: boolean }, expansionUnlocked: boolean): boolean
	return stations[HotelRules.ID] == true or expansionUnlocked
end

-- Whether build `id` is one of the hotel's (opening it, rooms 3 and 4): started and finished at the hotel too.
function HotelRules.isBuild(id: string): boolean
	return id == HotelRules.ID or id == HotelRules.ROOM_BUILDS[3] or id == HotelRules.ROOM_BUILDS[4]
end

-- (hotelBig) The hotel's model to place: the bigger one where `big` (HotelRules.bigHere) and `has` finds it in
-- Assets, else the first hotel. A server that publishes before the bigger model lands keeps the first one.
-- (hotelWing) The wing first where `wing` (HotelRules.wingHere) and it is in Assets.
-- (hotelPlay) The playroom before all where `play` (HotelRules.playHere) and it is in Assets.
function HotelRules.areaAsset(
	big: boolean,
	has: (name: string) -> boolean,
	wing: boolean?,
	play: boolean?
): string
	if play and has(HotelRules.PLAY_AREA_ASSET) then
		return HotelRules.PLAY_AREA_ASSET
	end
	if wing and has(HotelRules.WING_AREA_ASSET) then
		return HotelRules.WING_AREA_ASSET
	end
	if big and has(HotelRules.BIG_AREA_ASSET) then
		return HotelRules.BIG_AREA_ASSET
	end
	return HotelRules.AREA_ASSET
end

-- (hotelWing, issue 2547) The VIP doorway's wall piece: the one lined on its back like the wing's hall while the wing
-- stands behind it (`wingStands`) and `has` finds it in Assets, else the plain piece.
function HotelRules.fillAsset(wingStands: boolean, has: (name: string) -> boolean): string
	if wingStands and has(SpaLayout.VIP_FILL_WING_ASSET) then
		return SpaLayout.VIP_FILL_WING_ASSET
	end
	return SpaLayout.VIP_FILL_ASSET
end

-- How many rooms take guests: 2, then 3 with HotelRoom3 built, 4 with HotelRoom4 too.
function HotelRules.rooms(stations: { [string]: boolean }): number
	local rooms = HotelRules.START_ROOMS
	for room = HotelRules.START_ROOMS + 1, HotelRules.MAX_ROOMS do
		if stations[HotelRules.ROOM_BUILDS[room]] == true then
			rooms = room
		else
			break
		end
	end
	return rooms
end

-- The coins a stay of `hours` pays for a guest of `rarity`.
function HotelRules.pay(hours: number, rarity: string): number
	local base = HotelRules.STAY_PAY[hours] or 0
	return math.floor(base * (HotelRules.RARITY_TIMES[rarity] or 1) + 0.5)
end

-- The gift for a stay of `hours` from a roll `pick` in [0, 1).
function HotelRules.gift(hours: number, pick: number): string
	local chances = HotelRules.GIFT_CHANCES[hours] or HotelRules.GIFT_CHANCES[1]
	local at = pick * 100
	local total = 0
	for _, gift in HotelRules.GIFTS do
		total += chances[gift]
		if at < total then
			return gift
		end
	end
	return "coins"
end

-- The bonus coins gift for a stay that paid `coins`.
function HotelRules.bonus(coins: number): number
	return math.max(1, math.floor(coins * HotelRules.BONUS_SHARE + 0.5))
end

-- (hotelBig) How long stay `stay` is in minutes: its own minutes, else the hours it was booked for.
function HotelRules.minutesOf(stay: Stay): number
	local minutes = stay.minutes
	if type(minutes) == "number" and minutes == minutes and minutes > 0 then
		return minutes
	end
	return stay.hours * 60
end

-- (hotelBig) The stay lengths the player may pick now, in minutes, shortest first.
function HotelRules.lengths(big: boolean?): { number }
	if big then
		return HotelRules.MINUTES
	end
	local out: { number } = {}
	for _, hours in HotelRules.HOURS do
		table.insert(out, hours * 60)
	end
	return out
end

-- (hotelBig) The coins a stay of `minutes` pays a guest of `rarity`, before any reward. 0 for a length that is not
-- offered now, which is how the server turns a made up length away.
function HotelRules.payMinutes(minutes: number, rarity: string, big: boolean?): number
	local base = if big then HotelRules.MINUTE_PAY[minutes] else HotelRules.STAY_PAY[minutes / 60]
	if base == nil then
		return 0
	end
	return math.floor(base * (HotelRules.RARITY_TIMES[rarity] or 1) + 0.5)
end

-- (hotelBig) What a stay of `minutes` pays, whatever rules it was booked under: the new coins while the switch is on
-- and the stay's own length is one of the new ones, else the old pay for the hours it holds.
function HotelRules.payStay(stay: Stay, big: boolean?, keepBooked: boolean?): number
	local minutes = HotelRules.minutesOf(stay)
	-- (hotelPets) a pet's stay pays by its rarity and stars whatever the switches say now: it was booked that way
	if stay.pet ~= nil then
		return HotelRules.petPay(minutes, stay.rarity, stay.star or 1)
	end
	-- (hotelPets) a guest cat booked with no spare pet: the Common pet's pay, as it was booked
	if stay.lean and HotelRules.MINUTE_PAY[minutes] ~= nil then
		return HotelRules.leanPay(minutes)
	end
	if big and HotelRules.MINUTE_PAY[minutes] ~= nil then
		return HotelRules.payMinutes(minutes, stay.rarity, true)
	end
	if keepBooked == nil then
		keepBooked = LiveFlags.isOn("hotelPayBooked")
	end
	-- (switch hotelPayBooked, issue 2957) a stay booked under hotelBig (it keeps `minutes`) pays as it was booked
	-- when collected where hotelBig is off (a rollback, a small spa), not the 0 the hour table has for 10 or 30 minutes
	if keepBooked and stay.minutes ~= nil and HotelRules.MINUTE_PAY[minutes] ~= nil then
		return HotelRules.payMinutes(minutes, stay.rarity, true)
	end
	return HotelRules.pay(stay.hours, stay.rarity)
end

-- (hotelBig) The rewards a stay of `minutes` can roll, rarest first, each with its percent: the list the stay's
-- button shows and the very list the roll walks. Without `types` (switch crateTypes) the Garden and Royal crates'
-- share goes to the Bubble Crate, which every server has. "none" comes last and is no extra.
export type Chance = { reward: string, percent: number }
function HotelRules.rollList(minutes: number, types: boolean?): { Chance }
	local chances = HotelRules.ROLL_CHANCES[minutes]
	if chances == nil then
		return {}
	end
	local bubble = 0
	local out: { Chance } = {}
	for _, reward in HotelRules.REWARDS do
		local percent = chances[reward] or 0
		if percent > 0 then
			if reward == "crateBubble" or (not types and HotelRules.TYPED_CRATES[reward]) then
				-- the typed crates fold into the Bubble Crate below, so the shown list stays true
				bubble += percent
			else
				table.insert(out, { reward = reward, percent = percent })
			end
		end
	end
	if bubble > 0 then
		-- the crate sits where the Bubble Crate sits in REWARDS: after the typed crates, before the supply
		local at = #out + 1
		for index, entry in out do
			if
				entry.reward == "supply3"
				or entry.reward == "payTwice"
				or entry.reward == "none"
			then
				at = index
				break
			end
		end
		table.insert(out, at, { reward = "crateBubble", percent = bubble })
	end
	return out
end

-- (hotelBig) The reward a checkout of a stay of `minutes` rolls, from `pick` in [0, 1). Walks rollList, so what was
-- shown is what is rolled; "none" for a length with no list.
function HotelRules.rollReward(minutes: number, pick: number, types: boolean?): string
	local at = math.clamp(if pick == pick then pick else 0, 0, 1) * 100
	local total = 0
	for _, entry in HotelRules.rollList(minutes, types) do
		total += entry.percent
		if at < total then
			return entry.reward
		end
	end
	return "none"
end

-- (hotelBig) The coins reward `reward` pays on top of a stay that paid `coins`: the stay's coins again, or four
-- times more for the rarest reward. 0 for a reward that pays no coins.
function HotelRules.rewardCoins(reward: string, coins: number): number
	local times = if reward == "payTwice"
		then HotelRules.PAY_TWICE - 1
		elseif reward == "payFive" then HotelRules.PAY_FIVE - 1
		else 0
	if times <= 0 then
		return 0
	end
	return math.max(1, math.floor(coins * times + 0.5))
end

-- A guest for the desk: a customer's cat at the player's star tier, never a special visitor. `random()` in [0, 1).
function HotelRules.rollGuest(random: () -> number, tier: number?): Guest
	local kind = CatRules.roll(random, false, tier)
	return { kind = kind, rarity = CatRules.rarityOf(kind) or "Common" }
end

local function cleanStay(raw: unknown): Stay?
	if type(raw) ~= "table" then
		return nil
	end
	local stay = raw :: any
	local kind, hours, endsAt = stay.kind, stay.hours, stay.endsAt
	-- (hotelPets) a pet's stay: a whole pet id, a pet kind this server knows, 1 to 3 stars and one of the new lengths
	local petId, star = stay.pet, stay.star
	local isPet = petId ~= nil
	if isPet then
		if type(petId) ~= "number" or petId ~= petId or petId < 1 or petId % 1 ~= 0 then
			return nil
		end
		if type(kind) ~= "string" or CrateRules.rarityOf(kind) == nil then
			return nil
		end
		if type(star) ~= "number" or HotelRules.PET_STAR_TIMES[star] == nil then
			return nil
		end
	elseif type(kind) ~= "string" or CatRules.rarityOf(kind) == nil or CatRules.isSpecial(kind) then
		return nil
	end
	-- (hotelBig) a stay of the new lengths carries its minutes; one from before carries hours only
	local minutes = stay.minutes
	local knownMinutes = type(minutes) == "number"
		and minutes == minutes
		and HotelRules.MINUTE_PAY[minutes] ~= nil
	if isPet and not knownMinutes then
		return nil
	end
	if type(hours) ~= "number" or hours ~= hours or hours <= 0 then
		return nil
	end
	if not knownMinutes and HotelRules.STAY_PAY[hours] == nil then
		return nil
	end
	if type(endsAt) ~= "number" or endsAt ~= endsAt or endsAt <= 0 then
		return nil
	end
	return {
		kind = kind,
		rarity = (if isPet then CrateRules.rarityOf(kind) else CatRules.rarityOf(kind)) :: string,
		hours = hours,
		minutes = if knownMinutes then minutes :: number else nil,
		endsAt = endsAt,
		pet = if isPet then petId :: number else nil,
		star = if isPet then star :: number else nil,
		lean = if not isPet and stay.lean == true then true else nil,
	}
end

-- The save's stays that are well formed, by room "1" to "4" (strings, as a DataStore keeps them). A save edited by an
-- old or broken server can hold anything; a stay in a room the save has no more of is kept (rooms are never lost).
function HotelRules.cleanStays(raw: unknown): { [string]: Stay }
	local out: { [string]: Stay } = {}
	if type(raw) ~= "table" then
		return out
	end
	for room = 1, HotelRules.MAX_ROOMS do
		local stay = cleanStay((raw :: any)[tostring(room)])
		if stay then
			out[tostring(room)] = stay
		end
	end
	return out
end

-- (switch saveKeep, issue 1469) Is `raw`, found in the save's stays under `room`, a well formed stay that this server
-- does not know: a cat, a length or a room a newer server has and this one has not? cleanStays leaves it out;
-- HotelService parks it (SaveKeep) instead of losing it and its pay.
function HotelRules.isStranger(room: string, raw: unknown): boolean
	if type(raw) ~= "table" then
		return false
	end
	local stay = raw :: any
	local kind, hours, endsAt = stay.kind, stay.hours, stay.endsAt
	if type(kind) ~= "string" or type(hours) ~= "number" or type(endsAt) ~= "number" then
		return false
	end
	if endsAt ~= endsAt or endsAt <= 0 or endsAt >= math.huge then
		return false
	end
	local number = tonumber(room)
	-- (hotelPets) a pet's stay is a stranger when this server does not know the pet, its stars or its length
	if stay.pet ~= nil then
		if type(stay.pet) ~= "number" or type(stay.star) ~= "number" then
			return false
		end
		local petMinutes = stay.minutes
		return CrateRules.rarityOf(kind) == nil
			or HotelRules.PET_STAR_TIMES[stay.star] == nil
			or type(petMinutes) ~= "number"
			or HotelRules.MINUTE_PAY[petMinutes] == nil
			or (number ~= nil and number > HotelRules.MAX_ROOMS)
	end
	if CatRules.isSpecial(kind) then
		return false
	end
	-- (hotelBig) a length this server knows, by its minutes or by its hours, is not a stranger
	local minutes = stay.minutes
	local knownMinutes = type(minutes) == "number"
		and minutes == minutes
		and HotelRules.MINUTE_PAY[minutes] ~= nil
	return CatRules.rarityOf(kind) == nil
		or (HotelRules.STAY_PAY[hours] == nil and not knownMinutes)
		or (number ~= nil and number > HotelRules.MAX_ROOMS)
end

-- One room's stay as this server reads it, or nil (for SaveKeep.restore).
function HotelRules.checkedStay(room: string, raw: unknown): Stay?
	local number = tonumber(room)
	if number == nil or number < 1 or number > HotelRules.MAX_ROOMS or number % 1 ~= 0 then
		return nil
	end
	return cleanStay(raw)
end

-- The first free room of `rooms`, or nil when every one holds a guest.
function HotelRules.freeRoom(stays: { [string]: Stay }, rooms: number): number?
	for room = 1, rooms do
		if stays[tostring(room)] == nil then
			return room
		end
	end
	return nil
end

-- Whether `guest` may go to bed in `room` for `minutes` now, and the words when not. The lengths on offer are the
-- new ones with `big` (switch hotelBig) and the hour stays without it, so a made up length is always turned away.
function HotelRules.canBook(
	stays: { [string]: Stay },
	rooms: number,
	room: number,
	minutes: number,
	guest: Guest?,
	big: boolean?
): (boolean, string?)
	if guest == nil then
		return false, "No guest is waiting"
	end
	if room < 1 or room > rooms or room ~= math.floor(room) then
		return false, "That room isn't open yet"
	end
	if stays[tostring(room)] ~= nil then
		return false, "That room has a guest"
	end
	if table.find(HotelRules.lengths(big), minutes) == nil then
		return false, "Pick one of the stays shown"
	end
	return true, nil
end

-- Books `guest` into `room` for `minutes` from `now`. Gives the stay. With `big` the stay also carries its minutes,
-- so a length under an hour is kept; without it the stay is written exactly as it was before the switch. `lean`
-- (hotelPets): the stay is marked to pay as a Common pet's (leanPay).
function HotelRules.book(
	stays: { [string]: Stay },
	room: number,
	minutes: number,
	guest: Guest,
	now: number,
	big: boolean?,
	lean: boolean?
): Stay
	local stay: Stay = {
		kind = guest.kind,
		rarity = guest.rarity,
		hours = minutes / 60,
		minutes = if big then minutes else nil,
		endsAt = now + minutes * 60,
		lean = if lean then true else nil,
	}
	stays[tostring(room)] = stay
	return stay
end

-- (hotelPets) The ids of the pets asleep in `stays`: each is away until its checkout.
function HotelRules.away(stays: { [string]: Stay }): { [number]: boolean }
	local out: { [number]: boolean } = {}
	for _, stay in stays do
		local id = stay.pet
		if id then
			out[id] = true
		end
	end
	return out
end

-- (hotelPets) The pets of `pets` that can go to a room now: in the pen (no slot) and not asleep in `stays`. Best pay
-- first (rarity times stars), then the lower id, so the list is the same every time.
function HotelRules.spare(pets: { CrateRules.Pet }, stays: { [string]: Stay }): { CrateRules.Pet }
	local away = HotelRules.away(stays)
	local out: { CrateRules.Pet } = {}
	for _, pet in pets do
		if pet.slot == nil and not away[pet.id] and CrateRules.rarityOf(pet.kind) ~= nil then
			table.insert(out, pet)
		end
	end
	local function worth(pet: CrateRules.Pet): number
		return HotelRules.petPay(60, CrateRules.rarityOf(pet.kind) or "", pet.star)
	end
	table.sort(out, function(a: CrateRules.Pet, b: CrateRules.Pet): boolean
		local wa, wb = worth(a), worth(b)
		if wa ~= wb then
			return wa > wb
		end
		return a.id < b.id
	end)
	return out
end

-- (hotelPets) Whether the player's pet `id` may go to bed in `room` for `minutes` now, and the words when not.
-- `pets` is the save's pets. Only the new lengths are on offer for a pet.
function HotelRules.canBookPet(
	stays: { [string]: Stay },
	rooms: number,
	room: number,
	minutes: number,
	pets: { CrateRules.Pet },
	id: number
): (boolean, string?)
	local pet: CrateRules.Pet? = nil
	for _, own in pets do
		if own.id == id then
			pet = own
			break
		end
	end
	if pet == nil or CrateRules.rarityOf(pet.kind) == nil then
		return false, "Pick one of your pets"
	end
	if pet.slot ~= nil then
		return false, "That pet is helping in the spa"
	end
	if HotelRules.away(stays)[id] then
		return false, "That pet is already asleep"
	end
	if room < 1 or room > rooms or room ~= math.floor(room) then
		return false, "That room isn't open yet"
	end
	if stays[tostring(room)] ~= nil then
		return false, "That room has a guest"
	end
	if table.find(HotelRules.MINUTES, minutes) == nil then
		return false, "Pick one of the stays shown"
	end
	return true, nil
end

-- (hotelPets) Books `pet` into `room` for `minutes` from `now`. Gives the stay. The pet stays in the save's pets: the
-- stay names its id and keeps its kind and stars as they were, so the pay is set when it goes to bed.
function HotelRules.bookPet(
	stays: { [string]: Stay },
	room: number,
	minutes: number,
	pet: CrateRules.Pet,
	now: number
): Stay
	local stay: Stay = {
		kind = pet.kind,
		rarity = CrateRules.rarityOf(pet.kind) or "Common",
		hours = minutes / 60,
		minutes = minutes,
		endsAt = now + minutes * 60,
		pet = pet.id,
		star = pet.star,
	}
	stays[tostring(room)] = stay
	return stay
end

-- Takes the ended stays out of `stays`: room `room`, or every ended one when nil. Gives each taken stay with its room,
-- in room order. A stay still running is left. Taken out before anything is paid, so each pays once.
function HotelRules.checkOut(
	stays: { [string]: Stay },
	room: number?,
	now: number
): { { room: number, stay: Stay } }
	local out: { { room: number, stay: Stay } } = {}
	for at = 1, HotelRules.MAX_ROOMS do
		local key = tostring(at)
		local stay = stays[key]
		if stay and (room == nil or room == at) and now >= stay.endsAt then
			stays[key] = nil
			table.insert(out, { room = at, stay = stay })
		end
	end
	return out
end

-- The next bow tier after `current` among `tiers` (cheapest first), or nil at the top: the bow gift.
function HotelRules.nextBow(tiers: { string }, owned: { [string]: boolean }): string?
	for index = 2, #tiers do
		if not owned[tiers[index]] then
			return tiers[index]
		end
	end
	return nil
end

-- Whether the Garden stands at the side yard (catHotel on, and noVipRoom on so the VIP Room's site is free).
function HotelRules.gardenAtSide(isOn: (flag: string) -> boolean): boolean
	return isOn(HotelRules.FLAG) and isOn(HotelRules.NO_VIP_FLAG)
end

return table.freeze(HotelRules)
