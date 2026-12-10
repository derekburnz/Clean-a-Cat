--!strict
-- HelperAwayRules: the coins hired helpers earn while the player is away, paid once on the next join (switch
-- helperAway, issue 2785). Derek, 2026-12-10: "I think up to 24h their should be earning offline based on helper
-- income tho its supposed to show in the escape menu that pops up when people go to leave".
--
-- Each helper earns at their level what they would for a steady line of Common cats at dirt level REF_DIRT (one wash,
-- the rest and the walk between cats), times OFFLINE_SHARE so playing stays worth more than waiting, for at most
-- CAP_SECONDS of time away. A short hop (under MIN_SECONDS) earns nothing. The server pays it (HelperAwayService)
-- from the leave time the save loaded with; the leave screen shows the full day's most (PauseSummaryRules) from the
-- same numbers, so the two always agree. Pure, so tests/specs/HelperAwayRules.spec.luau covers it.
local WorkerRules = require(script.Parent:WaitForChild("WorkerRules"))

local HelperAwayRules = {}

HelperAwayRules.FLAG = "helperAway"
-- Player attribute: true when the helpers' part is in this visit's AwayCoins, so the coin pill's tag shows their picture
HelperAwayRules.ATTRIBUTE = "AwayHelpers"

HelperAwayRules.CAP_SECONDS = 24 * 3600 -- Derek: "up to 24h"
HelperAwayRules.MIN_SECONDS = 60 -- a rejoin within a minute earns nothing
HelperAwayRules.OFFLINE_SHARE = 0.5 -- of what the helper earns while the player is here
HelperAwayRules.REF_KIND = "Common" -- the cat the rate assumes (a name off the roster pays like a Common)
HelperAwayRules.REF_DIRT = 2
HelperAwayRules.GAP_SECONDS = 13 -- between two washes: WorkerService's 3 s rest plus about 10 s to fetch the next cat

local function whole(n: unknown): number
	return if type(n) == "number" and n == n and n > 0 and n ~= math.huge then math.floor(n) else 0
end

-- Coins an hour one helper at `level` earns while the player is away (OFFLINE_SHARE already taken off).
function HelperAwayRules.perHour(level: unknown, big: boolean?, ten: boolean?): number
	local at = WorkerRules.levelNow(level, big, ten)
	local pay = WorkerRules.pay(HelperAwayRules.REF_KIND, HelperAwayRules.REF_DIRT, at, big, ten)
	local cycle = WorkerRules.washSeconds(HelperAwayRules.REF_DIRT, at, big, ten)
		+ HelperAwayRules.GAP_SECONDS
	return pay * 3600 / cycle * HelperAwayRules.OFFLINE_SHARE
end

-- The seconds away that count: none under MIN_SECONDS, at most CAP_SECONDS.
function HelperAwayRules.span(seconds: unknown): number
	local s = whole(seconds)
	if s < HelperAwayRules.MIN_SECONDS then
		return 0
	end
	return math.min(s, HelperAwayRules.CAP_SECONDS)
end

-- Whole coins helpers at `levels` (one entry per hired helper) earn over `seconds` away.
function HelperAwayRules.coins(
	levels: { number },
	seconds: unknown,
	big: boolean?,
	ten: boolean?
): number
	local span = HelperAwayRules.span(seconds)
	if span <= 0 then
		return 0
	end
	local rate = 0
	for _, level in levels do
		rate += HelperAwayRules.perHour(level, big, ten)
	end
	return math.floor(rate * span / 3600)
end

-- The levels of the hired helpers in a save's `workers` table (WorkerRules.IDS order), skipping anything not a table.
function HelperAwayRules.levels(workers: unknown): { number }
	local out: { number } = {}
	if type(workers) ~= "table" then
		return out
	end
	for _, id in WorkerRules.IDS do
		local worker = (workers :: any)[id]
		if type(worker) == "table" then
			table.insert(out, WorkerRules.cleanLevel(worker.level))
		end
	end
	return out
end

-- The most helpers at `levels` can earn in one stretch away (the full CAP_SECONDS), for the leave screen.
function HelperAwayRules.most(levels: { number }, big: boolean?, ten: boolean?): number
	return HelperAwayRules.coins(levels, HelperAwayRules.CAP_SECONDS, big, ten)
end

return table.freeze(HelperAwayRules)
