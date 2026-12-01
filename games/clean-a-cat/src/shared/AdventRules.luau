--!strict
-- AdventRules: the Christmas advent calendar (issue 1394; Design's tuning section 16). Behind the switch advent, off
-- by default. Free: nothing random behind a closed door, nothing for Robux, so rule 9 does not apply (a crate door
-- gives a crate, and its odds show as everywhere else when it is opened).
--
-- Dates, from the server clock only: door 1 opens Dec 1 at 17:00 UTC (noon ET), one more door every 24 h, door 24
-- on Dec 24. The calendar closes Jan 3 at 17:00 UTC; doors still shut then are gone.
-- Catch-up: today's door always opens. A player who is behind may also open up to CATCH_UP earlier doors a day,
-- lowest first. No streak, no penalty: a missed door reads "Ready", never "Missed". A late start is covered the same
-- way: every door whose date has passed counts as behind.
-- Prizes reuse the check in card's rewards (CheckinRules.Reward), paid by CheckinService.give. Doors 6, 12, 18 and 24
-- are the gold doors.
--
-- The server keeps the Player attribute ATTRIBUTE: one letter per door, in order ("o" opened, "r" ready, "l" later),
-- nil while the switch is off or the calendar is closed. Pure, so tests/specs/AdventRules.spec.luau covers it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))

local AdventRules = {}

AdventRules.FLAG = "advent"
AdventRules.REMOTE = "RequestAdventDoor"
AdventRules.ATTRIBUTE = "AdventDoors"
AdventRules.DOORS = 24
AdventRules.CATCH_UP = 2 -- earlier doors a player may open a day, on top of today's
AdventRules.OPEN_HOUR = 17 -- UTC: door 1 at 17:00 on Dec 1, and the calendar closes at 17:00 on Jan 3
AdventRules.CLOSE_DAY = 3 -- January
AdventRules.DAY = 86400
AdventRules.GOLD =
	table.freeze({ [6] = true, [12] = true, [18] = true, [24] = true }) :: { [number]: boolean }

AdventRules.OPENED = "o"
AdventRules.READY = "r"
AdventRules.LATER = "l"

type Reward = CheckinRules.Reward

local MINUTE = 60

-- Design's prizes, door by door (tuning section 16).
AdventRules.PRIZES = table.freeze({
	table.freeze({ coins = 200, text = "200 coins" } :: Reward),
	table.freeze({ crate = "normal", text = "Crate" } :: Reward),
	table.freeze({ coins = 250, text = "250 coins" } :: Reward),
	table.freeze({ lucky = 10 * MINUTE, text = "Lucky Hour 10 min" } :: Reward),
	table.freeze({ coins = 300, text = "300 coins" } :: Reward),
	table.freeze({ crate = "good", coins = 500, text = "Cute crate + 500 coins" } :: Reward),
	table.freeze({ coins = 350, text = "350 coins" } :: Reward),
	table.freeze({ crate = "normal", text = "Crate" } :: Reward),
	table.freeze({ coins = 400, text = "400 coins" } :: Reward),
	table.freeze({ lucky = 15 * MINUTE, text = "Lucky Hour 15 min" } :: Reward),
	table.freeze({ coins = 500, text = "500 coins" } :: Reward),
	table.freeze({ crate = "star", coins = 750, text = "Star crate + 750 coins" } :: Reward),
	table.freeze({ coins = 600, text = "600 coins" } :: Reward),
	table.freeze({ lucky = 10 * MINUTE, text = "Lucky Hour 10 min" } :: Reward),
	table.freeze({ coins = 700, text = "700 coins" } :: Reward),
	table.freeze({ crate = "normal", crates = 2, text = "2 crates" } :: Reward),
	table.freeze({ coins = 800, text = "800 coins" } :: Reward),
	table.freeze(
		{ nextBow = true, worth = 1500, coins = 1000, text = "Next bow + 1000 coins" } :: Reward
	),
	table.freeze({ coins = 900, text = "900 coins" } :: Reward),
	table.freeze({ crate = "good", text = "Cute crate" } :: Reward),
	table.freeze({ coins = 1000, text = "1000 coins" } :: Reward),
	table.freeze({ lucky = 20 * MINUTE, text = "Lucky Hour 20 min" } :: Reward),
	table.freeze({ coins = 1200, text = "1200 coins" } :: Reward),
	table.freeze({ crate = "star", coins = 2500, text = "Star crate + 2500 coins" } :: Reward),
}) :: { Reward }

-- Seconds since 1970 of `year`-`month`-`day` at `hour`:00 UTC (the days-from-civil sum, so no time zone is involved).
function AdventRules.utc(year: number, month: number, day: number, hour: number): number
	local y = if month <= 2 then year - 1 else year
	local era = (if y >= 0 then y else y - 399) // 400
	local yoe = y - era * 400
	local mp = (month + 9) % 12
	local doy = (153 * mp + 2) // 5 + day - 1
	local doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
	local days = era * 146097 + doe - 719468
	return days * AdventRules.DAY + hour * 3600
end

-- When door 1 of `year`'s calendar opens.
function AdventRules.start(year: number): number
	return AdventRules.utc(year, 12, 1, AdventRules.OPEN_HOUR)
end

-- When `year`'s calendar closes (Jan 3 of the next year).
function AdventRules.close(year: number): number
	return AdventRules.utc(year + 1, 1, AdventRules.CLOSE_DAY, AdventRules.OPEN_HOUR)
