--!strict
-- AdventRules: the advent calendar of the Winter Bells event (issue 2178; Derek 2026-12-08: "the advent calendar idea
-- (can just have beginning rewards grayed out and missed"). 24 doors: door d is the UTC calendar day December d, and it
-- opens only on its own UTC day, only once, and only while the event runs (switch advent with christmasEvent, inside
-- ChristmasRules.START and FINISH). A day that passes without its door opened is missed for good, so the doors before
-- the event starts (ChristmasRules.START: 1 to 9 with the 10 December 00:00 UTC start, issue 2685) and before the player's first join show grey.
-- Door 24 is the big star: a star the player keeps (STAR, owned once door 24 is in the save) and some coins.
-- No door pays bells, so the calendar never doubles the booth's daily bell gift; doors pay small coins, spa supplies
-- and one Bubble Crate. Free for everyone: nothing is sold for Robux, nothing is random and no day can be bought back.
-- The server decides which door is open (AdventService); the client sends only a door number (REMOTE).
-- Pure, so tests/specs/AdventRules.spec.luau covers it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))

local AdventRules = {}

AdventRules.FLAG = "advent"
AdventRules.EVENT_FLAG = ChristmasRules.FLAG
AdventRules.REMOTE = "OpenAdventDoor" -- client to server: (door: 1 to DOORS)
AdventRules.WINDOW = "Advent"
AdventRules.DOORS = 24
AdventRules.STAR_DOOR = 24
AdventRules.STAR = "AdventStar" -- the star door 24 gives, kept for good
-- (switch adventTwoDays, issue 2965) Each door stays open through the next UTC day too, so in the US a door is
-- still there on the evening of its own date (a UTC day ends at 7 PM ET): door 24, the kept star, no longer shuts
-- at 7 PM ET on Christmas Eve. Still capped at the event's FINISH. With it off a door keeps its one UTC day.
AdventRules.LONG_FLAG = "adventTwoDays"
-- (switch adventToday, issue 3802, Derek 2026-12-21: "don't let users claim previous days for advent just their
-- current day") Only one door at a time: door d is open for the US Eastern date December d, from 00:00 ET (05:00 UTC,
-- EST has no daylight time in December) to 00:00 ET the next day. Yesterday's door is missed at midnight ET, and the
-- star door still lasts all of Christmas Eve in the US. It wins over adventTwoDays. Server-side: the client's own
-- clock or time zone is never asked, so no player can pick a day.
AdventRules.TODAY_FLAG = "adventToday"
AdventRules.EASTERN_SHIFT = 5 * 3600 -- 00:00 ET is 05:00 UTC in December
AdventRules.DECEMBER_1 = 1796083200 -- Tue 2026-12-01 00:00 UTC: door 1's day
-- Player attribute: the doors this player opened, as "12,13,18" ("" for none); nil while the calendar is not running.
AdventRules.OPENED_ATTRIBUTE = "AdventOpened"

local DAY = 86400

type Reward = CheckinRules.Reward

local function coins(n: number): Reward
	return { coins = n, text = `{n} coins` } :: Reward
end

local function supply(item: string, uses: number, name: string): Reward
	return {
		supplies = { { item = item, uses = uses } },
		text = `{uses} {name}`,
		short = `x{uses}`,
	} :: Reward
end

local SHAMPOO, SOAP, BOMB = SupplyRules.SHAMPOO, SupplyRules.SOAP, SupplyRules.BOMB

