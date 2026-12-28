--!strict
-- ChristmasRules: the Winter Bells event (issue 2051, Design-Agent's christmas-bells spec; Derek 2026-12-08: "a
-- temporary currency with a christmas event ... earn a Christmas themed currency like bells by doing lots of tasks you
-- already would do in game to buy christmas themed cosmetics with small buffs"). Behind the switch christmasEvent,
-- off by default, and only between START and FINISH on the server's clock.
-- Bells are earned only by playing (EARN), at most DAILY_CAP a UTC day, plus GIFT once a UTC day at the Event Booth.
-- They are never sold. The shop (ITEMS) sells for bells only, nothing random. On days PRESENT_DAYS of play in the
-- event a free present waits at the booth. After FINISH, left over bells turn into coins at COINS_PER_BELL, once.
-- Pure, so tests/specs/ChristmasRules.spec.luau covers it.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local Products = require(script.Parent:WaitForChild("Products"))
local SaveKeep = require(script.Parent:WaitForChild("SaveKeep"))

local ChristmasRules = {}

ChristmasRules.FLAG = "christmasEvent"
ChristmasRules.BOOTH_FLAG = "eventBooth"
-- (issue 4744; Derek 2026-12-27: "remove bell event from game") The event is taken out before its last day: no bells,
-- booth, snow globe or presents. BellSwapRules turns what a save still holds into Cosmetic Crates and coins, so it
-- counts only while those crates are on too. The looks and pets stay owned; the town's snow and lights stay up.
ChristmasRules.GONE_FLAG = "bellsGone"
ChristmasRules.CRATE_FLAG = "cosmeticCrates" -- CosmeticCrateRules.FLAG (which needs these rules)
-- The one config row for the dates (spec: if launch moves, the start moves with it here).
-- Thu 2026-12-10 00:00 UTC (issue 2685; Derek 2026-12-09 7:03 PM ET: "can add them now ... the event is more an
-- unofficial start for the christmas stuff already in the game, I want to make sure everything works now"). Was Sat
-- 2026-12-12 15:00 UTC (issue 2261); the Roblox event listing stays on Saturday.
ChristmasRules.START = 1796860800
ChristmasRules.FINISH = 1799020800 -- Mon 2027-01-04 00:00 UTC
ChristmasRules.FINISH_TEXT = "Ends Jan 3" -- (issue 2962) FINISH is Jan 4 00:00 UTC: Jan 3, 7 PM ET in the US
-- Dev test clock (issue 2226): the Workspace attribute holds seconds added to the clock. Honoured only in Studio or
-- on the dev experience, never on live. Set on the server (command bar in Studio, or the dev place file), never
-- by a client, so no remote is involved.
ChristmasRules.SHIFT_ATTRIBUTE = "EventClockShift"

-- Workspace attribute: true while the event runs (switch on and inside the dates), for the town's dressing and
-- Motion-FX's snow. Player attribute BELLS_ATTRIBUTE: the player's bells; EARNED_ATTRIBUTE: bells earned today.
ChristmasRules.ON_ATTRIBUTE = "ChristmasOn"
ChristmasRules.BELLS_ATTRIBUTE = "Bells"
ChristmasRules.EARNED_ATTRIBUTE = "BellsToday"
ChristmasRules.GIFT_ATTRIBUTE = "BellGiftReady" -- true while today's booth gift waits
ChristmasRules.PRESENT_ATTRIBUTE = "BellPresentReady" -- true while a day 7, 14 or 21 present waits

ChristmasRules.EARN = table.freeze({
	wash = 3, -- a cat washed by hand (helpers' washes pay none)
	daily = 20, -- a daily quest done
	weekly = 60, -- a weekly quest done
	goal = 10, -- a Next goal claimed
	hotel = 10, -- a hotel stay collected
	friendWash = 2, -- a friend wash finished at a friend's tub (FriendWashRules, issue 2059), for the helper
}) :: { [string]: number }
ChristmasRules.DAILY_CAP = 350
ChristmasRules.GIFT = 50
ChristmasRules.PRESENT_DAYS = table.freeze({ 7, 14, 21 }) :: { number }
ChristmasRules.PRESENT_CHOICES = 3 -- a present is one of the cheapest this many items not owned
ChristmasRules.COINS_PER_BELL = 10

export type Item = {
	id: string,
	kind: "outfit" | "theme" | "pet" | "face" | "back",
	price: number,
	buff: string?, -- the perk it adds while owned: a PerkRules key (tips, rarer, patience, helperSpeed) or washCoins
	amount: number?, -- the buff, as a fraction (0.01 is +1%)
	flag: string?, -- (petAccessories) a switch the item is sold (and given as a present) only with
}

local function item(
	id: string,
	kind: "outfit" | "theme" | "pet" | "face" | "back",
	price: number,
	buff: string?,
	amount: number?,
	flag: string?
): Item
	return table.freeze({
		id = id,
		kind = kind,
		price = price,
		buff = buff,
		amount = amount,
		flag = flag,
	}) :: Item
end

-- (petAccessories, issue 2995) the pet accessories' switch (PassWearRules.ACCESSORY_FLAG)
ChristmasRules.ACCESSORY_FLAG = "petAccessories"

-- The shop, in its order. Ids name the models: CleanACat_Outfit_<id>, CleanACat_Theme_<id>, CleanACat_Pet_<id>.
ChristmasRules.ITEMS = table.freeze({
	item("SantaHat", "outfit", 400, "washCoins", 0.01),
	item("KnitScarf", "outfit", 400, "washCoins", 0.01),
	item("ReindeerAntlers", "outfit", 700, "helperSpeed", 0.02),
	item("ElfHat", "outfit", 900, "patience", 0.02),
	item("SnowflakeCollar", "outfit", 1000, "rarer", 0.02),
	item("Wreath", "theme", 300, "tips", 0.01),
	item("StringLights", "theme", 600, "tips", 0.01),
	item("SnowyRoof", "theme", 800, "washCoins", 0.01),
	item("LitTree", "theme", 1000, "tips", 0.02),
	item("GingerbreadCounter", "theme", 1000, "washCoins", 0.02),
	item("Jingle", "pet", 2000, nil, nil),
	-- (petAccessories) a face and a back accessory, looks only, sold only while that switch is on
	item("SnowGoggles", "face", 700, nil, nil, ChristmasRules.ACCESSORY_FLAG),
	item("CozyCape", "back", 900, nil, nil, ChristmasRules.ACCESSORY_FLAG),
}) :: { Item }

-- (petAccessories) Whether `entry` is in the shop now: an item with no flag always, one with a flag while `isOn` says
-- that switch is on (no `isOn`: off). An item already owned stays owned and worn whatever this says.
function ChristmasRules.offered(entry: Item, isOn: ((string) -> boolean)?): boolean
	if entry.flag == nil then
		return true
	end
	return isOn ~= nil and isOn(entry.flag :: string)
end

-- What one bells day holds in the save (bellsDay): the UTC day number, bells earned that day, whether its gift was
-- taken, how many event days were played and how many presents were given. (snowCrate, issue 2673) `part`: the part
-- bell the Snow pets' bonus left over, 0 to under 1, kept from day to day; an old server drops it (a part bell lost).
export type Day = {
	day: number,
	earned: number,
	gift: boolean,
	played: number,
	presents: number,
	part: number?,
}

local DAY = 86400

function ChristmasRules.dayOf(now: number): number
	return now // DAY
end

-- `base` moved by the shift `raw`, only when `isStudio` or `gameId` is the dev experience. A value that is not a
-- finite number is ignored. Pure, for the specs.
function ChristmasRules.shifted(
	base: number,
	raw: unknown,
	gameId: number,
	devGameId: number,
	isStudio: boolean
): number
	local allowed = isStudio or (devGameId ~= 0 and gameId == devGameId)
	if not allowed or type(raw) ~= "number" then
		return base
	end
	local shift = raw :: number
	if shift ~= shift or shift == math.huge or shift == -math.huge then
		return base
	end
	return base + math.floor(shift)
end

-- The event clock for services: os.time() plus the dev test shift (never on live).
function ChristmasRules.now(): number
	return ChristmasRules.clock(os.time())
end

-- `base` moved by the dev test shift (never on live): the Cat Pass seasons use it on the server's time (issue 4769).
function ChristmasRules.clock(base: number): number
	local raw: unknown = Workspace:GetAttribute(ChristmasRules.SHIFT_ATTRIBUTE)
	if raw == nil then
		return base
	end
	return ChristmasRules.shifted(
		base,
		raw,
		Products.currentGame(),
		Products.DEV_GAME_ID,
		RunService:IsStudio()
	)
end

-- Whether the dev test shift `raw` moves the clock (the rules of `shifted`). Pure, for the specs. (issue 2967)
function ChristmasRules.shiftSet(
	raw: unknown,
	gameId: number,
	devGameId: number,
	isStudio: boolean
): boolean
	return ChristmasRules.shifted(0, raw, gameId, devGameId, isStudio) ~= 0
end

-- Whether the event clock is shifted for a test now. Nothing that stays in a save for good (bells to coins at the end)
-- runs while it is, so a tester's save is not settled on a borrowed date.
function ChristmasRules.clockShifted(): boolean
	return ChristmasRules.shiftSet(
		Workspace:GetAttribute(ChristmasRules.SHIFT_ATTRIBUTE),
		Products.currentGame(),
		Products.DEV_GAME_ID,
		RunService:IsStudio()
	)
end

-- (bellsGone) Whether the event is taken out. `isOn` (a test) reads the switches; LiveFlags otherwise.
function ChristmasRules.gone(isOn: ((flag: string) -> boolean)?): boolean
	local read = isOn or LiveFlags.isOn
	return read(ChristmasRules.GONE_FLAG) and read(ChristmasRules.CRATE_FLAG)
end

-- Whether the event may run at all, whatever the date: its switch on and not taken out.
function ChristmasRules.on(isOn: ((flag: string) -> boolean)?): boolean
	return (isOn or LiveFlags.isOn)(ChristmasRules.FLAG) and not ChristmasRules.gone(isOn)
end

-- Whether the event runs at `now` with the switch `on`.
function ChristmasRules.running(on: boolean, now: number): boolean
	return on and now >= ChristmasRules.START and now < ChristmasRules.FINISH
end

-- Whether the event has ended at `now` (for the bells to coins turn).
function ChristmasRules.ended(now: number): boolean
	return now >= ChristmasRules.FINISH
end

-- The item with id `id`, or nil.
function ChristmasRules.itemOf(id: unknown): Item?
	if type(id) ~= "string" then
		return nil
	end
	for _, entry in ChristmasRules.ITEMS do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

-- A save's bells day, cleaned, moved to today: a new day keeps played and presents, counts today as played and
-- starts earned and gift again.
function ChristmasRules.today(raw: unknown, now: number): Day
	local today = ChristmasRules.dayOf(now)
	local old: { [string]: any } = if type(raw) == "table" then raw :: any else {}
	local played = if type(old.played) == "number" then math.max(0, math.floor(old.played)) else 0
	local presents = if type(old.presents) == "number"
		then math.max(0, math.floor(old.presents))
		else 0
	local part = if type(old.part) == "number" and old.part == old.part
		then math.clamp(old.part, 0, 0.999)
		else 0
	if old.day == today then
		return {
			day = today,
			earned = if type(old.earned) == "number" then math.max(0, old.earned) else 0,
			gift = old.gift == true,
			played = math.max(1, played),
			presents = presents,
			part = part,
		}
	end
	return {
		day = today,
		earned = 0,
		gift = false,
		played = played + 1,
		presents = presents,
		part = part,
	}
end

-- Bells `wanted` from a task, after today's cap: what may be added now.
function ChristmasRules.capped(day: Day, wanted: number): number
	return math.max(0, math.min(wanted, ChristmasRules.DAILY_CAP - day.earned))
end

-- (snowCrate, issue 2673) Bells `wanted` from a task with the Snow pets' `share` on top (PerkRules.bells, 0.4 at
-- most), after today's cap: the whole bells to add now, and the day's part bell after it. The fraction is kept in
-- the part bell, so +10% on a 3 bell wash adds up instead of being lost. The cap never moves: once the day is full
-- nothing is added and the part bell empties. Pure; the caller writes `part` into the day.
function ChristmasRules.withBells(day: Day, wanted: number, share: number): (number, number)
	local bonus = if share == share and share > 0 then share else 0
	local total = math.max(0, wanted) * (1 + bonus) + (day.part or 0)
	local whole = math.floor(total + 1e-9)
	local amount = ChristmasRules.capped(day, whole)
	if amount < whole then
		return amount, 0
	end
	return amount, math.clamp(total - whole, 0, 0.999)
end

-- (switch snowCrate, issue 2673; spec features/snow-crate.md) The Snow Crate's row at the Event Booth: SNOW_PRICE
-- bells each, at most SNOW_MAX an event (the save's bellsSnow). Bells only; no Robux path reaches it.
ChristmasRules.SNOW_PRICE = 500
ChristmasRules.SNOW_MAX = 4
ChristmasRules.SNOW_REMOTE = "BuySnowCrate"
ChristmasRules.SNOW_ATTRIBUTE = "BellsSnow" -- Player attribute: Snow Crates bought this event, nil while none can be

ChristmasRules.SNOW_NO_CAP_FLAG = "snowNoCap" -- (issue 3751) no cap on Snow Crate buys: as many as the bells pay for
ChristmasRules.SNOW_COUNT_MAX = 1000000 -- with no cap, a sanity bound on the saved count only

-- The save's Snow Crates bought this event, cleaned: a whole number 0 to SNOW_MAX, or to SNOW_COUNT_MAX with
-- `noCap` (switch snowNoCap), so a count past 4 is kept.
function ChristmasRules.snowBought(raw: unknown, noCap: boolean?): number
	if type(raw) ~= "number" or raw ~= raw then
		return 0
	end
	local top = if noCap then ChristmasRules.SNOW_COUNT_MAX else ChristmasRules.SNOW_MAX
	return math.clamp(math.floor(raw), 0, top)
end

-- Whether a Snow Crate buy may go ahead: the event running, fewer than SNOW_MAX bought (no count limit with `noCap`,
-- switch snowNoCap) and bells enough.
function ChristmasRules.canBuySnow(
	running: boolean,
	bells: number,
	bought: number,
	noCap: boolean?
): boolean
	local room = noCap == true or bought < ChristmasRules.SNOW_MAX
	return running and room and bells >= ChristmasRules.SNOW_PRICE
end

-- How many presents a bells day has earned in all (days 7, 14 and 21 of play), less those given: waiting ones.
function ChristmasRules.presentsWaiting(day: Day): number
	local earned = 0
	for _, at in ChristmasRules.PRESENT_DAYS do
		if day.played >= at then
			earned += 1
		end
	end
	return math.max(0, earned - day.presents)
end

-- The items a present may be: the cheapest PRESENT_CHOICES the player does not own, in shop order for a tie.
-- (petAccessories) `isOn` as in `offered`: an item not in the shop is never a present.
function ChristmasRules.presentChoices(owned: { string }, isOn: ((string) -> boolean)?): { Item }
	local left = {}
	for _, entry in ChristmasRules.ITEMS do
		if not table.find(owned, entry.id) and ChristmasRules.offered(entry, isOn) then
			table.insert(left, entry)
		end
	end
	table.sort(left, function(a: Item, b: Item)
		if a.price ~= b.price then
			return a.price < b.price
		end
		return (table.find(ChristmasRules.ITEMS, a) or 0)
			< (table.find(ChristmasRules.ITEMS, b) or 0)
	end)
	local out = {}
	for i = 1, math.min(ChristmasRules.PRESENT_CHOICES, #left) do
		table.insert(out, left[i])
	end
	return out
end

-- (switch presentsAtEnd, issue 2966) After FINISH a present can no longer be claimed at the booth, so the presents
-- still waiting in the save's bells day `raw` (read as saved, no new day counted) are paid as bells at the end, then
-- turned into coins with the rest: each one at the price of the item it would have been (the cheapest not owned, a
-- new one each), or the cheapest item when every item is owned. Returns the bells and how many presents that was.
-- (petAccessories) `isOn` as in `offered`: only items in the shop are counted.
function ChristmasRules.presentsBells(
	raw: unknown,
	owned: { string },
	isOn: ((string) -> boolean)?
): (number, number)
	local old: { [string]: any } = if type(raw) == "table" then raw :: any else {}
	local day: Day = {
		day = 0,
		earned = 0,
		gift = false,
		played = if type(old.played) == "number" then math.max(0, math.floor(old.played)) else 0,
		presents = if type(old.presents) == "number"
			then math.max(0, math.floor(old.presents))
			else 0,
	}
	local waiting = ChristmasRules.presentsWaiting(day)
	if waiting <= 0 then
		return 0, 0
	end
	local cheapest = math.huge
	local left: { number } = {}
	for _, entry in ChristmasRules.ITEMS do
		if not ChristmasRules.offered(entry, isOn) then
			continue
		end
		cheapest = math.min(cheapest, entry.price)
		if not table.find(owned, entry.id) then
			table.insert(left, entry.price)
		end
	end
	table.sort(left)
	local bells = 0
	for i = 1, waiting do
		bells += left[i] or cheapest
	end
	return bells, waiting
end

-- A clean owned list: known item ids, once each.
function ChristmasRules.cleanOwned(raw: unknown): { string }
	local out = {}
	if type(raw) == "table" then
		for _, id in raw :: { unknown } do
			local entry = ChristmasRules.itemOf(id)
			if entry and not table.find(out, entry.id) then
				table.insert(out, entry.id)
			end
		end
	end
	return out
end

-- (issue 2235) Where each owned item came from, kept in the save's bellsSource by item id: "bells" (the bells shop or
-- a bells roll), "present" (a day 7, 14 or 21 present), "shards" (bought with shards from bells rolls), "pass" (the
-- Christmas Pass's free track, issue 2207), "crate" (a Cosmetic Crate, issue 4743) or "robux" (a Robux snow globe roll, shards that came from Robux rolls, or
-- the Christmas Pass's paid track). Only the server writes it; the client never sends one.
-- An owned item with no entry counts as "bells": every item owned before this field existed came from bells or a
-- present, as Robux rolls had not started. An item from Robux keeps its look but adds nothing to the collection luck
-- (CollectionRules.count), so that luck is never sold. Getting it again from a non-Robux source (a bells roll landing
-- on it) changes the source to that one (`upgraded`); a Robux source never replaces another one.
export type Source = string
ChristmasRules.SOURCES =
	table.freeze({ "bells", "present", "shards", "pass", "crate", "robux" }) :: { Source }
ChristmasRules.PAID = "robux"

-- A clean source map: known item ids to known sources. Anything else is dropped, so it reads as "bells".
function ChristmasRules.cleanSources(raw: unknown): { [string]: Source }
	local out: { [string]: Source } = {}
	if type(raw) == "table" then
		for id, source in raw :: { [unknown]: unknown } do
			local entry = ChristmasRules.itemOf(id)
			if
				entry
				and type(source) == "string"
				and table.find(ChristmasRules.SOURCES, source)
			then
				out[entry.id] = source
			end
		end
	end
	return out
end

-- (switch keepPaidItems, issue 2963) What the save's bellsItems and bellsSource are written back as: `owned` or
-- `sources` (what this server knows, cleaned) plus the entries of the stored `raw` this server does not know, an item
-- from a newer publish, which a write of the clean list alone would erase. `keepOwned` returns a new list (`owned`
-- itself, which the caller may send to the client, is not changed); `keepSources` adds to `sources` and returns it.
local function known(id: string): boolean
	return ChristmasRules.itemOf(id) ~= nil
end

function ChristmasRules.keepOwned(owned: { string }, raw: unknown): { string }
	return SaveKeep.keepIds(owned, raw, known)
end

function ChristmasRules.keepSources(
	sources: { [string]: Source },
	raw: unknown
): { [string]: Source }
	return SaveKeep.putBack(sources, raw, function(id: string, source: unknown): boolean
		return id ~= "" and type(source) == "string" and not known(id)
	end)
end

-- Where owned item `id` came from, by `sources` (a clean map): "bells" when it has no entry.
function ChristmasRules.sourceOf(sources: { [string]: Source }, id: string): Source
	return sources[id] or "bells"
end

-- The items of `owned` that did not come from Robux: the ones the collection counts and whose buffs apply.
function ChristmasRules.earnedOwned(owned: { string }, sources: { [string]: Source }): { string }
	local out = {}
	for _, id in owned do
		if ChristmasRules.sourceOf(sources, id) ~= ChristmasRules.PAID then
			table.insert(out, id)
		end
	end
	return out
end

-- The source item `id` has after it is got from `source`, `had` being whether it was owned already: a new item takes
-- `source`; an owned Robux item takes any other source; anything else keeps what it had.
function ChristmasRules.upgraded(
	sources: { [string]: Source },
	id: string,
	had: boolean,
	source: Source
): Source
	local was = ChristmasRules.sourceOf(sources, id)
	if not had or (was == ChristmasRules.PAID and source ~= ChristmasRules.PAID) then
		return source
	end
	return was
end

-- Whether a buy of `id` may go ahead: the event running, a known item not owned, and bells enough.
function ChristmasRules.canBuy(
	running: boolean,
	id: unknown,
	owned: { string },
	bells: number,
	isOn: ((string) -> boolean)?
): boolean
	local entry = ChristmasRules.itemOf(id)
	return running
		and entry ~= nil
		and ChristmasRules.offered(entry, isOn)
		and not table.find(owned, entry.id)
		and bells >= entry.price
end

-- The buffs owned items add, by PerkRules key, as fractions.
function ChristmasRules.buffs(owned: { string }): { [string]: number }
	local out: { [string]: number } = {}
	for _, id in owned do
		local entry = ChristmasRules.itemOf(id)
		if entry and entry.buff and entry.amount then
			out[entry.buff] = (out[entry.buff] or 0) + entry.amount
		end
	end
	return out
end

return table.freeze(ChristmasRules)
