--!strict
-- GachaViewRules: what the snow globe window shows (switch eventGacha, issue 2194, event-gacha spec). The card: the
-- rarity chances in a row at the top, three roll cards (x1, x5, x10) each with its bell price and, where Robux rolls
-- are allowed, its Robux price, "Legendary pity in N" and the shards with the featured items they buy. The odds page:
-- every item with its own chance, under its rarity's heading, and the notes on pity, duplicates and equal odds.
-- Pure, so tests/specs/GachaViewRules.spec.luau covers it.
local BellViewRules = require(script.Parent:WaitForChild("BellViewRules"))
local EventGachaRules = require(script.Parent:WaitForChild("EventGachaRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local SaleRules = require(script.Parent:WaitForChild("SaleRules"))

local GachaViewRules = {}

GachaViewRules.FLAG = EventGachaRules.FLAG
GachaViewRules.WINDOW = "SnowGlobe"
GachaViewRules.TITLE = "Snow Globe"
GachaViewRules.GLOBE_ICON = "GachaGlobe"
GachaViewRules.SHARD_ICON = "GachaShard"
GachaViewRules.BELL_ICON = BellViewRules.BELL_ICON
GachaViewRules.NEW_ICON = "Sparkle"
GachaViewRules.LEGENDARY_ICON = "Crown"

-- A rarity's colour on chips, headings and result tiles (the crate's rarity colours).
GachaViewRules.COLOUR = table.freeze({
	Rare = "5AA9FF",
	Epic = "B36BFF",
	Legendary = "FFB020",
}) :: { [string]: string }

-- (switch oddsNormalRoll, issue 2999) The odds page's top line. The list is each item's chance on a normal roll: the
-- sure Legendary (every PITY rolls without one) is a roll of its own, so "on every roll" was a little off over many
-- rolls. The first note under the list already says when a Legendary is sure.
GachaViewRules.ODDS_HEAD_FLAG = "oddsNormalRoll"
GachaViewRules.ODDS_HEAD = "Chance of each item on every roll"
GachaViewRules.ODDS_HEAD_NORMAL = "Item chances on a normal roll"

-- `normal` (a test) answers for the switch; the switch is read otherwise.
function GachaViewRules.oddsHead(normal: boolean?): string
	local on = if normal ~= nil then normal else LiveFlags.isOn(GachaViewRules.ODDS_HEAD_FLAG)
	return if on then GachaViewRules.ODDS_HEAD_NORMAL else GachaViewRules.ODDS_HEAD
end

-- The notes under the odds page, in plain words.
GachaViewRules.NOTES = table.freeze({
	`A Legendary is sure at least once every {EventGachaRules.PITY} rolls.`,
	"An item you already have turns into shards. Shards buy the items at the bottom of the card.",
	"Bell rolls and Robux rolls have the same chances.",
	"Items only change how things look.",
}) :: { string }

export type Chip = { rarity: string, text: string, colour: string } -- "Rare 75%"
export type Roll = {
	size: number,
	label: string, -- "x10"
	bells: number,
	bellsText: string, -- "900"
	afford: boolean,
	off: string?, -- "10% off" on the bigger rolls
	robux: number?, -- the Robux price as Roblox gives it, nil while Robux rolls are not shown or not priced
	free: number?, -- (issue 2243) on the x1 card only: the free rolls held from the Christmas Pass, nil for none
}
export type OddsRow = { id: string, icon: string, say: string, rarity: string, text: string } -- "12.5%"
export type Featured = {
	id: string,
	icon: string,
	say: string,
	shards: number,
	owned: boolean,
	afford: boolean,
}
export type Shown = {
	id: string,
	icon: string,
	say: string,
	rarity: string,
	new: boolean,
	shards: number,
}

-- The rarity chips, Rare first.
function GachaViewRules.chips(): { Chip }
	local out = {}
	for _, rarity in EventGachaRules.RARITIES do
		table.insert(out, {
			rarity = rarity,
			text = `{rarity} {EventGachaRules.percentText(EventGachaRules.RARITY_CHANCE[rarity])}`,
			colour = GachaViewRules.COLOUR[rarity],
		})
	end
	return out
end

-- The three roll cards. `bells` is the player's bells; `prices` the Robux price by size, or nil for no Robux; `free`
-- the Christmas Pass's free rolls (issue 2243): while there are some, the x1 card rolls free, and needs no bells.
function GachaViewRules.rolls(
	bells: unknown,
	prices: { [number]: number }?,
	free: unknown?
): { Roll }
	local have = if type(bells) == "number" then bells else 0
	local tokens = if type(free) == "number" and free == free
		then math.clamp(math.floor(free), 0, EventGachaRules.FREE_MAX)
		else 0
	local out = {}
	for _, size in EventGachaRules.SIZES do
		local cost = EventGachaRules.BELLS[size]
		local full = EventGachaRules.BELLS[1] * size
		local off = SaleRules.shownPercent((full - cost) / full * 100) -- down to a multiple of 5 (issue 2863)
		local freeHere = if size == 1 and tokens > 0 then tokens else nil
		table.insert(out, {
			size = size,
			label = `x{size}`,
			bells = cost,
			bellsText = BellViewRules.format(cost),
			afford = freeHere ~= nil or have >= cost,
			off = if off > 0 then `{off}% off` else nil,
			robux = if prices then prices[size] else nil,
			free = freeHere,
		})
	end
	return out
end

-- Every item with its own chance, Rare first, as the roll uses them.
function GachaViewRules.odds(): { OddsRow }
	local out = {}
	for _, entry in EventGachaRules.odds() do
		table.insert(out, {
			id = entry.id,
			icon = BellViewRules.icon(entry.id),
			say = BellViewRules.NAMES[entry.id] or entry.id,
			rarity = entry.rarity,
			text = EventGachaRules.percentText(entry.percent),
		})
	end
	return out
end

-- "Free x2" on the x1 card while free rolls wait (issue 2243).
function GachaViewRules.freeText(free: number): string
	return `Free x{free}`
end

-- "Legendary pity in 7" (issue 3753: Derek's word, was "sure")
function GachaViewRules.sureText(sureIn: unknown): string
	local n = if type(sureIn) == "number"
		then math.clamp(math.floor(sureIn), 1, EventGachaRules.PITY)
		else EventGachaRules.PITY
	return `Legendary pity in {n}`
end

-- The featured items shards buy, each with whether it is owned and whether the shards cover it.
function GachaViewRules.featured(owned: { string }, shards: unknown): { Featured }
	local have = if type(shards) == "number" then shards else 0
	local out = {}
	for _, entry in EventGachaRules.featuredNow() do
		local has = table.find(owned, entry.id) ~= nil
		table.insert(out, {
			id = entry.id,
			icon = BellViewRules.icon(entry.id),
			say = BellViewRules.NAMES[entry.id] or entry.id,
			shards = entry.shards,
			owned = has,
			afford = not has and have >= entry.shards,
		})
	end
	return out
end

-- The last roll's results from the EventGacha remote, cleaned: known items only, at most 10.
function GachaViewRules.results(raw: unknown): { Shown }
	local out = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, r in raw :: { unknown } do
		if #out >= 10 then
			break
		end
		if type(r) == "table" then
			local id = (r :: any).id
			local rarity = if type(id) == "string" then EventGachaRules.rarityOf(id) else nil
			if rarity then
				local shards = (r :: any).shards
				table.insert(out, {
					id = id,
					icon = BellViewRules.icon(id),
					say = BellViewRules.NAMES[id] or id,
					rarity = rarity,
					new = (r :: any).new == true,
					shards = if type(shards) == "number" then shards else 0,
				})
			end
		end
	end
	return out
end

return table.freeze(GachaViewRules)