-- What each door gives, door 1 first. No bells anywhere (the booth's gift is the bells' daily return).
AdventRules.REWARDS = table.freeze({
	coins(150),
	supply(SHAMPOO, 3, "Bubble Shampoo"),
	coins(200),
	supply(SOAP, 3, "Speedy Soap"),
	coins(250),
	supply(BOMB, 1, "Catnip Bubble Bomb"),
	coins(300),
	supply(SHAMPOO, 3, "Bubble Shampoo"),
	coins(300),
	supply(SOAP, 3, "Speedy Soap"),
	coins(350),
	table.freeze({
		supplies = { { item = SHAMPOO, uses = 3 }, { item = SOAP, uses = 3 } },
		text = "3 Bubble Shampoo + 3 Speedy Soap",
		short = "x6",
	} :: Reward),
	coins(300),
	supply(BOMB, 1, "Catnip Bubble Bomb"),
	coins(350),
	supply(SHAMPOO, 5, "Bubble Shampoo"),
	coins(400),
	table.freeze({ crate = "normal", text = "Bubble Crate", short = "x1" } :: Reward),
	supply(SOAP, 5, "Speedy Soap"),
	coins(400),
	supply(BOMB, 2, "Catnip Bubble Bombs"),
	coins(500),
	table.freeze({
		supplies = { { item = SHAMPOO, uses = 5 }, { item = SOAP, uses = 5 } },
		text = "5 Bubble Shampoo + 5 Speedy Soap",
		short = "x10",
	} :: Reward),
	table.freeze({ coins = 500, text = "The big star + 500 coins", short = "Star" } :: Reward),
}) :: { Reward }

-- (switch snowCrate, issue 2673; spec features/snow-crate.md) Doors 12 and 22 each give one
-- Snow Crate on top of their prize while the switch is on. Nothing is taken off any door; with it off they are as
-- before. Earned only, never sold.
AdventRules.SNOW_DOORS = table.freeze({ 12, 22 }) :: { number }

-- How many Snow Crates door `door` adds with the switch `snowOn`: 1 or 0.
function AdventRules.snowCrates(door: number, snowOn: boolean): number
	return if snowOn and table.find(AdventRules.SNOW_DOORS, door) then 1 else 0
end

-- Door `door`'s reward in words, with its Snow Crate when it has one: "500 coins + Snow Crate".
function AdventRules.rewardText(door: number, snowOn: boolean): string
	local reward = AdventRules.REWARDS[door]
	local text = if reward then reward.text else ""
	return if AdventRules.snowCrates(door, snowOn) > 0 then `{text} + Snow Crate` else text
end

export type State = "open" | "today" | "missed" | "later"

-- How long each door stays open: nil or false one UTC day, true two UTC days (adventTwoDays), "eastern" one US
-- Eastern day (adventToday).
export type Span = boolean | "eastern"

-- The span the two switches give: adventToday wins over adventTwoDays.
function AdventRules.span(long: boolean, today: boolean): Span
	if today then
		local eastern: Span = "eastern"
		return eastern
	end
	return long
end

-- Whether the calendar runs at `now`: both switches on and inside the event's dates.
function AdventRules.running(on: boolean, eventOn: boolean, now: number): boolean
	return on and ChristmasRules.running(eventOn, now)
end

-- The time door `door` can open from and the time it stops: its UTC day (with `long` true, switch adventTwoDays, its
-- UTC day and the next; with "eastern", switch adventToday, its US Eastern day), inside the event's dates.
-- `from >= to` for a door whose whole time is outside the event.
function AdventRules.window(door: number, long: Span?): (number, number)
	local dayStart = AdventRules.DECEMBER_1 + (door - 1) * DAY
	if long == "eastern" then
		dayStart += AdventRules.EASTERN_SHIFT
	end
	local days = if long == true then 2 else 1
	return math.max(dayStart, ChristmasRules.START),
		math.min(dayStart + days * DAY, ChristmasRules.FINISH)
end

-- A clean opened list: whole door numbers 1 to DOORS, once each, smallest first.
function AdventRules.clean(raw: unknown): { number }
	local out: { number } = {}
	if type(raw) == "table" then
		for _, value in raw :: { unknown } do
			if
				type(value) == "number"
				and value == math.floor(value)
				and value >= 1
				and value <= AdventRules.DOORS
				and not table.find(out, value)
			then
				table.insert(out, value)
			end
		end
	end
	table.sort(out)
	return out
end

