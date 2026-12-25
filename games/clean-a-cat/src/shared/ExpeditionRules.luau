--!strict
-- ExpeditionRules: pet expeditions at the Cat Hotel's Expedition Desk (issues 3414 to 3417; spec
-- docs/design/clean-a-cat/features/pet-expeditions.md), behind the switch hotelExpeditions, off by default, which
-- needs catHotel. A crew of 1 to 4 spare pets goes out for a set time; its chance is the crew's power (rarity points)
-- against the expedition's need. The server rolls success and reward at collect, clears the crew before paying, so
-- it pays once. Nothing here costs Robux. Pure, so tests/specs/ExpeditionRules.spec.luau covers it.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local TrueWordsRules = require(script.Parent:WaitForChild("TrueWordsRules"))

local ExpeditionRules = {}

ExpeditionRules.FLAG = "hotelExpeditions"
ExpeditionRules.START_REMOTE = "StartExpedition" -- (key: string, petIds: { int })
ExpeditionRules.COLLECT_REMOTE = "CollectExpedition" -- (slot: int 1..SLOTS)
ExpeditionRules.STATE_EVENT = "Expeditions" -- server to client: ExpeditionRules.View
ExpeditionRules.PAID_EVENT = "ExpeditionPaid" -- server to client: a crew checked in
ExpeditionRules.MAX_CREW = 4
ExpeditionRules.SLOTS = 2 -- crews away at once
ExpeditionRules.WINS_TO_UNLOCK = 3 -- wins of an expedition that open the next
ExpeditionRules.FAIL_SHARE = 0.25 -- of the coins a missed expedition still pays
ExpeditionRules.MAX_PET_ID = 1_000_000_000
ExpeditionRules.SERVER_REACH = 26 -- studs from the hotel's desk spot, as HotelRules

ExpeditionRules.POINTS = table.freeze({
	Common = 1,
	Uncommon = 2,
	Rare = 4,
	Epic = 7,
	Legendary = 12,
}) :: { [string]: number }
ExpeditionRules.RARITIES =
	table.freeze({ "Common", "Uncommon", "Rare", "Epic", "Legendary" }) :: { string }

-- Are expeditions on here: their switch, with the hotel's and the back door's it stands in.
function ExpeditionRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(ExpeditionRules.FLAG) and isOn("catHotel") and isOn("expansionDoor")
end

export type Reward = "none" | "supply" | "crate" | "bow" | "goodCrate"
export type Expedition = {
	key: string,
	name: string, -- the theme's name, shown big
	theme: string, -- one line, for the card
	minutes: number,
	need: number,
	requires: string?, -- the lowest rarity a crew must hold one of
	coins: number,
	odds: { [string]: number }, -- Reward -> percent, sums to 100
}

local function define(entry: Expedition): Expedition
	return entry
end

ExpeditionRules.LIST = table.freeze({
	define({
		key = "easy",
		name = "Garden Patrol",
		theme = "Chase bugs in the sunny garden.",
		minutes = 10,
		need = 4,
		requires = nil,
		coins = 150,
		odds = { none = 70, supply = 30 },
	}),
	define({
		key = "medium",
		name = "Fish Market Run",
		theme = "Sniff out the best fish in town.",
		minutes = 30,
		need = 10,
		requires = nil,
		coins = 450,
		odds = { none = 40, supply = 30, crate = 25, bow = 5 },
	}),
	define({
		key = "hard",
		name = "Moonlit Rooftops",
		theme = "Leap across the roofs at night.",
		minutes = 120,
		need = 20,
		requires = "Rare",
		coins = 1500,
		odds = { supply = 25, crate = 40, bow = 15, goodCrate = 20 },
	}),
	define({
		key = "extreme",
		name = "Cloud Island",
		theme = "Climb to the island above the clouds.",
		minutes = 480,
		need = 36,
		requires = "Epic",
		coins = 5000,
		odds = { supply = 10, crate = 20, bow = 20, goodCrate = 50 },
	}),
}) :: { Expedition }

-- Reward order for shown lists and the roll: the same walk both times, so the shown list is the rolled one.
ExpeditionRules.REWARD_ORDER =
	table.freeze({ "none", "supply", "crate", "bow", "goodCrate" }) :: { string }
ExpeditionRules.REWARD_WORDS = table.freeze({
	none = "No extra",
	supply = "Spa supplies",
	crate = "A crate",
	bow = "A new bow",
	goodCrate = "A Royal crate",
}) :: { [string]: string }

