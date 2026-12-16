--!strict
-- EventRules: live events (issue 1399; Design's tuning section 17), behind the switch liveEvents, off by default.
-- The events workflow (.github/workflows/events.yml, tools/opencloud/events.sh) writes a list of events to the
-- DataStore STORE, entry ENTRY. Every server reads it once a minute (EventService), and the server clock starts and
-- ends each event on every server together, with no publish.
--
-- A record: { id = "weekend1", start = <unix seconds>, ["end"] = <unix seconds>, effects = { coins = 2, ... } }.
-- Every effect is free and none touches a paid random item. A record with anything outside the caps below, an
-- effect we do not know, or a length outside MIN_SECONDS to MAX_SECONDS is dropped whole, never clamped.
--   coins      wash coins times this, 1 to 2. With Lucky Hour the two add, never multiply: 2x and Lucky pay 3x
--   visitors   special visitors this many times as often, 1 to 3
--   rareRush   Rare and rarer cats this many times as often in the line, 1 to 2; never touches crates
--   freeBow    true: the next bow tier for washing FREE_BOW_WASHES cats during the event, once an event
-- At most MAX_AT_ONCE events run at once (the earliest started), and two that share an effect never stack: the
-- larger value wins.
--
-- The server mirrors what runs into ReplicatedStorage attributes for the banner (ATTRIBUTE_PREFIX .. effect = the
-- value, and .. effect .. "Ends" = when it ends). Pure, so tests/specs/EventRules.spec.luau covers it.

local EventRules = {}

EventRules.FLAG = "liveEvents"
EventRules.STORE = "CleanACat_Events"
EventRules.ENTRY = "events"
EventRules.ATTRIBUTE_PREFIX = "Event_"
EventRules.ENDS_SUFFIX = "Ends"
EventRules.MIN_SECONDS = 30 * 60
EventRules.MAX_SECONDS = 72 * 3600
EventRules.MAX_AT_ONCE = 2
EventRules.MAX_EVENTS = 50 -- records read from the list; the rest are ignored
EventRules.FREE_BOW_WASHES = 3
EventRules.FREE_BOW_WORTH = 1500 -- coins instead when every bow tier is owned
EventRules.WASHES_KEPT = 20 -- event ids save.eventWashes keeps

-- The effects in a fixed order (the banner's), with their caps. A number effect is a multiplier from min to max; a
-- flag effect is true.
export type Cap = { name: string, min: number?, max: number?, flag: boolean? }
EventRules.EFFECTS = table.freeze({
	table.freeze({ name = "coins", min = 1, max = 2 }) :: Cap,
	table.freeze({ name = "visitors", min = 1, max = 3 }) :: Cap,
	table.freeze({ name = "rareRush", min = 1, max = 2 }) :: Cap,
	table.freeze({ name = "freeBow", flag = true }) :: Cap,
}) :: { Cap }

-- The effects this build applies (issue 1399: all four since part 2). A running effect not listed here is not applied and
-- not shown, so an event written ahead of the code that applies it promises nothing.
EventRules.APPLIED =
	table.freeze({ coins = true, visitors = true, rareRush = true, freeBow = true }) :: {
		[string]: boolean,
	}

export type Event = {
	id: string,
	start: number,
	ends: number,
	effects: { [string]: number }, -- a flag effect is 1
}

-- What runs now, by effect: its value, when it ends, and the event it came from.
export type Running = { [string]: { value: number, ends: number, id: string } }

local function capOf(name: string): Cap?
	for _, cap in EventRules.EFFECTS do
		if cap.name == name then
			return cap
		end
	end
	return nil
end

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

-- A record as the list holds it: a checked Event, or nil (and why) for anything outside the rules.
function EventRules.clean(raw: unknown): (Event?, string?)
	if type(raw) ~= "table" then
		return nil, "not a table"
	end
	local t = raw :: { [any]: any }
	local id: unknown = t.id
	if type(id) ~= "string" or #id < 1 or #id > 40 or string.find(id, "^[%w_%-]+$") == nil then
		return nil, "bad id"
	end
	local start: unknown, ends: unknown = t.start, t["end"]
	if not finite(start) or not finite(ends) then
		return nil, `{id}: bad start or end`
	end
	local from, to = start :: number, ends :: number
	local length = to - from
	if length < EventRules.MIN_SECONDS or length > EventRules.MAX_SECONDS then
		return nil,
			`{id}: lasts {length} s, outside {EventRules.MIN_SECONDS} to {EventRules.MAX_SECONDS}`
	end
	local effects: unknown = t.effects
	if type(effects) ~= "table" then
		return nil, `{id}: no effects`
	end
	local out: { [string]: number } = {}
	local any = false
	for key, value in effects :: { [any]: any } do
		local cap = if type(key) == "string" then capOf(key) else nil
		if cap == nil then
			return nil, `{id}: unknown effect {tostring(key)}`
		end
		if cap.flag then
			if value ~= true then
				return nil, `{id}: {cap.name} must be true`
			end
			out[cap.name] = 1
		else
			local min, max = cap.min or 1, cap.max or 1
			if not finite(value) or value < min or value > max then
				return nil, `{id}: {cap.name} = {tostring(value)}, outside {min} to {max}`
			end
			out[cap.name] = value
		end
		any = true
	end
	if not any then
		return nil, `{id}: no effects`
	end
	return { id = id, start = from, ends = to, effects = out }, nil
end

-- The checked events in a list as the DataStore holds it (bad records dropped, at most MAX_EVENTS read).
function EventRules.list(raw: unknown): { Event }
	local out: { Event } = {}
	if type(raw) ~= "table" then
		return out
	end
	for index, record in raw :: { [any]: any } do
		if type(index) == "number" and index <= EventRules.MAX_EVENTS then
			local event = EventRules.clean(record)
			if event then
				table.insert(out, event)
			end
		end
	end
	return out
end

-- What runs at `now`: the MAX_AT_ONCE earliest started of the events running, with a shared effect's larger value.
function EventRules.running(events: { Event }, now: number): Running
	local live: { Event } = {}
	for _, event in events do
		if event.start <= now and now < event.ends then
			table.insert(live, event)
		end
	end
	table.sort(live, function(a: Event, b: Event): boolean
		if a.start ~= b.start then
			return a.start < b.start
		end
		return a.id < b.id
	end)
	local out: Running = {}
	for index, event in live do
		if index > EventRules.MAX_AT_ONCE then
			break
		end
		for name, value in event.effects do
			local was = out[name]
			if was == nil or value > was.value then
				out[name] = { value = value, ends = event.ends, id = event.id }
			end
		end
	end
	return out
end

-- The event that starts next after `now` (the earliest start; ties by id), or nil when none is coming. The event
-- message (NotifyService, switch eventNotify) tells opted in players about it.
function EventRules.nextStarting(events: { Event }, now: number): Event?
	local best: Event? = nil
	for _, event in events do
		if event.start > now then
			local current = best
			if
				current == nil
				or event.start < current.start
				or (event.start == current.start and event.id < current.id)
			then
				best = event
			end
		end
	end
	return best
end

-- The coins an event adds to a hand wash that paid `coins` before Lucky Hour: coins times (value - 1), whole. Lucky
-- Hour is worked out from the same `coins`, so the two add: 2x and Lucky Hour pay 3x, never 4x.
function EventRules.coinExtra(coins: number, value: number?): number
	if value == nil or not finite(value) or value <= 1 or coins <= 0 then
		return 0
	end
	return math.floor(coins * (math.min(value, 2) - 1) + 0.5)
end

-- Counts one hand wash during freeBow event `id` in `washes` (save.eventWashes). True when this wash earns the bow:
-- the FREE_BOW_WASHES-th, once an event. Keeps at most WASHES_KEPT ids (the others are dropped). Changes `washes`.
function EventRules.countWash(washes: { [string]: number }, id: string): boolean
	local had: number? = washes[id]
	local count = if type(had) == "number" and had == had then had else 0
	if count >= EventRules.FREE_BOW_WASHES then
		return false
	end
	if had == nil then
		local kept = 0
		for _ in washes do
			kept += 1
		end
		if kept >= EventRules.WASHES_KEPT then
			for key in washes do
				washes[key] = nil
			end
		end
	end
	count += 1
	washes[id] = count
	return count == EventRules.FREE_BOW_WASHES
end

-- "1h 20m", "45m", or "1m" for less than a minute.
function EventRules.left(seconds: number): string
	local minutes = math.max(1, math.ceil(seconds / 60))
	local hours = minutes // 60
	local rest = minutes % 60
	if hours >= 1 then
		return if rest > 0 then `{hours}h {rest}m` else `{hours}h`
	end
	return `{minutes}m`
end

local function times(value: number): string
	return if value % 1 == 0 then `{value}x` else `{string.format("%.1f", value)}x`
end

-- The banner's words for one running effect with `seconds` left, or nil for none ("2x coins for 1h 20m").
function EventRules.line(name: string, value: number, seconds: number): string?
	if seconds <= 0 then
		return nil
	end
	local left = EventRules.left(seconds)
	if name == "coins" and value > 1 then
		return `{times(value)} coins for {left}`
	elseif name == "visitors" and value > 1 then
		return `{times(value)} special visitors for {left}`
	elseif name == "rareRush" and value > 1 then
		return `{times(value)} rare cats for {left}`
	elseif name == "freeBow" then
		return `Wash {EventRules.FREE_BOW_WASHES} cats for a free bow ({left} left)`
	end
	return nil
end

return table.freeze(EventRules)
