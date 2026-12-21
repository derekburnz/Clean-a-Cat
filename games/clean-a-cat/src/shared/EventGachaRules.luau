--!strict
-- EventGachaRules: the Winter Bells snow globe rolls (issue 2194, spec docs/design/clean-a-cat/features/event-gacha.md).
-- One roll gives one of the 11 Winter Bells items (ChristmasRules.ITEMS) with the chances in POOL, shown in full
-- before any roll. Bells and Robux rolls use the very same `rollOne`; the payment never reaches it, so the odds are
-- equal. Pity: a Legendary is sure at least once each PITY rolls, counted on the server in the save. An item already
-- owned becomes SHARDS[rarity] shards, and shards buy the FEATURED items. Items are look only here: no buffs.
-- Behind the switch eventGacha (with christmasEvent); Robux rolls behind eventGachaRobux too. Pure, so
-- tests/specs/EventGachaRules.spec.luau covers it.
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local EventGachaRules = {}

EventGachaRules.FLAG = "eventGacha"
EventGachaRules.ROBUX_FLAG = "eventGachaRobux"

export type Rarity = string -- "Rare", "Epic" or "Legendary"
EventGachaRules.RARITIES = table.freeze({ "Rare", "Epic", "Legendary" }) :: { Rarity }
-- Each rarity's whole chance, in percent; each item in it gets an even share.
EventGachaRules.RARITY_CHANCE =
	table.freeze({ Rare = 75, Epic = 20, Legendary = 5 }) :: { [string]: number }

-- Item id (a ChristmasRules item) to its rarity.
EventGachaRules.POOL = table.freeze({
	SantaHat = "Rare",
	KnitScarf = "Rare",
	Wreath = "Rare",
	StringLights = "Rare",
	ReindeerAntlers = "Rare",
	SnowyRoof = "Rare",
	ElfHat = "Epic",
	SnowflakeCollar = "Epic",
	LitTree = "Epic",
	GingerbreadCounter = "Legendary",
	Jingle = "Legendary",
}) :: { [string]: Rarity }

-- (switch jingleEpic, issue 2970) Jingle is an Epic pet everywhere else (CrateRules.GIFT_PETS, its perk, the shop
-- card), so with the switch on the snow globe rolls it as an Epic too: the Epic group's 20% is shared by four, the
-- Legendary group's 5% is the Gingerbread counter alone, and a duplicate Jingle gives Epic shards. Its featured shard
-- price stays. The pity still gives a Legendary. Read through rarityOf, so the odds shown and the roll always agree.
EventGachaRules.JINGLE_FLAG = "jingleEpic"
EventGachaRules.JINGLE_EPIC = "Jingle"

-- The rarity of item `id` in the snow globe, or nil when it is not in the pool. `epic` (a test) answers for the
-- switch jingleEpic; the switch is read otherwise.
function EventGachaRules.rarityOf(id: string, epic: boolean?): Rarity?
	local on = if epic ~= nil then epic else LiveFlags.isOn(EventGachaRules.JINGLE_FLAG)
	if on and id == EventGachaRules.JINGLE_EPIC then
		return "Epic"
	end
	return EventGachaRules.POOL[id]
end

-- The pool in a fixed order (the order of ChristmasRules.ITEMS is not used: rarity first, then this list).
EventGachaRules.ORDER = table.freeze({
	"SantaHat",
	"KnitScarf",
	"Wreath",
	"StringLights",
	"ReindeerAntlers",
	"SnowyRoof",
	"ElfHat",
	"SnowflakeCollar",
	"LitTree",
	"GingerbreadCounter",
	"Jingle",
}) :: { string }

EventGachaRules.SIZES = table.freeze({ 1, 5, 10 }) :: { number }
EventGachaRules.BELLS = table.freeze({ [1] = 100, [5] = 475, [10] = 900 }) :: { [number]: number }
-- Developer product keys (Products.IDS) for the Robux rolls, by size.
EventGachaRules.PRODUCTS =
	table.freeze({ [1] = "GachaOne", [5] = "GachaFive", [10] = "GachaTen" }) :: { [number]: string }

EventGachaRules.PITY = 20 -- a Legendary is sure on the roll that would make this many without one
EventGachaRules.SHARDS =
	table.freeze({ Rare = 10, Epic = 25, Legendary = 60 }) :: { [string]: number }
-- Items shards buy at the booth, with their price in shards, in their order on the card.
-- (petAccessories, issue 2995) The two Winter Bells pet accessories are featured too while that switch is on: never
-- rolled (not in POOL, so the odds are unchanged), only bought with shards, which also gives shards a use once every
-- rolled item is owned (gachaAllOwned).
export type FeaturedItem = { id: string, shards: number, flag: string? }
EventGachaRules.ACCESSORY_FLAG = "petAccessories"
EventGachaRules.FEATURED = table.freeze({
	{ id = "Jingle", shards = 300 },
	{ id = "GingerbreadCounter", shards = 300 },
	{ id = "LitTree", shards = 120 },
	{ id = "SnowGoggles", shards = 100, flag = EventGachaRules.ACCESSORY_FLAG },
	{ id = "CozyCape", shards = 150, flag = EventGachaRules.ACCESSORY_FLAG },
}) :: { FeaturedItem }

