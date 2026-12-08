--!strict
-- ProfileRules: the Profile card's numbers (issue 2192, switch profile, off by default). Pure, so
-- tests/specs/ProfileRules.spec.luau covers it.
--
-- The card has two tabs, All time and This week, each a grid of picture tiles (TILES). The week is the leaderboards'
-- week (LeaderboardRules.week: Monday 00:00 UTC). Where each number comes from:
--   seconds       all time: the save's playSeconds with this session (Telemetry.played); week: counted here
--   washes        hand washes (`wash_done`); all time is at least the badges' wash count (save.badges.washes)
--   coins         every coin the save earned (Telemetry.onEconomy, coins in), not the coins held now; coins that
--                 came from a Robux purchase are skipped (ProfileRules.fromRobux, issue 2257)
--   bestStars     the best star score of one wash, 1 to 5 (`wash_stars`)
--   legendary     Legendary customers' cats washed by hand (SpaService's hook "legendary_washed")
--   pets          all time: pets owned now (#save.pets); week: crates opened this week (`crate_opened`)
--   builds        all time: builds finished (save.stations); week: builds finished this week (counted here)
--   friendWashes  washes at a friend's tub (`friend_wash_done`)
-- The counters live in the optional save field `profile` (SaveSchema); an old save has none and starts at 0 when the
-- switch first turns on for it. A newer server's keys inside it are kept.
--
-- RequestProfile() asks (no arguments, once a second); the server answers with Profile(view), view = { name,
-- all = { [key]: number }, week = { [key]: number } }. Only the player's own display name is on the card.
local ProfileRules = {}

ProfileRules.FLAG = "profile"
ProfileRules.REQUEST = "RequestProfile"
ProfileRules.REMOTE = "Profile"
ProfileRules.WINDOW = "Profile"
ProfileRules.REFRESH_SECONDS = 10 -- the open card asks again this often
ProfileRules.COUNT_MAX = 1e12 -- a counter never goes past this (a damaged save stays finite)
ProfileRules.HOOK_LEGENDARY = "legendary_washed"

-- Whether a coins source came from a Robux purchase, so Coins earned skips it: an "IAP" transaction, or the paid
-- CatPass track's grant (logged as Gameplay, sku "catpass_paid").
ProfileRules.ROBUX_SKUS = table.freeze({ catpass_paid = true })
function ProfileRules.fromRobux(transactionType: string, sku: string): boolean
	return transactionType == "IAP" or ProfileRules.ROBUX_SKUS[sku] == true
end

export type Counts = { [string]: number }
export type Record = { week: number, all: Counts, wk: Counts }
export type View = { name: string, all: Counts, week: Counts }
export type Facts = {
	playSeconds: number, -- the save's seconds played, this session included
	badgeWashes: number, -- save.badges.washes, 0 without
	pets: number, -- pets owned now
	builds: number, -- builds finished (save.stations)
}

-- What the save's counters count. "max" keeps the best, "add" adds up.
ProfileRules.KINDS = table.freeze({
	seconds = "add",
	washes = "add",
	coins = "add",
	bestStars = "max",
	legendary = "add",
	pets = "add",
	builds = "add",
	friendWashes = "add",
}) :: { [string]: string }

export type Tile = { key: string, icon: string, label: string, top: Color3, bottom: Color3 }

local function tile(key: string, icon: string, label: string, top: string, bottom: string): Tile
	return {
		key = key,
		icon = icon,
		label = label,
		top = Color3.fromHex(top),
		bottom = Color3.fromHex(bottom),
	}
end

-- In order, left to right then down; each tile's picture is a HUD Icons name. Pictures first: the label is small.
ProfileRules.TILES = table.freeze({
	tile("seconds", "Clock", "Time played", "8FD3FE", "4FA8F0"),
	tile("washes", "QuestWash", "Cats washed", "7EE0D2", "33B8A8"),
	tile("coins", "Coins", "Coins earned", "FFD978", "F2A93B"),
	tile("bestStars", "Star", "Best stars", "FFB3D9", "F06BAE"),
	tile("legendary", "Crown", "Legendary cats", "FF9A8F", "E85A4F"),
	tile("pets", "Pets", "Pets", "C9A8F5", "9466E0"),
	tile("builds", "Build", "Builds", "9BE08A", "4FB948"),
	tile("friendWashes", "Friends", "Friend washes", "FFC28F", "F08A3B"),
}) :: { Tile }

local function count(value: unknown): number
	if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
		return 0
	end
	return math.clamp(math.floor(value), 0, ProfileRules.COUNT_MAX)
end

local function cleanCounts(raw: unknown): Counts
	local out: Counts = {}
	if type(raw) == "table" then
		for key, value in raw :: { [any]: unknown } do
			if type(key) == "string" and #key <= 40 then
				out[key] = count(value)
			end
		end
	end
	return out
end

-- A clean record for `week` from whatever the save holds (nil, damaged or an older week): a new week starts its
-- week counters at 0, and the all time counters stay.
function ProfileRules.clean(raw: unknown, week: number): Record
	local data: { [string]: unknown } = if type(raw) == "table" then raw :: any else {}
	local all = cleanCounts(data.all)
	local wk = if data.week == week then cleanCounts(data.wk) else {}
	return { week = week, all = all, wk = wk }
end

-- Adds `n` (or keeps the best of it, for a "max" key) to both periods. Unknown keys and bad numbers change nothing.
function ProfileRules.add(record: Record, key: string, n: number)
	local kind = ProfileRules.KINDS[key]
	local amount = count(n)
	if kind == nil or amount <= 0 then
		return
	end
	for _, counts in { record.all, record.wk } do
		if kind == "max" then
			counts[key] = math.max(counts[key] or 0, amount)
		else
			counts[key] = math.min((counts[key] or 0) + amount, ProfileRules.COUNT_MAX)
		end
	end
end

-- The numbers the card shows, from the record and what the save already holds.
function ProfileRules.view(name: string, record: Record, facts: Facts): View
	local all: Counts = {}
	local week: Counts = {}
	for key in ProfileRules.KINDS do
		all[key] = record.all[key] or 0
		week[key] = record.wk[key] or 0
	end
	all.seconds = count(facts.playSeconds)
	all.washes = math.max(all.washes, count(facts.badgeWashes))
	all.pets = count(facts.pets)
	all.builds = count(facts.builds)
	return { name = name, all = all, week = week }
end

local function commas(n: number): string
	local text = tostring(math.floor(n))
	local out = text
	while true do
		local changed, k = string.gsub(out, "^(%d+)(%d%d%d)", "%1,%2")
		out = changed
		if k == 0 then
			break
		end
	end
	return out
end

-- How a tile writes its number: time as "1h 04m" or "14m 04s", best stars as "4 / 5" ("-" before the first scored
-- wash), the rest with commas.
function ProfileRules.text(key: string, n: number): string
	local v = count(n)
	if key == "seconds" then
		local hours = v // 3600
		local minutes = (v % 3600) // 60
		if hours > 0 then
			return string.format("%dh %02dm", hours, minutes)
		end
		return string.format("%dm %02ds", minutes, v % 60)
	elseif key == "bestStars" then
		return if v > 0 then `{math.min(v, 5)} / 5` else "-"
	end
	return commas(v)
end

return ProfileRules
