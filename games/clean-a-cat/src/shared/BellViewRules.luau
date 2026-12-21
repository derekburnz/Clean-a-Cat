--!strict
-- BellViewRules: what the Winter Bells screens show (switch christmasEvent, issue 2051, Design-Agent's christmas-bells
-- spec). The HUD bell pill (HUD/BellPill) beside the coins: the player's bells and a bar that fills with today's
-- bells to ChristmasRules.DAILY_CAP, with a moon when full. A tap on it opens the Event Booth window
-- (UI/EventBoothWindow): the daily gift, a waiting day 7, 14 or 21 present, and the shop of ChristmasRules.ITEMS,
-- each a picture, a bell price and its buff as a picture and a number. Bells are never sold, so nothing here shows
-- Robux. Pure, so tests/specs/BellViewRules.spec.luau covers it.
-- (collectionBonus, issue 2191) With that switch on an item has no buff of its own: an outfit or look's tile shows
-- what it adds to the collection bonus (CollectionRules.PER_ITEM, the luck picture), the pet its star as before.
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local CollectionRules = require(script.Parent:WaitForChild("CollectionRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local BellViewRules = {}

BellViewRules.FLAG = ChristmasRules.FLAG
BellViewRules.WINDOW = "EventBooth"
BellViewRules.TITLE = "Winter Bells"
BellViewRules.BELL_ICON = "WinterBell" -- the HUD bell (Icons)
BellViewRules.MOON_ICON = "Moon" -- today's bar is full: come back tomorrow
BellViewRules.GIFT_ICON = "Gift"
BellViewRules.PRESENT_ICON = "Gift" -- a day 7, 14 or 21 present
BellViewRules.CALENDAR_ICON = "Calendar"
BellViewRules.OWNED_ICON = "Check"

-- The buff's picture, by ChristmasRules buff key.
BellViewRules.BUFF_ICON = table.freeze({
	washCoins = "Coins",
	tips = "Coins", -- the jar is gone from the game (issue 2401)
	rarer = "Sparkle",
	patience = "Heart",
	helperSpeed = "Helper",
}) :: { [string]: string }

-- What a screen reader says for a buff.
BellViewRules.BUFF_SAY = table.freeze({
	washCoins = "wash coins",
	tips = "tips",
	rarer = "rare customers",
	patience = "patience",
	helperSpeed = "faster helpers",
}) :: { [string]: string }

-- What a screen reader says for an item.
BellViewRules.NAMES = table.freeze({
	SantaHat = "Santa hat",
	KnitScarf = "Knit scarf",
	ReindeerAntlers = "Reindeer antlers",
	ElfHat = "Elf hat",
	SnowflakeCollar = "Snowflake collar",
	Wreath = "Wreath",
	StringLights = "String lights",
	SnowyRoof = "Snowy roof",
	LitTree = "Lit tree",
	GingerbreadCounter = "Gingerbread counter",
	Jingle = "Jingle, an Epic pet",
	SnowGoggles = "Snow goggles", -- (petAccessories)
	CozyCape = "Cozy cape",
}) :: { [string]: string }

export type Pill = {
	shown: boolean,
	text: string, -- the bells, "1,240"
	fill: number, -- today's bar, 0 to 1
	full: boolean, -- today's bar is full: the moon shows
	ready: boolean, -- the gift or a present waits at the booth: a dot on the pill
}

export type Row = {
	id: string,
	icon: string, -- the item's picture (Icons)
	say: string,
	price: number,
	priceText: string, -- "1,000"
	buffIcon: string?,
	buffText: string?, -- "+2%"
	owned: boolean,
	afford: boolean,
	pet: boolean,
}

-- "1,240": whole numbers with commas, 0 for anything else.
function BellViewRules.format(value: unknown): string
	local n = if type(value) == "number"
			and value == value
			and value > 0
		then math.floor(math.min(value, 1e12))
		else 0
	local text = tostring(n)
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

-- The pill: shown only while the event runs (the switch on, the Workspace's ChristmasOn true) and the server has
-- sent the player's bells (Player attribute Bells, a number). `today` is the Player attribute BellsToday.
function BellViewRules.pill(
	on: boolean,
	running: unknown,
	bells: unknown,
	today: unknown,
	gift: unknown,
	present: unknown
): Pill
	local shown = on and running == true and type(bells) == "number"
	local earned = if type(today) == "number" then math.max(0, today) else 0
	local fill = math.clamp(earned / ChristmasRules.DAILY_CAP, 0, 1)
	return {
		shown = shown,
		text = BellViewRules.format(bells),
		fill = fill,
		full = fill >= 1,
		ready = shown and (gift == true or present == true),
	}
end

-- An item's picture name in Icons: "Bells" .. its id.
function BellViewRules.icon(id: string): string
	return `Bells{id}`
end

-- "+2%" for a buff of 0.02; nil for none.
function BellViewRules.buffText(amount: number?): string?
	if amount == nil or amount <= 0 then
		return nil
	end
	return `+{math.floor(amount * 100 + 0.5)}%`
end

-- A clean owned list from the BellItems remote.
function BellViewRules.cleanOwned(raw: unknown): { string }
	return ChristmasRules.cleanOwned(raw)
end

local function rowOf(
	item: ChristmasRules.Item,
	owned: { string },
	bells: number,
	collection: boolean?
): Row
	local has = table.find(owned, item.id) ~= nil
	local buff = item.buff
	local amount = item.amount
	if collection then
		local counts = CollectionRules.bellCounts(item.id)
		buff = if counts then CollectionRules.PERK else nil
		amount = if counts then CollectionRules.PER_ITEM else nil
	end
	return {
		id = item.id,
		icon = BellViewRules.icon(item.id),
		say = BellViewRules.NAMES[item.id] or item.id,
		price = item.price,
		priceText = BellViewRules.format(item.price),
		buffIcon = if buff then BellViewRules.BUFF_ICON[buff] else nil,
		buffText = if collection and amount
			then CollectionRules.percent(amount)
			else BellViewRules.buffText(amount),
		owned = has,
		afford = not has and bells >= item.price,
		pet = item.kind == "pet",
	}
end

-- The shop's rows in ChristmasRules.ITEMS order, each with whether it is owned and whether the bells cover it.
-- `collection` is the switch collectionBonus.
function BellViewRules.rows(owned: { string }, bells: unknown, collection: boolean?): { Row }
	local have = if type(bells) == "number" then bells else 0
	local out = {}
	for _, item in ChristmasRules.ITEMS do
		-- (petAccessories) an item with its own switch is listed only while that switch is on
		if ChristmasRules.offered(item, LiveFlags.isOn) then
			table.insert(out, rowOf(item, owned, have, collection))
		end
	end
	return out
end

-- (switch snowCrate, issue 2674; spec features/snow-crate.md) The Snow Crate's row in the booth: its picture, the
-- chance of an Epic or better, how many of SNOW_MAX were bought this event as crate pictures ("2 of 4", never a
-- hurry), and its price in bells, or a tick once all are bought. The odds button sits beside it, so the full chance
-- list is one tap away before any buy. Bells only: no Robux path reaches it.
export type SnowRow = {
	icon: string, -- the crate's picture (CrateRules.icon)
	bought: number, -- this event, 0 to max
	max: number,
	full: boolean, -- all bought: a tick, no price
	capped: boolean, -- (snowNoCap, issue 3751) false: no "N of 4" line, never full
	priceText: string, -- "500"
	afford: boolean,
	rare: string, -- "Epic+ 12%"
	say: string, -- what a screen reader says
}

-- The row, or nil while it is not offered: `on` is the switch snowCrate, `shown` the pill's (the event running and
-- the bells sent), `bought` the Player attribute BellsSnow, `bells` the Player attribute Bells. `icon` and `rare`
-- come from the crate's own rules (CrateRules.icon, CrateShelfRules.rareChance), so the row and the card agree.
function BellViewRules.snow(
	on: boolean,
	shown: boolean,
	bought: unknown,
	bells: unknown,
	icon: string,
	rare: string,
	noCap: boolean?
): SnowRow?
	if not (on and shown and type(bought) == "number") then
		return nil
	end
	local count = ChristmasRules.snowBought(bought, noCap)
	local have = if type(bells) == "number" then bells else 0
	local full = not noCap and count >= ChristmasRules.SNOW_MAX
	return {
		icon = icon,
		bought = count,
		max = ChristmasRules.SNOW_MAX,
		full = full,
		capped = not noCap,
		priceText = BellViewRules.format(ChristmasRules.SNOW_PRICE),
		afford = not full and have >= ChristmasRules.SNOW_PRICE,
		rare = `Epic+ {rare}`,
		say = if noCap
			then "Snow Crate"
			else `Snow Crate, {count} of {ChristmasRules.SNOW_MAX} bought`,
	}
end

-- The present's choices while one waits (Player attribute BellPresentReady), else none: the cheapest items not
-- owned, as the server picks them (ChristmasRules.presentChoices). Free, so `afford` is true.
function BellViewRules.presents(waiting: unknown, owned: { string }, collection: boolean?): { Row }
	local out = {}
	if waiting ~= true then
		return out
	end
	for _, item in ChristmasRules.presentChoices(owned, LiveFlags.isOn) do
		local row = rowOf(item, owned, math.huge, collection)
		row.afford = true
		table.insert(out, row)
	end
	return out
end

return table.freeze(BellViewRules)