-- `sure` (switch firstSure, issue 4234): the server marked this crew as one that cannot miss as it left. The mark that
-- counts is the save's top level `expeditionSure` (SureMark, issue 4257): ExpeditionRules.readSure puts it back on the
-- crew at every save read, because a server one build older rebuilds this table without the key.
export type Crew = {
	key: string,
	pets: { number },
	startAt: number,
	endsAt: number,
	sure: boolean?,
}
export type State = { wins: { [string]: number }, crews: { [string]: Crew } }
-- (issue 4257) Which crew is the sure one: its slot and the second it left. Saved at the top level of the save.
export type SureMark = { slot: string, startAt: number }

local BY_KEY: { [string]: Expedition } = {}
for _, entry in ExpeditionRules.LIST do
	BY_KEY[entry.key] = entry
end

function ExpeditionRules.get(key: string): Expedition?
	return BY_KEY[key]
end

local function rank(rarity: string?): number
	for i, name in ExpeditionRules.RARITIES do
		if name == rarity then
			return i
		end
	end
	return 0
end

-- A saved state read through a check: only known keys, whole numbers, pets listed once, a crew of 1 to MAX_CREW.
function ExpeditionRules.clean(raw: unknown): State
	local out: State = { wins = {}, crews = {} }
	if type(raw) ~= "table" then
		return out
	end
	local data = raw :: any
	if type(data.wins) == "table" then
		for key, count in data.wins do
			if BY_KEY[key] and type(count) == "number" and count >= 0 and count % 1 == 0 then
				out.wins[key] = math.min(count, 1_000_000)
			end
		end
	end
	local used: { [number]: boolean } = {}
	if type(data.crews) == "table" then
		for slot = 1, ExpeditionRules.SLOTS do
			local crew = data.crews[tostring(slot)]
			if type(crew) ~= "table" or BY_KEY[crew.key] == nil then
				continue
			end
			local pets: { number } = {}
			if type(crew.pets) == "table" then
				for _, id in crew.pets do
					if
						type(id) == "number"
						and id % 1 == 0
						and id >= 1
						and id <= ExpeditionRules.MAX_PET_ID
						and not used[id]
						and #pets < ExpeditionRules.MAX_CREW
					then
						used[id] = true
						table.insert(pets, id)
					end
				end
			end
			if #pets > 0 and type(crew.startAt) == "number" and type(crew.endsAt) == "number" then
				out.crews[tostring(slot)] = {
					key = crew.key,
					pets = pets,
					startAt = crew.startAt,
					endsAt = crew.endsAt,
					sure = if crew.sure == true then true else nil,
				}
			end
		end
	end
	return out
end

-- The ids of the pets away on a crew: they take no slot and are not fused, as pets asleep in the hotel.
function ExpeditionRules.away(state: State): { [number]: boolean }
	local out: { [number]: boolean } = {}
	for _, crew in state.crews do
		for _, id in crew.pets do
			out[id] = true
		end
	end
	return out
end

-- Is expedition `key` open to this state? Easy always; each next one after WINS_TO_UNLOCK wins of the one before.
function ExpeditionRules.unlocked(state: State, key: string): boolean
	for i, entry in ExpeditionRules.LIST do
		if entry.key == key then
			if i == 1 then
				return true
			end
			local before = ExpeditionRules.LIST[i - 1]
			return (state.wins[before.key] or 0) >= ExpeditionRules.WINS_TO_UNLOCK
		end
	end
	return false
end

-- The pets of `pets` that can go now: in the pen (no slot), not away on a crew or asleep in a hotel room
-- (`otherAway`), and of a known rarity. Rarest first, then the lower id.
function ExpeditionRules.spare(
	pets: { CrateRules.Pet },
	state: State,
	otherAway: { [number]: boolean }?
): { CrateRules.Pet }
	local away = ExpeditionRules.away(state)
	local out: { CrateRules.Pet } = {}
	for _, pet in pets do
		if
			pet.slot == nil
			and not away[pet.id]
			and not (otherAway and otherAway[pet.id])
			and CrateRules.rarityOf(pet.kind) ~= nil
		then
			table.insert(out, pet)
		end
	end
	table.sort(out, function(a: CrateRules.Pet, b: CrateRules.Pet): boolean
		local ra, rb = rank(CrateRules.rarityOf(a.kind)), rank(CrateRules.rarityOf(b.kind))
		if ra ~= rb then
			return ra > rb
		end
		return a.id < b.id
	end)
	return out
end

local function pointsOf(pet: CrateRules.Pet): number
	return ExpeditionRules.POINTS[CrateRules.rarityOf(pet.kind) or ""] or 0
end

-- The crew's power: the sum of its pets' rarity points.
function ExpeditionRules.power(crew: { CrateRules.Pet }): number
	local total = 0
	for _, pet in crew do
		total += pointsOf(pet)
	end
	return total
end

-- Does the crew hold a pet of the expedition's required rarity or better?
function ExpeditionRules.meetsRequirement(expedition: Expedition, crew: { CrateRules.Pet }): boolean
	if expedition.requires == nil then
		return true
	end
	local need = rank(expedition.requires)
	for _, pet in crew do
		if rank(CrateRules.rarityOf(pet.kind)) >= need then
			return true
		end
	end
	return false
