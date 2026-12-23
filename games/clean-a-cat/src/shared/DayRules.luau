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
--   BuildDay   (switch buildDay, issue 1994) build timers run BUILD_TIMES as fast; only in the set with the switch on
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
-- Switch buildDay (issue 1994; Derek 2026-12-07: "an event day that is construction time boost day ... have it make
-- construction timers go by 5x faster during the event to entice people into staying and doing all their building"),
-- off by default: Speedy Build Day joins the set, so each round of blocks has five events. While it runs, build time
-- passes BUILD_TIMES as fast. A build's end time is worked out once, when it starts, from the schedule ahead
-- (DayRules.finishAt), so the part of it inside any Speedy Build Day window is quick, with nothing saved and nothing
-- moved later. A build started with the switch off keeps its plain end time.
DayRules.BUILD_FLAG = "buildDay"
DayRules.BUILD_TIMES = 5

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
-- its line is "5x" beside the hammer (Design-Agent, 2026-12-08), so a child reads it from the picture
DayRules.BUILD_EVENT = event("BuildDay", "Speedy Build Day", "5x")
-- The set with Speedy Build Day (switch buildDay): the four, then it.
DayRules.WITH_BUILD = table.freeze({
	DayRules.EVENTS[1],
	DayRules.EVENTS[2],
	DayRules.EVENTS[3],
	DayRules.EVENTS[4],
	DayRules.BUILD_EVENT,
}) :: { Event }

DayRules.ROUND = #DayRules.EVENTS -- blocks in one shuffle of the set (without Speedy Build Day)

-- The set in use: with Speedy Build Day when `withBuild` (switch buildDay).
function DayRules.set(withBuild: boolean?): { Event }
	return if withBuild then DayRules.WITH_BUILD else DayRules.EVENTS
end

local byId: { [string]: Event } = {}
for _, entry in DayRules.WITH_BUILD do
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
	for _, entry in DayRules.WITH_BUILD do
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
local function shuffled(round: number, withBuild: boolean?): { string }
	local order: { string } = {}
	for index, entry in DayRules.set(withBuild) do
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
-- its first two swap places (the last stays, so the next round's check still holds). `withBuild`: switch buildDay.
function DayRules.order(round: number, withBuild: boolean?): { string }
	local order = shuffled(round, withBuild)
	local before = shuffled(round - 1, withBuild)
	if #order >= 2 and order[1] == before[#before] then
		order[1], order[2] = order[2], order[1]
	end
	return order
end

-- The event of block `block`.
function DayRules.pick(block: number, withBuild: boolean?): string
	local size = #DayRules.set(withBuild)
	local round = math.floor(block / size)
	return DayRules.order(round, withBuild)[block - round * size + 1]
end

-- What runs at `now` (Unix seconds) and what comes next, on the short cycle when `short` (switch dayCycle), with
-- Speedy Build Day in the set when `withBuild` (switch buildDay).
function DayRules.at(now: number, short: boolean?, withBuild: boolean?): State
	local cycle, on = DayRules.lengths(short)
	local block = DayRules.block(now, short)
	local start = DayRules.startOf(block, short)
	local running = now < start + on
	return {
		event = if running then DayRules.pick(block, withBuild) else nil,
		ends = if running then start + on else nil,
		next = DayRules.pick(block + 1, withBuild),
		nextAt = start + cycle,
	}
end

-- The first event to start after `after` (switch eventDing, issue 4028: the event message is due when it starts): its
-- id, its start and its end. `short` and `withBuild` as for DayRules.at.
export type Start = { id: string, start: number, ends: number? }
function DayRules.nextStart(after: number, short: boolean?, withBuild: boolean?): Start
	local _, length = DayRules.lengths(short)
	local state = DayRules.at(after, short, withBuild)
	return { id = state.next, start = state.nextAt, ends = state.nextAt + length }
end

-- The event applied at `now`: nil in a gap, or with the switch off. `short` as for DayRules.at.
function DayRules.current(now: number, on: boolean, short: boolean?, withBuild: boolean?): string?
	if not on then
		return nil
	end
	return DayRules.at(now, short, withBuild).event
end

local LOOK_AHEAD = 64 -- blocks walked at most; every round of five has one Speedy Build Day, so 64 is far more

-- When a build of `seconds` started at `now` ends, with every Speedy Build Day window ahead counted BUILD_TIMES as
-- fast. Plain `now + seconds` unless `on` (dayEvents) and `withBuild` (buildDay) are both on. `short` as for at.
function DayRules.finishAt(
	now: number,
	seconds: number,
	on: boolean,
	short: boolean?,
	withBuild: boolean?
): number
	if not (on and withBuild) or seconds ~= seconds or seconds <= 0 or now ~= now then
		return now + seconds
	end
	local cycle, length = DayRules.lengths(short)
	local work = seconds
	local at = now
	local block = DayRules.block(now, short)
	for _ = 1, LOOK_AHEAD do
		local start = DayRules.startOf(block, short)
		local ends = start + length
		if DayRules.pick(block, true) == DayRules.BUILD_EVENT.id and at < ends then
			-- plain time up to the window, then the window at BUILD_TIMES
			local from = math.max(at, start)
			if work <= from - at then
				return at + work
			end
			work -= from - at
			local quick = (ends - from) * DayRules.BUILD_TIMES
			if work <= quick then
				return from + work / DayRules.BUILD_TIMES
			end
			work -= quick
			at = ends
		end
		block += 1
		if at + work <= start + cycle then
			return at + work
		end
	end
	return at + work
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