-- The featured items on the card now: those with no flag, and those whose switch is on. `isOn` (a test) reads the
-- switches; LiveFlags otherwise.
function EventGachaRules.featuredNow(isOn: ((string) -> boolean)?): { FeaturedItem }
	local read = isOn or LiveFlags.isOn
	local out: { FeaturedItem } = {}
	for _, entry in EventGachaRules.FEATURED do
		if entry.flag == nil or read(entry.flag :: string) then
			table.insert(out, entry)
		end
	end
	return out
end

-- What the save keeps (save.bellsGacha): rolls made, rolls since the last Legendary and shards held. (issue 2235)
-- `paid` is the part of `shards` that came from Robux rolls: a shards buy spends the other shards first, and one that
-- needs paid shards gives an item recorded as from Robux, so the collection luck never comes from Robux this way either.
-- (issue 2243) `free` counts the free roll tokens from the Christmas Pass's free track: an x1 roll spends one before
-- any bells, with the same rollOne; left at the event's end, each turns into FREE_BELLS bells' worth of coins.
-- (globeGift, issue 3752) `gift` is true once the one welcome free roll was given, so it never comes twice.
export type State = {
	rolls: number,
	pity: number,
	shards: number,
	paid: number,
	free: number,
	gift: boolean,
}

EventGachaRules.FREE_MAX = 10 -- the free tokens a save may hold (the pass gives 3 in all)
EventGachaRules.FREE_BELLS = EventGachaRules.BELLS[1] -- a token's worth at the event's end, in bells

export type Odds = { id: string, rarity: Rarity, percent: number }

-- A result of one roll: the item, its rarity, whether it was new and the shards it gave as a duplicate.
export type Result = { id: string, rarity: Rarity, new: boolean, shards: number, sure: boolean }

local function count(raw: unknown): number
	return if type(raw) == "number" and raw == raw then math.max(0, math.floor(raw)) else 0
end

-- A save's gacha state, cleaned.
function EventGachaRules.clean(raw: unknown): State
	local old: { [string]: unknown } = if type(raw) == "table" then raw :: any else {}
	local shards = count(old.shards)
	return {
		rolls = count(old.rolls),
		pity = math.min(count(old.pity), EventGachaRules.PITY - 1),
		shards = shards,
		paid = math.min(count(old.paid), shards),
		free = math.min(count(old.free), EventGachaRules.FREE_MAX),
		gift = old.gift == true,
	}
end

-- (issue 2243) Adds `tokens` free rolls, up to FREE_MAX. Returns how many were added.
function EventGachaRules.addFree(state: State, tokens: number): number
	local added = math.clamp(math.floor(tokens), 0, EventGachaRules.FREE_MAX - state.free)
	state.free += added
	return added
end

EventGachaRules.GIFT_FLAG = "globeGift" -- (issue 3752) one free roll per player, once

-- (globeGift, issue 3752) The welcome free roll: one free token and `gift` set, once per save. Returns whether it was
-- given; not when already given or when the save holds FREE_MAX tokens (it waits, and comes once there is room).
function EventGachaRules.giveWelcome(state: State): boolean
	if state.gift or EventGachaRules.addFree(state, 1) <= 0 then
		return false
	end
	state.gift = true
	return true
end

-- Spends one free roll when there is one. Returns whether it did.
function EventGachaRules.takeFree(state: State): boolean
	if state.free <= 0 then
		return false
	end
	state.free -= 1
	return true
end

-- The free rolls left, as bells for the event's end payout, and none left after. Returns the bells.
function EventGachaRules.cashFree(state: State): number
	local bells = state.free * EventGachaRules.FREE_BELLS
	state.free = 0
	return bells
end

-- Roll size `raw` when it is 1, 5 or 10, else nil.
function EventGachaRules.size(raw: unknown): number?
	if type(raw) == "number" and table.find(EventGachaRules.SIZES, raw) then
		return raw
	end
	return nil
end

-- The ids of rarity `rarity`, in ORDER. `epic` as in rarityOf.
function EventGachaRules.idsOf(rarity: string, epic: boolean?): { string }
	local out = {}
	for _, id in EventGachaRules.ORDER do
		if EventGachaRules.rarityOf(id, epic) == rarity then
			table.insert(out, id)
		end
	end
	return out
end

