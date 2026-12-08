--!strict
-- Badges (issue 2054): the 15 free Roblox badges a player earns by playing, behind the LiveFlags switch `badges`.
-- Pure (no Roblox services besides reading game.GameId), so tests/specs/Badges.spec.luau checks it. BadgeService
-- (server) reads the save into Facts, asks `due` which badges are earned and awards them.
--
-- A badge is a Roblox profile award (the player's Badges list on their profile, which friends can see). Each one is
-- made once per experience on the Creator Hub, so dev and live have their own ids. Every id here is 0 until issue
-- 2088 creates them; a badge with id 0 is never awarded and never marked, so it is awarded on the first check after
-- its id lands.
--
-- Rules every badge follows (issue 2054): earned by playing only, never lost, never sold. Only free badge slots are
-- used (no Robux badge fee). Nothing here is bought: stars come only from customers, washes from hand washes, CatPass
-- levels from paw points (playing), and the paid helper Lou does not count as a first helper.
--
-- Pictures: assets/clean-a-cat/ui/icons/badges/CleanACat_UI_Badge_<Key>.png (PR 2083, 2086).

local Badges = {}

Badges.FLAG = "badges"

-- What BadgeService reads from a save to judge every rule. All plain numbers and booleans.
export type Facts = {
	washes: number, -- hand washes counted since the switch went on (save.badges.washes)
	openingWashed: boolean, -- the opening's kitten Suds is washed (save.suds is SudsRules.DONE)
	customers: number, -- customer stars (save.stars); above 0 once the first customer paid
	tier: number, -- the spa's star tier, 1 to 3 (CatRules.TIERS, rareMore's offset taken off)
	builds: number, -- finished stations and rooms (save.stations)
	helpers: number, -- workers hired for coins (save.workers, Lou left out: he comes with a pass)
	pets: number, -- pets owned (save.pets)
	tutorialDone: boolean, -- the first session's tutorial is over: past SpaRules.TUTORIAL_ENDS_AT and a customer served
	indexWashed: number, -- Cat Index coats with their Washed stamp, on the roster in play
	indexTotal: number, -- coats on the roster in play
	legendaryWashed: boolean, -- a Legendary coat has its Washed stamp
	fiveStar: boolean, -- a wash scored five stars (save.badges.fiveStar)
	catPassLevel: number, -- the CatPass level reached this season, 0 to CatPassRules.LEVELS
}

export type Badge = {
	key: string, -- also the picture's name: CleanACat_UI_Badge_<key>
	name: string, -- the badge's name on Roblox (issue 2088 uses it)
	rule: (facts: Facts) -> boolean,
}

-- In the order a new player meets them: the first steps, then the spa tiers, then the big milestones.
Badges.LIST = table.freeze({
	table.freeze({
		key = "FirstWash",
		name = "First Wash",
		rule = function(f: Facts): boolean
			return f.openingWashed or f.washes >= 1 or f.indexWashed >= 1
		end,
	}),
	table.freeze({
		key = "FirstCustomer",
		name = "First Customer",
		rule = function(f: Facts): boolean
			return f.customers > 0
		end,
	}),
	table.freeze({
		key = "TutorialDone",
		name = "Spa Open",
		rule = function(f: Facts): boolean
			return f.tutorialDone
		end,
	}),
	table.freeze({
		key = "FirstBuild",
		name = "First Build",
		rule = function(f: Facts): boolean
			return f.builds >= 1
		end,
	}),
	table.freeze({
		key = "FirstHelper",
		name = "First Helper",
		rule = function(f: Facts): boolean
			return f.helpers >= 1
		end,
	}),
	table.freeze({
		key = "FirstPet",
		name = "First Pet",
		rule = function(f: Facts): boolean
			return f.pets >= 1
		end,
	}),
	table.freeze({
		key = "SpaTier2",
		name = "Rising Spa",
		rule = function(f: Facts): boolean
			return f.tier >= 2
		end,
	}),
	table.freeze({
		key = "SpaTier3",
		name = "Star Spa",
		rule = function(f: Facts): boolean
			return f.tier >= 3
		end,
	}),
	table.freeze({
		key = "FiveStarWash",
		name = "Five Star Wash",
		rule = function(f: Facts): boolean
			return f.fiveStar
		end,
	}),
	table.freeze({
		key = "FirstLegendary",
		name = "Legendary Guest",
		rule = function(f: Facts): boolean
			return f.legendaryWashed
		end,
	}),
	table.freeze({
		key = "Washed100",
		name = "100 Cats Washed",
		rule = function(f: Facts): boolean
			return f.washes >= 100
		end,
	}),
	table.freeze({
		key = "Washed1000",
		name = "1,000 Cats Washed",
		rule = function(f: Facts): boolean
			return f.washes >= 1000
		end,
	}),
	table.freeze({
		key = "IndexHalf",
		name = "Half the Index",
		rule = function(f: Facts): boolean
			return f.indexTotal > 0 and f.indexWashed * 2 >= f.indexTotal
		end,
	}),
	table.freeze({
		key = "IndexFull",
		name = "Full Index",
		rule = function(f: Facts): boolean
			return f.indexTotal > 0 and f.indexWashed >= f.indexTotal
		end,
	}),
	table.freeze({
		key = "CatPass30",
		name = "CatPass Level 30",
		rule = function(f: Facts): boolean
			return f.catPassLevel >= 30
		end,
	}),
}) :: { Badge }