end

-- The chance of success in whole percent, 0 to 100.
function ExpeditionRules.chance(expedition: Expedition, crew: { CrateRules.Pet }): number
	return math.clamp(math.floor(100 * ExpeditionRules.power(crew) / expedition.need), 0, 100)
end

-- (switch firstSure, issue 4234) A player's first expedition cannot miss. While the save holds no win of any
-- expedition, its next crew on the first expedition is sure: the server marks it as it leaves (Crew.sure) and a marked
-- crew succeeds at collect without a roll. One sure crew at a time, so a second crew sent meanwhile rolls as usual and
-- is shown its real chance. The window asks the same rule, so the chance it shows is the chance that is rolled.
ExpeditionRules.SURE_FLAG = "firstSure"

function ExpeditionRules.sureNext(state: State, expedition: Expedition, on: boolean): boolean
	if not on or expedition.key ~= ExpeditionRules.LIST[1].key then
		return false
	end
	for _, count in state.wins do
		if count > 0 then
			return false
		end
	end
	for _, crew in state.crews do
		if crew.sure then
			return false
		end
	end
	return true
end

-- (issue 4257) The sure crew's mark, read from the save's top level key `raw` and put back on `state`'s crews. A
-- server from before firstSure rebuilds the crews without `sure` each time it reads the save, but leaves a top level key
-- it does not know alone, so the mark comes back here. Returns the mark to keep on the save: nil once its crew is gone
-- (collected, also on an older server, which rolled it). A crew that still carries the first build's in-table mark and
-- has no top level one is lifted. After this, `crew.sure` is true on that one crew and nil on every other.
function ExpeditionRules.readSure(state: State, raw: unknown): SureMark?
	local mark: SureMark? = nil
	if type(raw) == "table" then
		local data = raw :: any
		local slot, startAt = data.slot, data.startAt
		if type(slot) == "string" and type(startAt) == "number" then
			local crew = state.crews[slot]
			if crew ~= nil and crew.startAt == startAt then
				mark = { slot = slot, startAt = startAt }
			end
		end
	end
	if mark == nil then
		for slot = 1, ExpeditionRules.SLOTS do
			local crew = state.crews[tostring(slot)]
			if crew ~= nil and crew.sure == true then
				mark = { slot = tostring(slot), startAt = crew.startAt }
				break
			end
		end
	end
	for slot, crew in state.crews do
		crew.sure = if mark ~= nil and mark.slot == slot then true else nil
	end
	return mark
end

-- The chance shown for `crew`, and rolled: 100 for a sure crew of at least one pet, else ExpeditionRules.chance.
function ExpeditionRules.chanceFor(
	expedition: Expedition,
	crew: { CrateRules.Pet },
	sure: boolean?
): number
	if sure and #crew > 0 then
		return 100
	end
	return ExpeditionRules.chance(expedition, crew)
end

