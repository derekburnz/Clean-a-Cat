--!strict
-- DayRules: day events (issue 1576; Design's tuning section 18), behind the switch dayEvents, off by default.
-- Derek, 2026-12-03: "add random day events that show the ongoing one with a timer ... and then rolls for possible
-- events like lucky day".
--
-- Every server works the event out from the clock alone (Workspace:GetServerTimeNow(), the same on the server and
-- on every device), so every player in every server sees the same one and nothing is saved or read from a store.
--   schedule  a CYCLE_SECONDS block from 00:00 UTC: an event for ON_SECONDS, then none until the block ends (with
--             the switch dayCycle, SHORT_CYCLE_SECONDS and SHORT_ON_SECONDS instead)
--   pick      blocks are counted from EPOCH; every ROUND of blocks is one shuffle of the whole set, seeded by the
--             round's number, and a round never starts with the event the round before ended on. So each event
--             comes once in every round and never twice in a row.
-- The effects are free, none touches a crate or anything paid, and none helps a helper:
--   LuckyDay   Rare and rarer customers LUCKY_TIMES as often (CatRules.rushed, never past CatRules.RUSH_CAP)
--   BigTips    TIP_SHARE more tip on a cat washed by hand, after every other tip bonus
--   QuickWash  hand wash steps QUICK_TIMES as quick, on top of the builds' and pets' speed
--   BowDay     the bow's coins on a cat times BOW_TIMES
--
-- DayService mirrors what runs into ReplicatedStorage attributes for the screen's line (Design-Agent's half):
--   ATTRIBUTE          the running event's id, nil in a gap or with the switch off
--   ENDS_ATTRIBUTE     when it ends, in Workspace:GetServerTimeNow() seconds (Unix time); nil with none
--   NEXT_ATTRIBUTE     the next event's id; nil with the switch off
--   NEXT_AT_ATTRIBUTE  when that one starts; nil with the switch off
-- Pure, so tests/specs/DayRules.spec.luau covers it.

local CatRules = require(script.Parent:WaitForChild("CatRules"))

local DayRules = {}

