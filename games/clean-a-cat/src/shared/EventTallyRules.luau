--!strict
-- EventTallyRules (switch eventTally, issue 4826): our own count of a few custom events, because Roblox stopped showing
-- every custom event after 2026-12-24 with no error. EventTallyService hears each event as Telemetry sends it and adds
-- one to a row; an hour's rows from all servers are one entry of the DataStore STORE, which tools/opencloud/health.py
-- reads when it holds more than Roblox does.
--
--   entry "2026-12-29T03" (the UTC hour) = { counts = { ["leave_where|town|far_over_1m|first_3_5m|"] = 4 } }
--
-- A row is the event's name, its three fields and the device (session_end only), all fixed short words: never a
-- player's name or id. Only counts: an event's value (seconds, a step number) is not kept.
-- Pure, so tests/specs/EventTallyRules.spec.luau covers it.
local TelemetryRules = require(script.Parent:WaitForChild("TelemetryRules"))

local EventTallyRules = {}

EventTallyRules.FLAG = "eventTally"
EventTallyRules.STORE = "EventTally_v1"
EventTallyRules.STUDIO_STORE = "EventTally_v1_Studio"
EventTallyRules.FLUSH_SECONDS = 300 -- how often a server adds its counts to the hour's entry
EventTallyRules.MAX_ROWS = 10000 -- in one entry, far under the 4 MB Roblox takes; a new row past it counts as MORE
EventTallyRules.MORE = "more"

type Kept = {
	device: boolean?, -- the row says the device: health.py asks Roblox for it as the platform
	only: string?, -- only events whose first field is this word
}
-- The events counted: those that issues 4610, 4693, 4763, 4827, 5114, 5142, 5144, 5168, 5299 and 5386 wait for.
local events: { [string]: Kept } = {
	session_end = { device = true },
	leave_where = {},
	quit_point = {},
	quit_when = {},
	shop_visit = {},
	shop_tab = {},
	shop_tap = {},
	purchase_step = {}, -- which buy prompts open, close and go through (issue 5154)
	offer_shown = {}, -- the coin pass row was on screen on a wash recap (issue 5386)
	worker_hired = {}, -- which helper, and from the result card or the window (issue 5168)
	come_back = {}, -- the daily come back message: what became of a send, and whether the join paid it (issue 5299)
	notify_join = {}, -- joins from a tap on one of our notifications
	step_time = { only = "joined" }, -- new players
	return_who = {}, -- which new players come back the next day (issue 5300)
	counts_lost = {}, -- (countQueue, issue 5415) counts that could not go to Roblox under its limit, and why
}
EventTallyRules.EVENTS = table.freeze(events)

export type Counts = { [string]: number }

-- The row an event counts in, or nil for one that is not counted.
function EventTallyRules.row(name: string, fields: { string }?, device: string): string?
	local kept = EventTallyRules.EVENTS[name]
	local words = fields or {}
	if kept == nil or (kept.only ~= nil and words[1] ~= kept.only) then
		return nil
	end
	local parts = { name }
	for i = 1, TelemetryRules.MAX_FIELDS do
		table.insert(parts, TelemetryRules.cleanField(words[i] or "")) -- the word Roblox gets; never holds a "|"
	end
	table.insert(parts, if kept.device then device else "")
	return table.concat(parts, "|")
end

function EventTallyRules.hourKey(now: number): string
	return os.date("!%Y-%m-%dT%H", now) :: string
end

-- The hour's entry with `more` added. `old` is what the DataStore holds; anything that is not a count is dropped.
function EventTallyRules.merge(old: unknown, more: Counts): { counts: Counts }
	local counts: Counts = {}
	local rows = 0
	local before: unknown = if type(old) == "table" then (old :: any).counts else nil
	if type(before) == "table" then
		for row, count in before :: { [unknown]: unknown } do
			if type(row) == "string" and type(count) == "number" and count > 0 then
				counts[row] = count
				rows += 1
			end
		end
	end
	for row, count in more do
		if counts[row] == nil then
			if rows >= EventTallyRules.MAX_ROWS then
				row = EventTallyRules.MORE
			end
			rows += 1
		end
		counts[row] = (counts[row] or 0) + count
	end
	return { counts = counts }
end

return table.freeze(EventTallyRules)
