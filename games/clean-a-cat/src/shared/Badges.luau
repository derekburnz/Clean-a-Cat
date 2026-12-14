--!strict
-- Badges (issue 2054): the 10 free Roblox badges a player earns by playing, behind the LiveFlags switch `badges`.
-- Pure (no Roblox services besides reading game.GameId), so tests/specs/Badges.spec.luau checks it. BadgeService
-- (server) reads the save into Facts, asks `due` which badges are earned and awards them.
--
-- A badge is a Roblox profile award (the player's Badges list on their profile, which friends can see). Each one is
-- made once per experience on the Creator Hub, so dev and live have their own ids. Every id here is 0 until issue
-- 2088 creates them; a badge with id 0 is never awarded and never marked, so it is awarded on the first check after
-- its id lands.
--
-- Rules every badge follows (issue 2054): earned by playing only, never lost, never sold. Only free badge slots are
-- used (no Robux badge fee). Nothing here is bought: stars come only from customers, washes from hand washes, the
-- hotel and tiers from coins earned by playing, and the paid helper Lou does not count as a first helper.
--
-- Pictures: assets/clean-a-cat/ui/icons/badges/CleanACat_UI_Badge_<Key>.png (PR 2083, 2086).

local Badges = {}

Badges.FLAG = "badges"

-- What BadgeService reads from a save to judge every rule. All plain numbers and booleans.
export type Facts = {
	washes: number, -- hand washes counted since the switch went on (save.badges.washes)
	openingWashed: boolean, -- the opening's kitten Suds is washed (save.suds is SudsRules.DONE)
	tier: number, -- the spa's tier, 1 to 3: the tier ups built (SpaTierRules) with spaTiers on, else the star tier
	-- (CatRules.TIERS, rareMore's offset taken off)
	builds: number, -- finished stations and rooms (save.stations)
	helpers: number, -- workers hired for coins (save.workers, Lou left out: he comes with a pass)
	pets: number, -- pets owned (save.pets)
	tutorialDone: boolean, -- the first session's tutorial is over: past SpaRules.TUTORIAL_ENDS_AT and a customer served
	hotelOpen: boolean, -- the Cat Hotel is built at the back door (HotelRules.open)
	fiveStar: boolean, -- a wash scored five stars (save.badges.fiveStar)
}

export type Badge = {
	key: string, -- also the picture's name: CleanACat_UI_Badge_<key>
	name: string, -- the badge's name on Roblox (tools/opencloud/badges.tsv makes it with this name)
	rule: (facts: Facts) -> boolean,
}

-- The player's path, in order (Derek, 2026-12-08: about 10 useful milestones, in order, so the badge page reads as a
-- funnel of how many players reach each step). badges.tsv numbers the descriptions the same way and the badges are
-- made in this order, so Roblox lists them top to bottom. (issue 2182) Spa Tier 2 comes before the Cat Hotel: with
-- spaTiers on the hotel waits behind the Third Tub, a tier 2 build.
Badges.LIST = table.freeze({
	table.freeze({
		key = "FirstWash",
		name = "First Wash",
		rule = function(f: Facts): boolean
			return f.openingWashed or f.washes >= 1
		end,
	}),
	table.freeze({
		key = "TutorialDone",
		name = "Tutorial Done",
		rule = function(f: Facts): boolean
			return f.tutorialDone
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
		key = "FiveStarWash",
		name = "Five Star Wash",
		rule = function(f: Facts): boolean
			return f.fiveStar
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
		key = "FirstPet",
		name = "First Pet",
		rule = function(f: Facts): boolean
			return f.pets >= 1
		end,
	}),
	table.freeze({
		key = "SpaTier2",
		name = "Spa Tier 2",
		rule = function(f: Facts): boolean
			return f.tier >= 2
		end,
	}),
	table.freeze({
		key = "HotelOpen",
		name = "Cat Hotel Open",
		rule = function(f: Facts): boolean
			return f.hotelOpen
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
		key = "SpaTier3",
		name = "Spa Tier 3",
		rule = function(f: Facts): boolean
			return f.tier >= 3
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
		FirstWash = 2191652405725657,
		TutorialDone = 1177269208016453,
		FirstHelper = 2908094749024413,
		FiveStarWash = 1486438352266773,
		FirstBuild = 2816983971788136,
		FirstPet = 147492230494772,
		HotelOpen = 1487449859324085,
		SpaTier2 = 3398604370631832,
		Washed100 = 1793523673740542,
		SpaTier3 = 1794574689561056,
	}),
	-- Live badges (issue 2984): made five on 2026-12-13 and five on 2026-12-14 (UTC), free slots only.
	[Badges.LIVE_GAME_ID] = table.freeze({
		FirstWash = 1669225434591346,
		TutorialDone = 1543568517846226,
		FirstHelper = 3199805910229336,
		FiveStarWash = 2432750316071689,
		FirstBuild = 2065435603984543,
		FirstPet = 459616585670034,
		HotelOpen = 3463382880860701,
		SpaTier2 = 899765093519733,
		Washed100 = 94840360538267,
		SpaTier3 = 292476688501404,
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