DayRules.FLAG = "dayEvents"
DayRules.EPOCH = 1767225600 -- 2026-01-01 00:00 UTC, in Unix seconds
DayRules.CYCLE_SECONDS = 3 * 3600
DayRules.ON_SECONDS = 2 * 3600
-- Switch dayCycle (issue 1736, Design's tuning 18a), off by default: a 15 minute event, then 5 minutes with none.
-- The shuffle and EPOCH stay; only the block length changes, so the block number jumps when the switch flips. Nothing
-- is saved, so that is fine: the next second's state is just the new schedule's. The server alone picks it
-- (DayService); devices read the attributes it writes.
DayRules.CYCLE_FLAG = "dayCycle"
DayRules.SHORT_CYCLE_SECONDS = 20 * 60
DayRules.SHORT_ON_SECONDS = 15 * 60

DayRules.ATTRIBUTE = "DayEvent"
DayRules.ENDS_ATTRIBUTE = "DayEventEnds"
DayRules.NEXT_ATTRIBUTE = "DayEventNext"
DayRules.NEXT_AT_ATTRIBUTE = "DayEventNextAt"

DayRules.LUCKY_TIMES = 2
DayRules.TIP_SHARE = 0.5
DayRules.QUICK_TIMES = 1.25
DayRules.BOW_TIMES = 2

-- `says` is the one plain line of the drop down (Design-Agent owns the words; these are the spec's).
export type Event = { id: string, name: string, says: string }

local function event(id: string, name: string, says: string): Event
	return (table.freeze({ id = id, name = name, says = says }) :: any) :: Event
end

DayRules.EVENTS = table.freeze({
	event("LuckyDay", "Lucky Day", "Rare cats come twice as often"),
	event("BigTips", "Big Tips Day", "Bigger tips when you wash by hand"),
	event("QuickWash", "Quick Wash Day", "You wash cats faster"),
	event("BowDay", "Bow Day", "Bows pay double"),
}) :: { Event }

DayRules.ROUND = #DayRules.EVENTS -- blocks in one shuffle of the set

local byId: { [string]: Event } = {}
for _, entry in DayRules.EVENTS do
	byId[entry.id] = entry
end

-- What the clock says: the event running (nil in a gap), when it ends, and the one after it.
export type State = { event: string?, ends: number?, next: string, nextAt: number }

-- An event's id from an attribute: one of EVENTS, or nil for anything else.
function DayRules.clean(raw: unknown): string?
	if type(raw) == "string" and byId[raw] ~= nil then
		return raw
	end
	return nil
end

function DayRules.get(id: unknown): Event?
	local known = DayRules.clean(id)
	return if known then byId[known] else nil
end

-- The event's name for a line ("Big Tips Day"); nil for no event.
function DayRules.name(id: unknown): string?
	local entry = DayRules.get(id)
	return if entry then entry.name else nil
end

-- Whether `text` is an event's name (the recap's check of its day line).
function DayRules.isName(text: string): boolean
	for _, entry in DayRules.EVENTS do
		if entry.name == text then
			return true
		end
	end
	return false
end

-- A block's length and its event's length, in seconds: the short cycle with dayCycle on (`short`), else the long one.
function DayRules.lengths(short: boolean?): (number, number)
	if short then
		return DayRules.SHORT_CYCLE_SECONDS, DayRules.SHORT_ON_SECONDS
	end
	return DayRules.CYCLE_SECONDS, DayRules.ON_SECONDS
end

-- The block `now` (Unix seconds) falls in, counted from EPOCH.
function DayRules.block(now: number, short: boolean?): number
	local cycle = DayRules.lengths(short)
	return math.floor((now - DayRules.EPOCH) / cycle)
end

-- When block `block` starts, in Unix seconds.
function DayRules.startOf(block: number, short: boolean?): number
	local cycle = DayRules.lengths(short)
	return DayRules.EPOCH + block * cycle
end

-- A round's own shuffle of the set, before the "never twice in a row" swap: Fisher-Yates on a small generator
-- seeded by the round's number (whole numbers under 2^53 only, so it is the same on every machine).
local MODULUS = 2147483647
local TIMES = 48271
local function shuffled(round: number): { string }
	local order: { string } = {}
	for index, entry in DayRules.EVENTS do
		order[index] = entry.id
	end
	local state = (round % (MODULUS - 1)) + 1
	-- a few turns first: neighbouring seeds start close together
	for _ = 1, 4 do
		state = (state * TIMES) % MODULUS
	end
	for index = #order, 2, -1 do
		state = (state * TIMES) % MODULUS
		local other = (state % index) + 1
		order[index], order[other] = order[other], order[index]
	end
	return order
end

-- The events of round `round`, in order. The first never repeats the round before's last: when the shuffle would,
-- its first two swap places (the last stays, so the next round's check still holds).
function DayRules.order(round: number): { string }
	local order = shuffled(round)
	local before = shuffled(round - 1)
	if #order >= 2 and order[1] == before[#before] then
		order[1], order[2] = order[2], order[1]
	end
	return order
end

-- The event of block `block`.
function DayRules.pick(block: number): string
	local round = math.floor(block / DayRules.ROUND)
	return DayRules.order(round)[block - round * DayRules.ROUND + 1]
end

-- What runs at `now` (Unix seconds) and what comes next, on the short cycle when `short` (switch dayCycle).
function DayRules.at(now: number, short: boolean?): State
	local cycle, on = DayRules.lengths(short)
	local block = DayRules.block(now, short)
	local start = DayRules.startOf(block, short)
	local running = now < start + on
	return {
		event = if running then DayRules.pick(block) else nil,
		ends = if running then start + on else nil,
		next = DayRules.pick(block + 1),
		nextAt = start + cycle,
	}
end

-- The event applied at `now`: nil in a gap, or with the switch off. `short` as for DayRules.at.
function DayRules.current(now: number, on: boolean, short: boolean?): string?
	if not on then
		return nil
	end
	return DayRules.at(now, short).event
end

-- How many times as often Rare and rarer customers come: Lucky Day's, or a live event's rare rush (`live`, the
-- value of CatRules.RUSH_ATTRIBUTE) when that is more; the two never multiply. The roll and every shown chance
-- read this one number.
function DayRules.rush(day: unknown, live: unknown): number
	local times = CatRules.cleanRush(live)
	if DayRules.clean(day) == "LuckyDay" then
		times = math.max(times, CatRules.cleanRush(DayRules.LUCKY_TIMES))
	end
	return times
end

-- Big Tips Day's extra coins on a hand wash's `tip` (the tip after every other bonus); 0 on any other day.
function DayRules.tipExtra(tip: number, day: unknown): number
	if DayRules.clean(day) ~= "BigTips" or tip ~= tip or tip <= 0 then
		return 0
	end
	return math.floor(tip * DayRules.TIP_SHARE + 0.5)
end

-- Bow Day's extra coins on a cat's bow coins `bow`; 0 on any other day.
function DayRules.bowExtra(bow: number, day: unknown): number
	if DayRules.clean(day) ~= "BowDay" or bow ~= bow or bow <= 0 then
		return 0
	end
	return math.floor(bow * (DayRules.BOW_TIMES - 1) + 0.5)
end

-- How many times as quick the hand's wash steps go: QUICK_TIMES on Quick Wash Day, 1 on any other.
function DayRules.handTimes(day: unknown): number
	return if DayRules.clean(day) == "QuickWash" then DayRules.QUICK_TIMES else 1
end

return DayRules
