--!strict
-- AchievementRules: tiered achievements (issue 2184, switch achievements; spec docs/design/clean-a-cat/features/
-- tiered-achievements.md). Ongoing goals that never run out: each track counts one thing the player already does
-- (cats washed, great washes, very dirty cats, bows tied, coins earned, crates opened) and has tiers with rising
-- targets, for example 10, then 25, then 50 washes. The listed targets come first; after the last one each tier
-- doubles the target, up to MAX_TIER. A tier reached waits for the player's tap on the Trophies card: one claim
-- takes one tier, pays its coins (and a crate every CRATE_EVERY tiers) and adds CatPass paw points through the
-- `achieve` source (CatPassRules.POINTS: its own small daily limit, so the pass's pace stays as planned).
-- Counting runs while the switch is on from the first join; the card and claims open at OPEN_AT of play, so the
-- first hour stays the goals' and quests' (issue 2182) and no tier pays inside it. With the switch awardsEarly
-- (issue 4296) they open just before the Quests button does, so Quests always has its Awards tab.
-- The save keeps save.achievements (Record): counts and tiers claimed by track key. Pure, so
-- tests/specs/AchievementRules.spec.luau covers it; AchievementService counts and pays, AchievementController and
-- UI/AchievementCard show it.
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local QuestRules = require(script.Parent:WaitForChild("QuestRules"))

local AchievementRules = {}

AchievementRules.FLAG = "achievements"
AchievementRules.CLAIM_REMOTE = "RequestAchievementClaim" -- client to server: track key
AchievementRules.STATE_REMOTE = "Achievements" -- server to client: { Row }
AchievementRules.OPEN_ATTRIBUTE = "AchievementsOpen" -- Player attribute: true once the card is open
AchievementRules.WAITING_ATTRIBUTE = "AchievementsWaiting" -- Player attribute: tracks with a tier waiting (nil for 0)
AchievementRules.WINDOW = "Achievements"
AchievementRules.OPEN_AT = 3600 -- seconds of play before the card opens: the first hour is the goals'
-- (switch awardsEarly, issue 4296, Derek 2026-12-24: "achievement missing from quests menu") the card opens this many
-- seconds of play in instead: 10 before Quests, as both services look every 5 seconds, so the tab is there first
AchievementRules.EARLY_FLAG = "awardsEarly"
AchievementRules.EARLY_AT = QuestRules.OPEN_AT - 10
AchievementRules.MAX_TIER = 20 -- tiers past the listed ones double the target, up to this one
AchievementRules.MAX_COUNT = 1e12
AchievementRules.CRATE_EVERY = 5 -- every fifth tier also gives a normal crate (shown before the claim)
AchievementRules.CRATE = "normal"
-- (switch goldCrates, issue 2628) the 10th, 15th and 20th tiers of a track give a gold crate in place of the normal
-- one: Epic or better pets only, earned here and never sold (CrateRules.GOLD_OF). Its chances show before it opens.
AchievementRules.GOLD_FLAG = "goldCrates"
AchievementRules.GOLD_AT =
	table.freeze({ [10] = "goldBubble", [15] = "goldGarden", [20] = "goldRoyal" }) :: {
		[number]: string,
	}
AchievementRules.COINS_STEP = 100 -- coins for tier n: n * COINS_STEP, at most COINS_MAX
AchievementRules.COINS_MAX = 1500

export type Track = {
	key: string,
	icon: string, -- a UI Icons key: the card's picture for the track
	text: string, -- the track's words, under the picture (the picture carries it)
	targets: { number }, -- the first tiers' targets, rising
	flag: string?, -- a switch the counted thing needs; off, the track is not shown and not counted
}

local function track(
	key: string,
	icon: string,
	text: string,
	targets: { number },
	flag: string?
): Track
	return table.freeze({
		key = key,
		icon = icon,
		text = text,
		targets = table.freeze(targets),
		flag = flag,
	}) :: Track
end

-- In card order. `wash`, `stars`, `dirty` and `bows` count the facts of a hand wash (QuestRules.Facts keys wash,
-- threeStars, dirty and bow); `coins` counts coins earned in play; `crates` counts crates opened.
AchievementRules.TRACKS = table.freeze({
	track("wash", "Sponge", "Wash cats", { 10, 25, 50, 100, 250, 500, 1000 }),
	track("stars", "Star", "Great washes", { 5, 15, 40, 100, 250, 600 }),
	track("coins", "Coins", "Earn coins", { 1000, 5000, 20000, 75000, 250000, 1000000 }),
	track("crates", "Crate", "Open crates", { 3, 10, 25, 60, 150 }, "pets"),
	track("dirty", "Mud", "Very dirty cats", { 5, 15, 40, 100, 250 }, "dirtLevels"),
	track("bows", "Bow", "Tie bows", { 10, 30, 75, 200, 500 }, "bowTiers"),
}) :: { Track }

-- Which wash fact each wash track counts.
AchievementRules.WASH_FACTS = table.freeze({
	wash = "wash",
	stars = "threeStars",
	dirty = "dirty",
	bows = "bow",
}) :: { [string]: string }

local BY_KEY: { [string]: Track } = {}
for _, t in AchievementRules.TRACKS do
	BY_KEY[t.key] = t
end

function AchievementRules.get(key: string): Track?
	return BY_KEY[key]
end

type IsOn = (flag: string) -> boolean

function AchievementRules.shown(t: Track, isOn: IsOn): boolean
	return t.flag == nil or isOn(t.flag)
end

-- Whether the card is open after `played` seconds of play: from OPEN_AT on (EARLY_AT with awardsEarly), and for good.
function AchievementRules.isOpen(played: number, isOn: IsOn): boolean
	local at = if isOn(AchievementRules.EARLY_FLAG)
		then AchievementRules.EARLY_AT
		else AchievementRules.OPEN_AT
	return played >= at
end

-- The count tier `tier` (1 to MAX_TIER) of `t` needs; nil past MAX_TIER.
function AchievementRules.target(t: Track, tier: number): number?
	if tier < 1 or tier > AchievementRules.MAX_TIER or tier ~= math.floor(tier) then
		return nil
	end
	local listed = #t.targets
	if tier <= listed then
		return t.targets[tier]
	end
	return t.targets[listed] * 2 ^ (tier - listed)
end

-- `cosmetic`: (switch cosmeticCrates, issue 4743) Cosmetic Crates, on tiers CosmeticCrateRules.TROPHY_TIERS of each track,
-- where no other crate comes.
export type Reward = { coins: number, crate: string?, cosmetic: number? }

-- What claiming tier `tier` gives. `isOn` reads the switches (goldCrates); nil gives no gold crate.
function AchievementRules.reward(tier: number, isOn: IsOn?): Reward
	local coins =
		math.min(math.max(1, tier) * AchievementRules.COINS_STEP, AchievementRules.COINS_MAX)
	local crate = if tier % AchievementRules.CRATE_EVERY == 0 then AchievementRules.CRATE else nil
	local gold = AchievementRules.GOLD_AT[tier]
	if crate and gold and isOn and isOn(AchievementRules.GOLD_FLAG) then
		crate = gold
	end
	local cosmetic = if isOn
			and CosmeticCrateRules.on(isOn)
			and table.find(CosmeticCrateRules.TROPHY_TIERS, tier)
		then 1
		else nil
	return { coins = coins, crate = crate, cosmetic = cosmetic }
end

-- The save's part.
export type Record = {
	counts: { [string]: number }, -- by track key, 0 to MAX_COUNT
	tiers: { [string]: number }, -- tiers claimed by track key, 0 to MAX_TIER
}

local function whole(raw: unknown, high: number): number
	if type(raw) ~= "number" or raw ~= raw then
		return 0
	end
	return math.clamp(math.floor(raw), 0, high)
end

-- A Record from whatever the save holds (nil before the switch was first on, or a damaged record). Keys of tracks
-- this build does not know are dropped from the clean copy only; the service keeps the raw table in the save.
function AchievementRules.clean(raw: unknown): Record
	local data: { [string]: any } = if type(raw) == "table" then raw :: any else {}
	local counts: { [string]: number } = {}
	local tiers: { [string]: number } = {}
	local rawCounts: { [any]: any } = (
		if type(data.counts) == "table" then data.counts else {}
	) :: any
	local rawTiers: { [any]: any } = (if type(data.tiers) == "table" then data.tiers else {}) :: any
	for _, t in AchievementRules.TRACKS do
		local count = whole(rawCounts[t.key], AchievementRules.MAX_COUNT)
		if count > 0 then
			counts[t.key] = count
		end
		local tier = whole(rawTiers[t.key], AchievementRules.MAX_TIER)
		if tier > 0 then
			tiers[t.key] = tier
		end
	end
	return { counts = counts, tiers = tiers }
end

-- Adds `amount` to `key`'s count. Returns true when that made a new tier ready to claim.
function AchievementRules.add(record: Record, key: string, amount: number): boolean
	local t = BY_KEY[key]
	if t == nil or type(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return false
	end
	local before = AchievementRules.ready(record, t)
	local had = record.counts[key] or 0
	record.counts[key] = math.min(had + math.floor(amount), AchievementRules.MAX_COUNT)
	return AchievementRules.ready(record, t) and not before
end

-- Whether `t`'s next tier is reached and not claimed.
function AchievementRules.ready(record: Record, t: Track): boolean
	local target = AchievementRules.target(t, (record.tiers[t.key] or 0) + 1)
	return target ~= nil and (record.counts[t.key] or 0) >= target
end

-- How many shown tracks have a tier waiting.
function AchievementRules.waiting(record: Record, isOn: IsOn): number
	local n = 0
	for _, t in AchievementRules.TRACKS do
		if AchievementRules.shown(t, isOn) and AchievementRules.ready(record, t) then
			n += 1
		end
	end
	return n
end

-- Takes `key`'s next tier when it is reached: marks it claimed and returns the tier and its reward; nil otherwise.
-- One tier per claim, so a player far past several tiers taps once for each.
function AchievementRules.claim(record: Record, key: string, isOn: IsOn): (number?, Reward?)
	local t = BY_KEY[key]
	if t == nil or not AchievementRules.shown(t, isOn) or not AchievementRules.ready(record, t) then
		return nil, nil
	end
	local tier = (record.tiers[key] or 0) + 1
	record.tiers[key] = tier
	return tier, AchievementRules.reward(tier, isOn)
end

-- One row of the card, as the server sends it.
export type Row = {
	key: string,
	icon: string,
	text: string,
	tier: number, -- tiers claimed
	count: number,
	target: number, -- the next tier's target; the last target when every tier is claimed
	from: number, -- the target already passed (0 at tier 0), where the bar starts
	ready: boolean,
	done: boolean, -- every tier claimed
	coins: number, -- the next tier's coins
	crate: boolean, -- the next tier also gives a crate
	crateKind: string?, -- (goldCrates) which crate: "normal", or a gold one at tiers 10, 15 and 20; (cosmeticCrates)
	-- CosmeticCrateRules.KIND at a tier that gives a Cosmetic Crate
}

function AchievementRules.rows(record: Record, isOn: IsOn): { Row }
	local out: { Row } = {}
	for _, t in AchievementRules.TRACKS do
		if AchievementRules.shown(t, isOn) then
			local tier = record.tiers[t.key] or 0
			local nextTarget = AchievementRules.target(t, tier + 1)
			local reward = AchievementRules.reward(tier + 1, isOn)
			table.insert(out, {
				key = t.key,
				icon = t.icon,
				text = t.text,
				tier = tier,
				count = record.counts[t.key] or 0,
				target = nextTarget or AchievementRules.target(t, tier) or 0,
				from = AchievementRules.target(t, tier) or 0,
				ready = AchievementRules.ready(record, t),
				done = nextTarget == nil,
				coins = reward.coins,
				crate = reward.crate ~= nil or reward.cosmetic ~= nil,
				crateKind = if reward.cosmetic then CosmeticCrateRules.KIND else reward.crate,
			})
		end
	end
	return out
end

local function num(raw: unknown): number
	return if type(raw) == "number" and raw == raw then math.max(0, raw) else 0
end

-- The rows from what the client received: only known tracks, numbers made safe. For the controller.
function AchievementRules.cleanRows(raw: unknown): { Row }
	local out: { Row } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, entry in raw :: { any } do
		if type(entry) == "table" and type(entry.key) == "string" then
			local t = BY_KEY[entry.key]
			if t then
				table.insert(out, {
					key = t.key,
					icon = t.icon,
					text = t.text,
					tier = math.floor(num(entry.tier)),
					count = num(entry.count),
					target = num(entry.target),
					from = num(entry.from),
					ready = entry.ready == true,
					done = entry.done == true,
					coins = num(entry.coins),
					crate = entry.crate == true,
					-- (issue 2961) the gold crate the server named at tiers 10, 15 and 20 reaches the card
					crateKind = if type(entry.crateKind) == "string" then entry.crateKind else nil,
				})
			end
		end
	end
	return out
end

-- The bar's fill for `row`, 0 to 1: from the tier passed to the next.
function AchievementRules.fill(row: Row): number
	if row.done or row.ready then
		return 1
	end
	local span = row.target - row.from
	if span <= 0 then
		return 0
	end
	return math.clamp((row.count - row.from) / span, 0, 1)
end

-- A short number for the bar: 950, 1.2k, 25k, 1.5M.
function AchievementRules.short(n: number): string
	n = math.floor(n)
	if n < 1000 then
		return tostring(n)
	elseif n < 1e6 then
		local k = n / 1000
		return if k < 10 and n % 1000 ~= 0
			then string.format("%.1fk", math.floor(k * 10) / 10)
			else `{math.floor(k)}k`
	end
	local m = n / 1e6
	return if m < 10 and n % 1e6 ~= 0
		then string.format("%.1fM", math.floor(m * 10) / 10)
		else `{math.floor(m)}M`
end

return table.freeze(AchievementRules)
