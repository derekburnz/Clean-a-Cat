--!strict
-- CosmeticCrateRules: the Cosmetic Crate (switch cosmeticCrates, issue 4743; spec features/cosmetic-crate.md). Derek
-- 2026-12-27: "make the cosmetic crates be easily obtainable either from quest rewards and other stuff in game etc and
-- add all the cosmetics into those crates". One crate holds the 13 winter event looks (LOOKS) and never gives one twice.
-- The roll: a rarity by CHANCE, which never changes, then one look of it the player does not own, each the same chance;
-- a rarity with every look owned pays COINS instead. `odds` is the one list: the card shows it and `roll` picks from it.
-- Luck: the LUCK_COUNT-th crate in a row with no Legendary gives one, until both Legendaries are owned.
-- The crate is earned only (the sources below), never sold, and nothing bought with Robux gives one.
-- A look won goes into the save's bellsItems, where the event kept them, with source SOURCE. The big star is no event
-- item (ChristmasRules.ITEMS), so it is read here: from bellsItems, or from the advent door that gave it.
-- (oneLookCrate, issue 5171; Derek 2026-12-29: "merge the cosmetic and decor crate into one") With that switch the
-- crate holds the Decor Crate's pieces too (DECOR), each in a rarity beside the looks, so the one list, the roll and the
-- coins stay as they are. A piece already built counts as owned. The Market sells this crate in the Decor Crate's place
-- (`sells`): for coins only, its chances and luck count shown first. Nothing gives a new Decor Crate; a held one opens
-- with its own list.
-- (firstWalls, issue 5200) FirstWallRules.MARK among the looks owned: the next crate holds the first wallpapers alone.
-- Pure, so tests/specs/CosmeticCrateRules.spec.luau covers it; CosmeticCrateService holds the save and the remote.
local AdventRules = require(script.Parent:WaitForChild("AdventRules"))
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local DecorCrateRules = require(script.Parent:WaitForChild("DecorCrateRules"))
local EventGachaRules = require(script.Parent:WaitForChild("EventGachaRules"))
local FirstWallRules = require(script.Parent:WaitForChild("FirstWallRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PassWearRules = require(script.Parent:WaitForChild("PassWearRules"))
local RollRules = require(script.Parent:WaitForChild("RollRules"))
local TownStallRules = require(script.Parent:WaitForChild("TownStallRules"))

local CosmeticCrateRules = {}

CosmeticCrateRules.FLAG = "cosmeticCrates"
CosmeticCrateRules.ONE_FLAG = "oneLookCrate"
CosmeticCrateRules.KIND = "cosmetic" -- its card's kind in the Crates window (not a pet crate kind)
CosmeticCrateRules.NAME = "Cosmetic Crate"
CosmeticCrateRules.ICON = "CrateCosmetic"
CosmeticCrateRules.ATTRIBUTE = "CosmeticCrates" -- Player attribute: crates held
CosmeticCrateRules.OWNED_ATTRIBUTE = "CosmeticOwned" -- Player attribute: the crate's looks owned, ids joined by ","
CosmeticCrateRules.LUCK_ATTRIBUTE = "CosmeticLuckLeft" -- Player attribute: crates to the sure Legendary, nil when none
CosmeticCrateRules.REMOTE = "OpenCosmeticCrate" -- () client -> server
CosmeticCrateRules.OPENED = "CosmeticCrateOpened" -- (prize, owned before) server -> client
CosmeticCrateRules.SOURCE = "crate" -- in the save's bellsSource (ChristmasRules.SOURCES)
CosmeticCrateRules.MAX = 99 -- the most one save holds
CosmeticCrateRules.OVER = 1000 -- coins for each crate given past MAX
CosmeticCrateRules.LUCK_COUNT = 20
CosmeticCrateRules.COLOURS =
	table.freeze({ top = Color3.fromHex("FFB1A3"), bottom = Color3.fromHex("F0675A") }) -- coral

type IsOn = (flag: string) -> boolean
export type Rarity = string -- "Rare", "Epic" or "Legendary"
export type Look = { id: string, kind: string, rarity: Rarity }

CosmeticCrateRules.RARITIES = table.freeze({ "Rare", "Epic", "Legendary" }) :: { Rarity }
CosmeticCrateRules.CHANCE =
	table.freeze({ Rare = 70, Epic = 24, Legendary = 6 }) :: { [Rarity]: number }
-- What a rarity pays once every look of it is owned.
CosmeticCrateRules.COINS =
	table.freeze({ Rare = 1000, Epic = 2000, Legendary = 5000 }) :: { [Rarity]: number }

local function look(id: string, kind: string, rarity: Rarity): Look
	return table.freeze({ id = id, kind = kind, rarity = rarity }) :: any
end

CosmeticCrateRules.LOOKS = table.freeze({
	look("SantaHat", "outfit", "Rare"),
	look("KnitScarf", "outfit", "Rare"),
	look("ReindeerAntlers", "outfit", "Rare"),
	look("SnowGoggles", "face", "Rare"),
	look("Wreath", "theme", "Rare"),
	look("StringLights", "theme", "Rare"),
	look("SnowyRoof", "theme", "Rare"),
	look("ElfHat", "outfit", "Epic"),
	look("SnowflakeCollar", "outfit", "Epic"),
	look("CozyCape", "back", "Epic"),
	look("LitTree", "theme", "Epic"),
	look("GingerbreadCounter", "theme", "Legendary"),
	look(AdventRules.STAR, "theme", "Legendary"),
}) :: { Look }

-- (oneLookCrate) The Decor Crate's pieces, by what they cost to build: three Rares, an Epic and a Legendary.
CosmeticCrateRules.DECOR = table.freeze({
	look("PottedPlants", "decor", "Rare"),
	look("RugSet", "decor", "Rare"),
	look("BubbleWallpaper", "decor", "Rare"),
	look("FishTank", "decor", "Epic"),
	look("Chandelier", "decor", "Legendary"),
}) :: { Look }

-- Where crates come from, on top of what each place gives. The play gift, the daily card, the weekly quests, the town
-- gifts and the trophies are rewards in their own lists, which read these numbers.
CosmeticCrateRules.DAILY = 1 -- the third daily quest finished that day (the last one with fewer in play)
CosmeticCrateRules.DAILY_AT = 3
CosmeticCrateRules.WEEKLY = 2 -- all the weekly quests
CosmeticCrateRules.CHECKIN_DAYS = table.freeze({ 6, 7 }) :: { number } -- one on each of these Daily card days
CosmeticCrateRules.PLAY = 1 -- the play gift at PLAY_MINUTES
CosmeticCrateRules.PLAY_MINUTES = 20
CosmeticCrateRules.TOWN_CHANCE = 10 -- percent of a town gift, taken from its coins row
CosmeticCrateRules.TROPHY_TIERS = table.freeze({ 3, 8, 13, 18 }) :: { number } -- of each track
CosmeticCrateRules.MAIN_QUESTS = table.freeze({ spaTier2 = 1, hotel = 1 }) :: { [string]: number } -- by GuideRules quest id

function CosmeticCrateRules.on(isOn: IsOn?): boolean
	return (isOn or LiveFlags.isOn)(CosmeticCrateRules.FLAG)
end

-- (oneLookCrate) Whether the Cosmetic Crate and the Decor Crate are one.
function CosmeticCrateRules.one(isOn: IsOn?): boolean
	return (isOn or LiveFlags.isOn)(CosmeticCrateRules.ONE_FLAG) and CosmeticCrateRules.on(isOn)
end

-- What the crate holds now, rarest last: its looks and, with oneLookCrate, the decor pieces that are in the game.
function CosmeticCrateRules.inside(isOn: IsOn?): { Look }
	if not CosmeticCrateRules.one(isOn) then
		return CosmeticCrateRules.LOOKS
	end
	local shown = TownStallRules.decorCrateShown(isOn or LiveFlags.isOn)
	local out: { Look } = {}
	for _, rarity in CosmeticCrateRules.RARITIES do
		for _, list in { CosmeticCrateRules.LOOKS, CosmeticCrateRules.DECOR } do
			for _, entry in list do
				local gone = entry.kind == "decor" and not table.find(shown, entry.id)
				if entry.rarity == rarity and not gone then
					table.insert(out, entry)
				end
			end
		end
	end
	return out
end

-- The save's held count read safely: a whole number from 0 to MAX.
function CosmeticCrateRules.clean(raw: unknown): number
	if type(raw) ~= "number" or raw ~= raw then
		return 0
	end
	return math.clamp(math.floor(raw), 0, CosmeticCrateRules.MAX)
end

-- Crates held after `count` more, and the coins for those past MAX.
function CosmeticCrateRules.add(held: number, count: number): (number, number)
	local total = CosmeticCrateRules.clean(held) + math.max(0, math.floor(count))
	local kept = math.min(total, CosmeticCrateRules.MAX)
	return kept, (total - kept) * CosmeticCrateRules.OVER
end

-- What the Pets window's crates row counts with `held` Cosmetic Crates too (as DecorCrateRules.withRow): a pet crate
-- keeps its own picture; KIND only when no pet crate is held.
function CosmeticCrateRules.withRow(kind: string?, count: number, held: number): (string?, number)
	if held <= 0 then
		return kind, count
	end
	return kind or CosmeticCrateRules.KIND, count + held
end

-- "+1 Cosmetic Crate", "+2 Cosmetic Crates": crates that came on top of something, in its notice.
function CosmeticCrateRules.plusText(count: number): string
	return `+{count} {CosmeticCrateRules.NAME}{if count == 1 then "" else "s"}`
end

-- The look with id `id`, or nil.
function CosmeticCrateRules.lookOf(id: unknown): Look?
	for _, entry in CosmeticCrateRules.LOOKS do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

-- (oneLookCrate) The decor piece with id `id`, or nil. It is built, not worn, so it is no look (lookOf).
function CosmeticCrateRules.decorOf(id: unknown): Look?
	for _, entry in CosmeticCrateRules.DECOR do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

-- (firstWalls) The patterned wallpapers a player's first crate holds. Kept with the wallpapers bought, not with LOOKS.
local WALLS: { Look } = {}
for _, id in FirstWallRules.WALLS do
	table.insert(WALLS, look(id, "theme", FirstWallRules.RARITY))
end
local function wallOf(id: unknown): Look?
	for _, entry in WALLS do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

local function entryOf(id: unknown): Look?
	return CosmeticCrateRules.lookOf(id) or CosmeticCrateRules.decorOf(id) or wallOf(id)
end

-- The big star is owned: won from a crate, or from the advent calendar's door.
function CosmeticCrateRules.ownsStar(bellsItems: unknown, adventOpened: unknown): boolean
	if
		type(bellsItems) == "table"
		and table.find(bellsItems :: { unknown }, AdventRules.STAR :: unknown) ~= nil
	then
		return true
	end
	return AdventRules.ownsStar(AdventRules.clean(adventOpened))
end

-- The crate's looks the save owns, in LOOKS' order, from its bellsItems and adventOpened.
function CosmeticCrateRules.owned(bellsItems: unknown, adventOpened: unknown): { string }
	local has = ChristmasRules.cleanOwned(bellsItems)
	local star = CosmeticCrateRules.ownsStar(bellsItems, adventOpened)
	local out: { string } = {}
	for _, entry in CosmeticCrateRules.LOOKS do
		if table.find(has, entry.id) or (star and entry.id == AdventRules.STAR) then
			table.insert(out, entry.id)
		end
	end
	return out
end

-- (oneLookCrate) `owned` and the decor pieces in the crate this player can not get any more: all but `pool`.
function CosmeticCrateRules.withBuilt(owned: { string }, pool: { string }, isOn: IsOn?): { string }
	local out = table.clone(owned)
	for _, entry in CosmeticCrateRules.inside(isOn) do
		if entry.kind == "decor" and not table.find(pool, entry.id) then
			table.insert(out, entry.id)
		end
	end
	return out
end

-- One row of the chance list: a look not owned yet, or the coins of a rarity with every look owned.
export type Row = { prize: string, rarity: Rarity, percent: number }

-- The prize id of a finished rarity's coins: "CoinsRare".
function CosmeticCrateRules.coinPrize(rarity: Rarity): string
	return `Coins{rarity}`
end

-- The coins prize `prize` pays, or nil for a look.
function CosmeticCrateRules.coinsOf(prize: unknown): number?
	for _, rarity in CosmeticCrateRules.RARITIES do
		if CosmeticCrateRules.coinPrize(rarity) == prize then
			return CosmeticCrateRules.COINS[rarity]
		end
	end
	return nil
end

function CosmeticCrateRules.isPrize(raw: unknown): boolean
	return entryOf(raw) ~= nil or CosmeticCrateRules.coinsOf(raw) ~= nil
end

function CosmeticCrateRules.rarityOf(prize: string): Rarity
	local entry = entryOf(prize)
	if entry then
		return entry.rarity
	end
	for _, rarity in CosmeticCrateRules.RARITIES do
		if CosmeticCrateRules.coinPrize(rarity) == prize then
			return rarity
		end
	end
	return "Rare"
end

-- The chance list for a player who owns `owned`: it always adds to 100. The card shows it and `roll` picks from it.
function CosmeticCrateRules.odds(owned: { string }, isOn: IsOn?): { Row }
	local out: { Row } = {}
	if FirstWallRules.marked(owned) then
		for _, entry in WALLS do
			table.insert(out, { prize = entry.id, rarity = entry.rarity, percent = 100 / #WALLS })
		end
		return out
	end
	for _, rarity in CosmeticCrateRules.RARITIES do
		local left: { string } = {}
		for _, entry in CosmeticCrateRules.inside(isOn) do
			if entry.rarity == rarity and not table.find(owned, entry.id) then
				table.insert(left, entry.id)
			end
		end
		if #left == 0 then
			left = { CosmeticCrateRules.coinPrize(rarity) }
		end
		for _, prize in left do
			table.insert(out, {
				prize = prize,
				rarity = rarity,
				percent = CosmeticCrateRules.CHANCE[rarity] / #left,
			})
		end
	end
	return out
end

-- Whether the luck counter runs for a player who owns `owned`: a Legendary is still to get.
function CosmeticCrateRules.hasLuck(owned: { string }, isOn: IsOn?): boolean
	if FirstWallRules.marked(owned) then
		return false
	end
	for _, entry in CosmeticCrateRules.inside(isOn) do
		if entry.rarity == "Legendary" and not table.find(owned, entry.id) then
			return true
		end
	end
	return false
end

-- (oneLookCrate) Whether the Market sells the crate to a player who holds `held` and owns `owned`. Not with no room for
-- one, and not once every Legendary is owned: from then on a crate could pay twice its price in coins.
function CosmeticCrateRules.sells(held: number, owned: { string }, isOn: IsOn?): boolean
	return CosmeticCrateRules.one(isOn)
		and held < CosmeticCrateRules.MAX
		and CosmeticCrateRules.hasLuck(owned, isOn)
end

-- The save's luck count (crates in a row with no Legendary, 0 to LUCK_COUNT - 1). A save with none yet starts from its
-- Snow Globe count, so nobody loses what they had counted there.
function CosmeticCrateRules.luck(raw: unknown, bellsGacha: unknown): number
	local n = if type(raw) == "number" and raw == raw
		then raw
		else EventGachaRules.clean(bellsGacha).pity
	return math.clamp(math.floor(n), 0, CosmeticCrateRules.LUCK_COUNT - 1)
end

-- Crates to the sure Legendary with `luck` counted (1: the next one), or nil once both are owned.
function CosmeticCrateRules.luckLeft(luck: number, owned: { string }): number?
	if not CosmeticCrateRules.hasLuck(owned) then
		return nil
	end
	return math.clamp(CosmeticCrateRules.LUCK_COUNT - luck, 1, CosmeticCrateRules.LUCK_COUNT)
end

local function pick(rows: { Row }, at: number): string
	local total = 0
	for _, row in rows do
		total += row.percent
	end
	local left = math.clamp(at, 0, 1) * total
	for _, row in rows do
		left -= row.percent
		if left < 0 then
			return row.prize
		end
	end
	return rows[#rows].prize
end

-- One open for a player who owns `owned` with `luck` counted; `at` is a random number from 0 to 1. Returns the prize
-- (a look not owned, or coinPrize) and the luck count after it.
function CosmeticCrateRules.roll(
	owned: { string },
	luck: number,
	at: number,
	isOn: IsOn?
): (string, number)
	local rows = CosmeticCrateRules.odds(owned, isOn)
	if FirstWallRules.marked(owned) then
		return pick(rows, at), luck
	end
	local counts = CosmeticCrateRules.hasLuck(owned, isOn)
	if counts and luck + 1 >= CosmeticCrateRules.LUCK_COUNT then
		local sure: { Row } = {}
		for _, row in rows do
			if row.rarity == "Legendary" then
				table.insert(sure, row)
			end
		end
		rows = sure
	end
	local prize = pick(rows, at)
	if not counts or CosmeticCrateRules.rarityOf(prize) == "Legendary" then
		return prize, 0
	end
	return prize, luck + 1
end

-- "1000" as "1,000".
local function commas(n: number): string
	local out = string.gsub(tostring(n), "^(%d+)(%d%d%d)$", "%1,%2")
	return out
end

-- A prize's name and picture (UI/HUD/Icons).
function CosmeticCrateRules.face(prize: string): { name: string, icon: string }
	local coins = CosmeticCrateRules.coinsOf(prize)
	if coins then
		return { name = `{commas(coins)} coins`, icon = "Coins" }
	end
	if CosmeticCrateRules.decorOf(prize) then
		return DecorCrateRules.face(prize)
	end
	if wallOf(prize) then
		return { name = PassWearRules.NAMES[prize] or prize, icon = `Theme{prize}` }
	end
	return {
		name = PassWearRules.NAMES[prize] or prize,
		icon = if prize == AdventRules.STAR then "Star" else `Bells{prize}`,
	}
end

local lookIcons: { [string]: boolean } = {}
for _, list in { CosmeticCrateRules.LOOKS, WALLS } do
	for _, each in list do
		lookIcons[CosmeticCrateRules.face(each.id).icon] = true
	end
end

-- Whether `icon` is the picture of a look in the crate.
function CosmeticCrateRules.isLookIcon(icon: string): boolean
	return lookIcons[icon] == true
end

-- A percent as the windows write it: "35%", "11.7%".
function CosmeticCrateRules.percentText(percent: number): string
	local tenths = math.floor(percent * 10 + 0.5)
	return if tenths % 10 == 0 then `{tenths // 10}%` else `{tenths / 10}%`
end

-- The card's chance line for each rarity: the chance of each look still to get, or the coins once all are owned.
export type Line = { rarity: Rarity, text: string }
function CosmeticCrateRules.lines(owned: { string }, isOn: IsOn?): { Line }
	local out: { Line } = {}
	for _, rarity in CosmeticCrateRules.RARITIES do
		local first: Row? = nil
		local n = 0
		for _, row in CosmeticCrateRules.odds(owned, isOn) do
			if row.rarity == rarity then
				first = first or row
				n += 1
			end
		end
		if first then
			local row = first :: Row
			local chance = CosmeticCrateRules.percentText(row.percent)
			local coins = CosmeticCrateRules.coinsOf(row.prize)
			table.insert(out, {
				rarity = rarity,
				text = if coins
					then `{commas(coins)} coins {chance}`
					elseif n == 1 then `{rarity} {chance}`
					else `{rarity} {chance} each`,
			})
		end
	end
	return out
end

-- (oneLookCrate) The Market's odds list for a player who owns `owned`: every prize with its own chance, then the luck
-- count, which changes the next crates' chances.
export type Odd = { icon: string, name: string, chance: string }
function CosmeticCrateRules.marketOdds(owned: { string }, luckLeft: number?, isOn: IsOn?): { Odd }
	local out: { Odd } = {}
	for _, row in CosmeticCrateRules.odds(owned, isOn) do
		local face = CosmeticCrateRules.face(row.prize)
		table.insert(out, {
			icon = face.icon,
			name = face.name,
			chance = CosmeticCrateRules.percentText(row.percent),
		})
	end
	if luckLeft then
		table.insert(out, {
			icon = "Star",
			name = "Sure Legendary",
			chance = if luckLeft <= 1 then "Next" else `In {luckLeft}`,
		})
	end
	return out
end

-- The luck line: "Legendary in 14".
function CosmeticCrateRules.luckText(left: number?): string?
	if left == nil then
		return nil
	end
	return if left <= 1 then "Next is Legendary!" else `Legendary in {left}`
end

-- The card's looks, each marked owned or not.
export type Tile = { id: string, icon: string, rarity: Rarity, owned: boolean }
function CosmeticCrateRules.tiles(owned: { string }): { Tile }
	local out: { Tile } = {}
	local inside: { Look } = if FirstWallRules.marked(owned)
		then WALLS
		else CosmeticCrateRules.inside()
	for _, entry in inside do
		table.insert(out, {
			id = entry.id,
			icon = CosmeticCrateRules.face(entry.id).icon,
			rarity = entry.rarity,
			owned = table.find(owned, entry.id) ~= nil,
		})
	end
	return out
end

-- The OWNED_ATTRIBUTE's ids: the crate's looks only, once each.
function CosmeticCrateRules.readOwned(raw: unknown): { string }
	local out: { string } = {}
	if type(raw) ~= "string" then
		return out
	end
	for id in string.gmatch(raw, "[^,]+") do
		if (entryOf(id) or id == FirstWallRules.MARK) and not table.find(out, id) then
			table.insert(out, id)
		end
	end
	return out
end

local function rank(rarity: string): number
	return table.find(CatRules.RARITIES, rarity) or 1
end

-- The landing's size for a prize (CrateFlowRules.burstAt).
function CosmeticCrateRules.tier(prize: string): number
	return rank(CosmeticCrateRules.rarityOf(prize))
end

-- The strip that lands on `won` (RollRules.CARDS long, `won` at RollRules.LAND) for a player who owned `owned` before
-- it. The other cards come from that player's own chance list. As in every crate's roll, the cards beside the landing
-- are never rarer than the prize, and no card comes twice in a row while there is another. `random()` gives 0 to 1.
function CosmeticCrateRules.strip(owned: { string }, won: string, random: () -> number): { string }
	local rows = CosmeticCrateRules.odds(owned)
	local cap = CosmeticCrateRules.tier(won)
	local out: { string } = table.create(RollRules.CARDS, won)
	for index = 1, RollRules.CARDS do
		if index == RollRules.LAND then
			continue
		end
		local calm = math.abs(index - RollRules.LAND) <= RollRules.CALM
		local fits: { Row } = {}
		for _, row in rows do
			local twice = row.prize == out[index - 1]
				or (index == RollRules.LAND - 1 and row.prize == won)
			if not twice and not (calm and rank(row.rarity) > cap) then
				table.insert(fits, row)
			end
		end
		out[index] = if #fits > 0 then pick(fits, random()) else won
	end
	return out
end

-- The one pop up after the roll ("is yours" makes it the big prize pop up, ToastRules.popOf).
function CosmeticCrateRules.prizeText(prize: string): string
	if CosmeticCrateRules.decorOf(prize) then
		return DecorCrateRules.prizeText(prize)
	end
	local name = CosmeticCrateRules.face(prize).name
	local verb = if string.sub(name, -1) == "s" then "are" else "is"
	local entry = entryOf(prize)
	local where = if entry == nil
		then "You have all these looks"
		elseif entry.kind == "theme" then "A new look for your spa"
		else "A new look for your pets"
	return `{name} {verb} yours! {where}`
end

return table.freeze(CosmeticCrateRules)