-- Every item with its chance in percent, Rare first and Legendary last. The roll reads this same list. `epic` as
-- in rarityOf.
function EventGachaRules.odds(epic: boolean?): { Odds }
	local out = {}
	for _, rarity in EventGachaRules.RARITIES do
		local ids = EventGachaRules.idsOf(rarity, epic)
		for _, id in ids do
			table.insert(
				out,
				{ id = id, rarity = rarity, percent = EventGachaRules.RARITY_CHANCE[rarity] / #ids }
			)
		end
	end
	return out
end

-- A chance as the card shows it: up to 4 decimals, no trailing zeros ("12.5%", "6.6667%").
function EventGachaRules.percentText(percent: number): string
	local text = string.format("%.4f", percent):gsub("0+$", ""):gsub("%.$", "")
	return text .. "%"
end

-- Rolls left until the sure Legendary, counting the sure one (20 on a fresh save, 1 when the next roll is sure).
function EventGachaRules.sureIn(state: State): number
	return EventGachaRules.PITY - state.pity
end

-- One roll with the switch jingleEpic given as `epic` (a test), or read when nil. Never anything about the payment.
function EventGachaRules.rollOneWith(
	state: State,
	owned: { string },
	random: () -> number,
	epic: boolean?
): Result
	local on = if epic ~= nil then epic else LiveFlags.isOn(EventGachaRules.JINGLE_FLAG)
	local sure = state.pity + 1 >= EventGachaRules.PITY
	local id: string
	if sure then
		local ids = EventGachaRules.idsOf("Legendary", on)
		id = ids[math.clamp(math.floor(random() * #ids) + 1, 1, #ids)]
	else
		local list = EventGachaRules.odds(on)
		local pick = random() * 100
		local total = 0
		id = list[#list].id
		for _, entry in list do
			total += entry.percent
			if pick < total then
				id = entry.id
				break
			end
		end
	end
	local rarity = EventGachaRules.rarityOf(id, on) or "Rare"
	state.rolls += 1
	state.pity = if rarity == "Legendary" then 0 else state.pity + 1
	local new = not table.find(owned, id)
	local shards = 0
	if new then
		table.insert(owned, id)
	else
		shards = EventGachaRules.SHARDS[rarity]
		state.shards += shards
	end
	return { id = id, rarity = rarity, new = new, shards = shards, sure = sure }
end

-- One roll. `random()` returns a number in [0, 1). Changes `state` (rolls, pity, shards) and `owned` (adds a new id),
-- and returns what came out.
function EventGachaRules.rollOne(state: State, owned: { string }, random: () -> number): Result
	return EventGachaRules.rollOneWith(state, owned, random, nil)
end

-- `size` rolls, one by one, so the pity counts inside a x10 too.
function EventGachaRules.roll(
	state: State,
	owned: { string },
	size: number,
	random: () -> number
): { Result }
	local out = {}
	for _ = 1, size do
		table.insert(out, EventGachaRules.rollOne(state, owned, random))
	end
	return out
end

-- A new item that could not be given (Jingle when the pet list refuses it) counts as a duplicate instead: its
-- rarity's shards, so a paid roll always gives something (Review-QA on PR 2209). Changes `result` and `state`.
function EventGachaRules.asShards(state: State, result: Result)
	if not result.new then
		return
	end
	result.new = false
	result.shards = EventGachaRules.SHARDS[result.rarity] or 0
	state.shards += result.shards
end

-- The shard price of featured item `id`, or nil when it is not featured.
function EventGachaRules.featuredPrice(id: unknown, isOn: ((string) -> boolean)?): number?
	for _, entry in EventGachaRules.featuredNow(isOn) do
		if entry.id == id then
			return entry.shards
		end
	end
	return nil
end

-- (issue 2235) After Robux rolls: the shards they added (`before` = the shards held before them) are paid shards.
function EventGachaRules.markPaid(state: State, before: number)
	state.paid = math.min(state.paid + math.max(0, state.shards - before), state.shards)
end

-- Whether spending `price` shards needs some paid ones: the other shards go first.
function EventGachaRules.needsPaid(state: State, price: number): boolean
	return price > state.shards - state.paid
end

-- Takes `price` shards, the ones not from Robux first. Returns whether any paid shards were spent.
function EventGachaRules.spend(state: State, price: number): boolean
	local free = state.shards - state.paid
	local usedPaid = price > free
	if usedPaid then
		state.paid = math.max(0, state.paid - (price - free))
	end
	state.shards = math.max(0, state.shards - price)
	return usedPaid
end

-- Whether a shard buy of `id` may go ahead: featured, not owned and shards enough.
-- (switch gachaAllOwned, issue 2958) Whether `owned` holds every item in the pool: a roll then gives only shards, and
-- shards buy only items already owned, so the server takes no bells, free roll or Robux for it.
function EventGachaRules.allOwned(owned: { string }): boolean
	for _, id in EventGachaRules.ORDER do
		if table.find(owned, id) == nil then
			return false
		end
	end
	return true
end

function EventGachaRules.canBuyWithShards(
	id: unknown,
	owned: { string },
	state: State,
	isOn: ((string) -> boolean)?
): boolean
	local price = EventGachaRules.featuredPrice(id, isOn)
	return price ~= nil and not table.find(owned, id :: string) and state.shards >= price
end

return table.freeze(EventGachaRules)