-- Whether `ids` (the player's pick) may start `expedition` from `pets`: the words when not. Returns the crew's pets.
function ExpeditionRules.canStart(
	state: State,
	expedition: Expedition,
	ids: { number },
	pets: { CrateRules.Pet },
	otherAway: { [number]: boolean }?
): (boolean, string?, { CrateRules.Pet }?)
	if not ExpeditionRules.unlocked(state, expedition.key) then
		return false, "Win more runs to open this one", nil
	end
	local running = 0
	for _ in state.crews do
		running += 1
	end
	if running >= ExpeditionRules.SLOTS then
		return false, "Expeditions full", nil
	end
	if #ids < 1 or #ids > ExpeditionRules.MAX_CREW then
		return false, "Send 1 to 4 pets", nil
	end
	local spare: { [number]: CrateRules.Pet } = {}
	for _, pet in ExpeditionRules.spare(pets, state, otherAway) do
		spare[pet.id] = pet
	end
	local crew: { CrateRules.Pet } = {}
	local seen: { [number]: boolean } = {}
	for _, id in ids do
		local pet = spare[id]
		if pet == nil or seen[id] then
			return false, "That pet can't go now", nil
		end
		seen[id] = true
		table.insert(crew, pet)
	end
	if not ExpeditionRules.meetsRequirement(expedition, crew) then
		return false, `Needs a {expedition.requires} pet or better`, nil
	end
	return true, nil, crew
end

-- The first free slot "1".."SLOTS", or nil.
function ExpeditionRules.freeSlot(state: State): string?
	for slot = 1, ExpeditionRules.SLOTS do
		if state.crews[tostring(slot)] == nil then
			return tostring(slot)
		end
	end
	return nil
end

-- Auto fill: from the spare pets, the crew that reaches 100 percent with the lowest total points, then the fewest
-- pets, then the lowest ids, holding the required rarity. When no crew of MAX_CREW reaches 100, the strongest
-- crew that holds the requirement. Returns the pets (empty when nothing can go).
function ExpeditionRules.autoFill(
	spare: { CrateRules.Pet },
	expedition: Expedition,
	sure: boolean?
): { CrateRules.Pet }
	local sorted = table.clone(spare)
	table.sort(sorted, function(a: CrateRules.Pet, b: CrateRules.Pet): boolean
		local pa, pb = pointsOf(a), pointsOf(b)
		if pa ~= pb then
			return pa < pb
		end
		return a.id < b.id
	end)
	-- (firstSure) a sure crew is at 100 with one pet: the lowest one, so no other pet is sent for nothing
	if sure and expedition.requires == nil then
		return { sorted[1] }
	end
	-- a crew never needs more than MAX_CREW pets of one rarity, the lowest ids: at most 20 pets to walk
	local pets: { CrateRules.Pet } = {}
	local perRarity: { [string]: number } = {}
	for _, pet in sorted do
		local rarity = CrateRules.rarityOf(pet.kind) or ""
		local count = perRarity[rarity] or 0
		if count < ExpeditionRules.MAX_CREW then
			perRarity[rarity] = count + 1
			table.insert(pets, pet)
		end
	end
	local best: { CrateRules.Pet }? = nil
	local bestKey: { number }? = nil
	local strongest: { CrateRules.Pet }? = nil
	local strongestKey: { number }? = nil
	local function better(a: { number }, b: { number }?): boolean
		if b == nil then
			return true
		end
		for i = 1, math.max(#a, #b) do
			local x, y = a[i] or math.huge, b[i] or math.huge
			if x ~= y then
				return x < y
			end
		end
		return false
	end
	local picked: { CrateRules.Pet } = {}
	local function walk(from: number)
		if #picked > 0 and ExpeditionRules.meetsRequirement(expedition, picked) then
			local power = ExpeditionRules.power(picked)
			local ids: { number } = {}
			for _, pet in picked do
				table.insert(ids, pet.id)
			end
			table.sort(ids)
			if power >= expedition.need then
				local key = { power, #picked, table.unpack(ids) }
				if better(key, bestKey) then
					best, bestKey = table.clone(picked), key
				end
			else
				-- the strongest crew: highest power, then fewest pets, then lowest ids
				local key = { -power, #picked, table.unpack(ids) }
				if better(key, strongestKey) then
					strongest, strongestKey = table.clone(picked), key
				end
			end
		end
		if #picked >= ExpeditionRules.MAX_CREW then
			return
		end
		for i = from, #pets do
			table.insert(picked, pets[i])
			walk(i + 1)
			table.remove(picked)
		end
	end
	walk(1)
	return best or strongest or {}
end

-- The bonus roll for `expedition` at `roll` in [0, 1): the reward key from its odds, walked in REWARD_ORDER.
function ExpeditionRules.rollReward(expedition: Expedition, roll: number): string
	local at = roll * 100
	local sum = 0
	for _, reward in ExpeditionRules.REWARD_ORDER do
		local percent = expedition.odds[reward]
		if percent then
			sum += percent
			if at < sum then
				return reward
			end
		end
	end
	return "none"
end

-- (issue 3572) What a rolled "bow" pays: the next bow while one is left to earn and bows are on, else a Bubble Crate,
-- so the shown "new bow" chance never pays nothing (the window words the row the same way from `nextBow`).
function ExpeditionRules.bowOrCrate(nextBow: string?, bowsOn: boolean): string
	if bowsOn and nextBow ~= nil then
		return "bow"
	end
	return "crate"
end

-- Did the run succeed? `roll` in [0, 1): success when it falls under the chance.
function ExpeditionRules.succeeds(chance: number, roll: number): boolean
	return roll * 100 < chance
end

-- The coins a finished run pays: all of them on success, FAIL_SHARE of them when missed.
function ExpeditionRules.pay(expedition: Expedition, success: boolean): number
	if success then
		return expedition.coins
	end
	return math.floor(expedition.coins * ExpeditionRules.FAIL_SHARE)
end

-- The shown odds rows for `expedition`: { reward, words, percent } in roll order, zero rows left out.
function ExpeditionRules.oddsRows(
	expedition: Expedition
): { { reward: string, words: string, percent: number } }
	local rows = {}
	for _, reward in ExpeditionRules.REWARD_ORDER do
		local percent = expedition.odds[reward]
		if percent and percent > 0 then
			table.insert(
				rows,
				{
					reward = reward,
					words = TrueWordsRules.now(ExpeditionRules.REWARD_WORDS[reward]),
					percent = percent,
				}
			)
		end
	end
	return rows
end

return ExpeditionRules