end

-- The calendar running at `now`: its year, or nil outside Dec 1 17:00 to Jan 3 17:00 UTC.
function AdventRules.season(now: number): number?
	local year = os.date("!*t", now).year :: number
	for _, y in { year, year - 1 } do
		if now >= AdventRules.start(y) and now < AdventRules.close(y) then
			return y
		end
	end
	return nil
end

-- The calendar day at `now`: 1 from door 1's time, one more every 24 h (past 24 after Christmas Eve).
function AdventRules.dayIndex(year: number, now: number): number
	return (now - AdventRules.start(year)) // AdventRules.DAY + 1
end

-- Today's door: the newest door whose time has passed, 0 before door 1.
function AdventRules.today(year: number, now: number): number
	return math.clamp(AdventRules.dayIndex(year, now), 0, AdventRules.DOORS)
end

-- The save's record for `year`: a record from another year (or a damaged one) starts afresh. Changes `advent`.
function AdventRules.fresh(advent: { [string]: any }, year: number)
	if advent.year ~= year or type(advent.opened) ~= "table" then
		advent.year = year
		advent.opened = {}
		advent.day = 0
		advent.caught = 0
	end
end

local function openedSet(opened: { any }): { [number]: boolean }
	local set: { [number]: boolean } = {}
	for _, door in opened do
		if type(door) == "number" and door >= 1 and door <= AdventRules.DOORS and door % 1 == 0 then
			set[door] = true
		end
	end
	return set
end

-- Catch-up doors left today.
local function catchUpLeft(advent: { [string]: any }, dayIndex: number): number
	local caught = if advent.day == dayIndex and type(advent.caught) == "number"
		then advent.caught
		else 0
	return math.max(0, AdventRules.CATCH_UP - caught)
end

-- Each door's state at `now`, in order (OPENED, READY or LATER), for a record already made fresh for `year`.
function AdventRules.states(advent: { [string]: any }, year: number, now: number): { string }
	local opened = openedSet(advent.opened)
	local today = AdventRules.today(year, now)
	local left = catchUpLeft(advent, AdventRules.dayIndex(year, now))
	local out: { string } = {}
	for door = 1, AdventRules.DOORS do
		if opened[door] then
			out[door] = AdventRules.OPENED
		elseif door == today then
			out[door] = AdventRules.READY
		elseif door < today and left > 0 then
			out[door] = AdventRules.READY
			left -= 1
		else
			out[door] = AdventRules.LATER
		end
	end
	return out
end

-- The Player attribute's value: one letter per door.
function AdventRules.encode(states: { string }): string
	return table.concat(states)
end

-- Reads the attribute back: the states, or nil for anything that is not 24 known letters.
function AdventRules.decode(value: unknown): { string }?
	if type(value) ~= "string" or #value ~= AdventRules.DOORS then
		return nil
	end
	local out: { string } = {}
	for door = 1, AdventRules.DOORS do
		local letter = string.sub(value, door, door)
		if
			letter ~= AdventRules.OPENED
			and letter ~= AdventRules.READY
			and letter ~= AdventRules.LATER
		then
			return nil
		end
		out[door] = letter
	end
	return out
end

-- How many doors are ready.
function AdventRules.readyCount(states: { string }): number
	local count = 0
	for _, state in states do
		if state == AdventRules.READY then
			count += 1
		end
	end
	return count
end

-- Opens `door` at `now` if it is ready: marks it in the record and returns its prize, or nil. Changes `advent`.
function AdventRules.open(advent: { [string]: any }, door: number, now: number): Reward?
	local year = AdventRules.season(now)
	if year == nil then
		return nil
	end
	AdventRules.fresh(advent, year)
	local states = AdventRules.states(advent, year, now)
	if states[door] ~= AdventRules.READY then
		return nil
	end
	if door < AdventRules.today(year, now) then
		local dayIndex = AdventRules.dayIndex(year, now)
		if advent.day ~= dayIndex then
			advent.day = dayIndex
			advent.caught = 0
		end
		advent.caught += 1
	end
	table.insert(advent.opened, door)
	return AdventRules.PRIZES[door]
end

-- The words for door `door`'s prize, with the crates under their current names. `isOn` stands in for LiveFlags.isOn.
function AdventRules.textFor(door: number, isOn: ((flag: string) -> boolean)?): string
	local prize = AdventRules.PRIZES[door]
	if prize == nil then
		return ""
	end
	return if prize.crate == "good" then CheckinRules.textFor(prize, 1, isOn) else prize.text
end

-- The door's prize in at most two short lines, for its tile ("Star crate", "+750 coins").
function AdventRules.lines(door: number, isOn: ((flag: string) -> boolean)?): { string }
	local prize = AdventRules.PRIZES[door]
	if prize == nil then
		return {}
	end
	local coins = prize.coins or 0
	local first: string
	if prize.crate then
		local count = prize.crates or 1
		first = if count > 1
			then `{count} crates`
			elseif prize.crate == "good" then CheckinRules.nameOf(prize, isOn)
			elseif prize.crate == "star" then "Star crate"
			else "Crate"
	elseif prize.nextBow then
		first = "Next bow"
	elseif prize.lucky then
		return { "Lucky Hour", `{prize.lucky // 60} min` }
	else
		return { `{coins} coins` }
	end
	return if coins > 0 then { first, `+{coins} coins` } else { first }
end

return table.freeze(AdventRules)
