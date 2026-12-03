--!strict
-- WatchRules: the dev game counts its own split customers (switch figureWatch, issue 1579).
--
-- The customers came apart on phones in the published dev game three times after fixes that passed every check in
-- code, because no check in code has a real device receiving a real customer. So the game looks for itself: every
-- few seconds each device measures every customer at a door, and a part that is further from its customer than any
-- pose puts it counts as a split. Once a minute the device sends its two counts (customers measured, customers found
-- split) to the server, which adds them up and keeps the day's totals in the DataStore STORE, where
-- tools/opencloud/figure-watch.sh reads them. No name, no user id, nothing shown to the player.
-- The totals are kept apart for customers the device built itself (switch localCustomers on) and customers the
-- server built (off), so the two can be compared on the same day.
-- Pure, so tests/specs/WatchRules.spec.luau covers it.

local WatchRules = {}

WatchRules.FLAG = "figureWatch"
WatchRules.REMOTE = "FigureWatch"
WatchRules.STORE = "FigureWatch_v1"
WatchRules.STUDIO_STORE = "FigureWatch_v1_Studio"

WatchRules.LOOK_SECONDS = 2 -- how often a device measures its customers
WatchRules.REPORT_SECONDS = 60 -- how often it sends its counts
WatchRules.FLUSH_SECONDS = 120 -- how often a server adds its counts to the day's entry

-- How far the middle of a part may be from the spot its customer stands on (the pivot, on the floor between the
-- feet), in studs along the floor, and how far under or over it. A customer is about 5.4 studs tall and under 2
-- wide; an arm held straight out puts its middle about 1.8 from the pivot. Places at the counter are 3.2 apart, so
-- a leg left one place behind is caught.
WatchRules.BODY_REACH = 3
-- the carrier hangs from the hand and sways with the arm
WatchRules.CARRIER_REACH = 4.5
-- the cat on the counter rides with its customer and sits about 4.5 studs in front
WatchRules.CAT_REACH = 8
WatchRules.BELOW = 1.5
WatchRules.ABOVE = 9

-- The most one report may claim: a device looks every LOOK_SECONDS at no more than 36 customers (six doors of six).
WatchRules.MAX_LOOKS = 36 * 60
WatchRules.MAX_SPLITS = 36
WatchRules.MAX_OVER = 500 -- studs over its reach the worst part was, whole studs

export type Kind = "body" | "carrier" | "cat"

-- How far over its reach a part is whose middle is at `offset` from its customer's pivot, in the pivot's own
-- frame. 0 when it is where a pose can put it.
function WatchRules.over(offset: Vector3, kind: Kind): number
	local reach = if kind == "cat"
		then WatchRules.CAT_REACH
		elseif kind == "carrier" then WatchRules.CARRIER_REACH
		else WatchRules.BODY_REACH
	local flat = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
	local over = math.max(flat - reach, 0)
	if offset.Y < -WatchRules.BELOW then
		over = math.max(over, -WatchRules.BELOW - offset.Y)
	elseif offset.Y > WatchRules.ABOVE then
		over = math.max(over, offset.Y - WatchRules.ABOVE)
	end
	return over
end

export type Counts = { reports: number, looks: number, splits: number, worst: number }

local function whole(raw: unknown, max: number): number?
	if type(raw) ~= "number" or raw ~= raw or raw % 1 ~= 0 or raw < 0 or raw > max then
		return nil
	end
	return raw
end

-- A device's report as the server takes it: (customers measured, customers found split, studs the worst part was
-- over its reach), or nil for anything a device of ours would not send.
function WatchRules.clean(rawLooks: unknown, rawSplits: unknown, rawWorst: unknown): Counts?
	local looks = whole(rawLooks, WatchRules.MAX_LOOKS)
	local splits = whole(rawSplits, WatchRules.MAX_SPLITS)
	local worst = whole(rawWorst, WatchRules.MAX_OVER)
	if looks == nil or splits == nil or worst == nil or looks < 1 or splits > looks then
		return nil
	end
	if (splits == 0) ~= (worst == 0) then
		return nil
	end
	return { reports = 1, looks = looks, splits = splits, worst = worst }
end

function WatchRules.empty(): Counts
	return { reports = 0, looks = 0, splits = 0, worst = 0 }
end

-- `into` with `more` added.
function WatchRules.add(into: Counts, more: Counts): Counts
	return {
		reports = into.reports + more.reports,
		looks = into.looks + more.looks,
		splits = into.splits + more.splits,
		worst = math.max(into.worst, more.worst),
	}
end

local function counts(raw: unknown): Counts
	local out = WatchRules.empty()
	if type(raw) == "table" then
		local t = raw :: { [string]: unknown }
		for _, key in { "reports", "looks", "splits", "worst" } do
			local value = t[key]
			if type(value) == "number" and value == value and value >= 0 then
				(out :: any)[key] = value
			end
		end
	end
	return out
end

export type Day = { device: Counts, server: Counts, version: number, at: number }

-- The day's entry with one server's counts added: `device` for customers each device built (localCustomers on),
-- `server` for customers the server built. `old` is what the DataStore holds (anything else starts a new entry).
function WatchRules.merge(
	old: unknown,
	device: Counts,
	server: Counts,
	version: number,
	now: number
): Day
	local before: { [string]: unknown } = if type(old) == "table"
		then old :: { [string]: unknown }
		else {}
	local oldVersion = before.version
	return {
		device = WatchRules.add(counts(before.device), device),
		server = WatchRules.add(counts(before.server), server),
		version = math.max(if type(oldVersion) == "number" then oldVersion else 0, version),
		at = now,
	}
end

function WatchRules.dayKey(now: number): string
	return os.date("!%Y-%m-%d", now) :: string
end

return table.freeze(WatchRules)