-- Door `door`'s state at `now`: opened, open to tap now, missed for good, or still to come.
-- `long`: the switch adventTwoDays (each door open two UTC days), so two doors can be "today" at once.
function AdventRules.state(
	door: number,
	opened: { number },
	now: number,
	running: boolean,
	long: Span?
): State
	if table.find(opened, door) then
		return "open"
	end
	local from, to = AdventRules.window(door, long)
	if from >= to or now >= to then
		return "missed"
	end
	if running and now >= from then
		return "today"
	end
	return "later"
end

-- The door `raw` names, when it may be opened now: a whole number 1 to DOORS whose day it is, not opened yet.
function AdventRules.canOpen(
	raw: unknown,
	opened: { number },
	now: number,
	running: boolean,
	long: Span?
): number?
	if type(raw) ~= "number" or raw ~= math.floor(raw) or raw < 1 or raw > AdventRules.DOORS then
		return nil
	end
	local door = raw :: number
	return if AdventRules.state(door, opened, now, running, long) == "today" then door else nil
end

-- The door to tap now, or nil. With `long` the older of two open doors comes first: it shuts sooner.
function AdventRules.today(
	opened: { number },
	now: number,
	running: boolean,
	long: Span?
): number?
	for door = 1, AdventRules.DOORS do
		if AdventRules.state(door, opened, now, running, long) == "today" then
			return door
		end
	end
	return nil
end

-- When the next door opens after `now` (a server time), or nil when none is left.
function AdventRules.nextAt(now: number, long: Span?): number?
	for door = 1, AdventRules.DOORS do
		local from, to = AdventRules.window(door, long)
		if from < to and from > now then
			return from
		end
	end
	return nil
end

-- Whether the save owns the big star: door 24 opened.
function AdventRules.ownsStar(opened: { number }): boolean
	return table.find(opened, AdventRules.STAR_DOOR) ~= nil
end

-- The opened list as the Player attribute holds it, and back.
function AdventRules.encode(opened: { number }): string
	local parts = {}
	for _, door in opened do
		table.insert(parts, tostring(door))
	end
	return table.concat(parts, ",")
end

function AdventRules.decode(raw: unknown): { number }
	local out = {}
	if type(raw) == "string" then
		for part in string.gmatch(raw, "%d+") do
			table.insert(out, tonumber(part))
		end
	end
	return AdventRules.clean(out)
end

-- The card's view of one door.
export type Door = {
	door: number,
	state: State,
	icon: string, -- the reward's picture (Icons)
	amount: string, -- the number under it: "300", "x3"
	big: boolean, -- door 24, the big star
	say: string, -- what a screen reader says
}

-- The reward's picture.
function AdventRules.iconOf(reward: Reward, door: number): string
	if door == AdventRules.STAR_DOOR then
		return "Star"
	elseif reward.crate then
		return "CrateBubble"
	elseif reward.supplies and reward.supplies[1] then
		local item = reward.supplies[1].item
		return if item == SHAMPOO
			then "SupplyShampoo"
			elseif item == SOAP then "SupplySoap"
			else "SupplyBomb"
	end
	return "Coins"
end

-- The card's doors, door 1 first.
function AdventRules.doors(
	opened: { number },
	now: number,
	running: boolean,
	long: Span?
): { Door }
	local out: { Door } = {}
	for door = 1, AdventRules.DOORS do
		local reward = AdventRules.REWARDS[door]
		local state: State = AdventRules.state(door, opened, now, running, long)
		local amount = if reward.coins and door ~= AdventRules.STAR_DOOR
			then tostring(reward.coins)
			else reward.short or ""
		local say = if state == "open"
			then `Door {door}: {reward.text}, opened`
			elseif state == "today" then `Door {door}: open it now`
			elseif state == "missed" then `Door {door}: missed`
			else `Door {door}: opens on December {door}`
		local entry: Door = {
			door = door,
			state = state,
			icon = AdventRules.iconOf(reward, door),
			amount = amount,
			big = door == AdventRules.STAR_DOOR,
			say = say,
		}
		table.insert(out, entry)
	end
	return out
end

return table.freeze(AdventRules)