-- The five star score of a wash (FiveStarRules.score) that earns FiveStarWash.
Badges.FIVE_STAR_SCORE = 5 -- FiveStarRules.MAX

-- Washes counted stop here, so the saved number stays small.
Badges.WASHES_MAX = 1000

Badges.DEV_GAME_ID = 10778775478 -- Clean-a-Cat-Dev (Products.DEV_GAME_ID)
Badges.LIVE_GAME_ID = 10778773655 -- Clean a Cat (Products.LIVE_GAME_ID)

-- key -> badge id, per experience. 0 until issue 2088 creates the badge there.
local function none(): { [string]: number }
	local ids = {}
	for _, badge in Badges.LIST do
		ids[badge.key] = 0
	end
	return ids
end

Badges.IDS_BY_GAME = table.freeze({
	[Badges.DEV_GAME_ID] = table.freeze({
		FirstWash = 0,
		FirstCustomer = 0,
		TutorialDone = 0,
		FirstBuild = 0,
		FirstHelper = 0,
		FirstPet = 0,
		SpaTier2 = 0,
		SpaTier3 = 0,
		FiveStarWash = 0,
		FirstLegendary = 0,
		Washed100 = 0,
		Washed1000 = 0,
		IndexHalf = 0,
		IndexFull = 0,
		CatPass30 = 0,
	}),
	[Badges.LIVE_GAME_ID] = table.freeze({
		FirstWash = 0,
		FirstCustomer = 0,
		TutorialDone = 0,
		FirstBuild = 0,
		FirstHelper = 0,
		FirstPet = 0,
		SpaTier2 = 0,
		SpaTier3 = 0,
		FiveStarWash = 0,
		FirstLegendary = 0,
		Washed100 = 0,
		Washed1000 = 0,
		IndexHalf = 0,
		IndexFull = 0,
		CatPass30 = 0,
	}),
}) :: { [number]: { [string]: number } }

local function currentGame(): number
	local ok, id = pcall(function()
		return game.GameId
	end)
	return if ok and type(id) == "number" then id else 0
end

-- The ids of experience `gameId`, or every id 0 for any other experience (Studio on an unpublished place).
function Badges.idsFor(gameId: number): { [string]: number }
	local set: { [string]: number }? = Badges.IDS_BY_GAME[gameId]
	return set or none()
end

Badges.IDS = Badges.idsFor(currentGame())

-- The badge id of `key` in `ids` (Badges.IDS by default), or nil while it is 0 or unknown.
function Badges.id(key: string, ids: { [string]: number }?): number?
	local id = (ids or Badges.IDS)[key]
	return if type(id) == "number" and id > 0 then id else nil
end

-- The keys whose rule `facts` meets and that are not in `got`, in LIST order.
function Badges.due(facts: Facts, got: { [string]: boolean }): { string }
	local out = {}
	for _, badge in Badges.LIST do
		if not got[badge.key] and badge.rule(facts) then
			table.insert(out, badge.key)
		end
	end
	return out
end

-- The save's badge record made safe: `got` keys that are badges, `washes` a whole number 0 to WASHES_MAX.
export type Record = { got: { [string]: boolean }, washes: number, fiveStar: boolean }

function Badges.clean(raw: unknown): Record
	local record: Record = { got = {}, washes = 0, fiveStar = false }
	if type(raw) ~= "table" then
		return record
	end
	local data = raw :: { [string]: any }
	if type(data.got) == "table" then
		for _, badge in Badges.LIST do
			if data.got[badge.key] == true then
				record.got[badge.key] = true
			end
		end
	end
	local washes = data.washes
	if type(washes) == "number" and washes == washes then
		record.washes = math.clamp(math.floor(washes), 0, Badges.WASHES_MAX)
	end
	record.fiveStar = data.fiveStar == true
	return record
end

return table.freeze(Badges)
