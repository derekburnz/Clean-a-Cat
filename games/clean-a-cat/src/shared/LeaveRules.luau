--!strict
-- LeaveRules (switch leaveTrack, issue 2634): where and when players leave. Derek on 2026-12-09: "when do players
-- leave the most often and if its during a wash what step of a wash do they leave at". Pure, so
-- tests/specs/LeaveRules.spec.luau covers it; LeaveTrackService sends, FunnelController reports what only the device
-- sees. Two things go to Roblox (Creator Hub > Analytics), no name or id in either, every field a fixed short word:
--
--   wash_v3      a funnel, one run per customer cat, every wash step in the wash's order (stepOrder and foamSplit).
--                A step done fills in the steps before it that the cat skipped (no claws, no perfume, no foam bar),
--                as onboarding_v3 does, so a skipped step never reads as a drop. The drop from one step to the next
--                is the players who stopped during that next step. Fields: first_session or later_session, rarity.
--                (switch sprayFirst, issue 4360) wash_v4 takes its place while the perfume comes before the bow.
--   session_end  a custom event as each player leaves: value the session's minutes, fields what they were doing
--                (ACTIVITIES), its detail (the wash step, the open window or none) and the minutes band with
--                first_ or later_ in front (band).
local LeaveRules = {}

LeaveRules.FLAG = "leaveTrack"
LeaveRules.WASH = "wash_v3"
LeaveRules.EVENT = "session_end"

-- wash_v3's steps, in order. A changed list gets a new name (wash_v4) once live has logged it.
LeaveRules.WASH_STEPS = table.freeze({
	"picked", -- 1 server: a customer's cat in the player's arms (CarryCat arms)
	"in_tub", -- 2 server: set down in the tub (CarryCat arms to nil)
	"scrubbed", -- 3 server: the mud is off (SpaService hook)
	"foamed", -- 4 client: the lather bar full
	"rinsed", -- 5 client: the rinse bar full
	"clipped", -- 6 client: the claws bar full (only cats with long claws)
	"brushed", -- 7 server: the stroke that fluffs (SpaService hook)
	"bow_tied", -- 8 server: a bow picked (SpaService hook)
	"perfumed", -- 9 client: the perfume bar full (Epic, Legendary and special cats, switch rareSteps)
	"photo_taken", -- 10 server: the photo asked for (SpaService hook)
	"paid", -- 11 server: the wash paid (wash_done)
	"recap_closed", -- 12 client: the recap card closed
}) :: { string }

-- (switch sprayFirst, issue 4360) wash_v4: the same steps with the perfume where that switch puts it, before the bow, in
-- wash_v3's place while it is on. In wash_v3 the device's perfumed came before bow_tied, so it was refused and a player
-- who quit at the perfume read as one who quit at the bow.
LeaveRules.SPRAY_WASH = "wash_v4"
LeaveRules.SPRAY_WASH_STEPS = table.freeze({
	"picked",
	"in_tub",
	"scrubbed",
	"foamed",
	"rinsed",
	"clipped",
	"brushed",
	"perfumed", -- 8 client
	"bow_tied", -- 9 server
	"photo_taken",
	"paid",
	"recap_closed",
}) :: { string }

-- The wash funnel in play: its name and its steps, with the perfume before the bow (`sprayFirst`) or after it.
function LeaveRules.washFunnel(sprayFirst: boolean): (string, { string })
	if sprayFirst then
		return LeaveRules.SPRAY_WASH, LeaveRules.SPRAY_WASH_STEPS
	end
	return LeaveRules.WASH, LeaveRules.WASH_STEPS
end

-- The server step a client report may only follow, so a made up report never starts a try or passes a server step.
local after: { [string]: string } = {
	foamed = "scrubbed",
	rinsed = "scrubbed",
	clipped = "scrubbed",
	perfumed = "bow_tied",
	recap_closed = "paid",
}
LeaveRules.CLIENT_AFTER = table.freeze(after)
-- (issue 4360) The same for wash_v4: the perfume follows the brushing on the device, so it needs only the scrub.
local sprayAfter: { [string]: string } = table.clone(after)
sprayAfter.perfumed = "scrubbed"
LeaveRules.SPRAY_CLIENT_AFTER = table.freeze(sprayAfter)
-- What the client may report as a wash step (ReportStep("wash_v2", detail), the tag wash_v2 already uses).
LeaveRules.REPORTS =
	table.freeze({ "foamed", "rinsed", "clipped", "perfumed", "recap_closed" }) :: { string }
-- The wash meter's bars (WashMeter.STEPS) that report a wash_v3 step when full.
LeaveRules.BAR_STEPS = table.freeze({
	lather = "foamed",
	rinse = "rinsed",
	claws = "clipped",
	perfume = "perfumed",
}) :: { [string]: string }

-- The steps of the wash funnel to log now, in order, for a try whose last logged step is `last` (0 for none) when `name`
-- happens. Skipped steps before it are filled in. A client report counts only once its server step is in the try.
-- `sprayFirst`: the try is a wash_v4 one.
function LeaveRules.due(
	last: number,
	name: string,
	fromClient: boolean,
	sprayFirst: boolean?
): { number }
	local _, steps = LeaveRules.washFunnel(sprayFirst == true)
	local step = table.find(steps, name)
	if step == nil or step <= last then
		return {}
	end
	if fromClient then
		local needs = if sprayFirst then LeaveRules.SPRAY_CLIENT_AFTER else LeaveRules.CLIENT_AFTER
		local need = table.find(steps, needs[name] or "")
		if need == nil or last < need then
			return {}
		end
	end
	local out: { number } = {}
	for i = last + 1, step do
		table.insert(out, i)
	end
	return out
end

-- The wash step a player is on, from the step bar's stage (ScrubController.stageChanged, nil with no wash) and the
-- wash meter's bar (meterChanged; nil with no bar). One of WASH_AT.
LeaveRules.WASH_AT = table.freeze({
	"none",
	"scrub",
	"foam",
	"rinse",
	"clip",
	"brush",
	"bow",
	"perfume",
	"photo",
}) :: { string }
local stageAt: { [string]: string } = {
	dirty = "scrub",
	clean = "brush",
	claws = "clip",
	fluffed = "bow",
	perfume = "perfume",
	styled = "photo",
}

function LeaveRules.washAt(stage: string?, meter: string?): string
	if stage == "bath" then
		return if meter == "rinse" then "rinse" else "foam"
	end
	return if stage ~= nil then stageAt[stage] or "none" else "none"
end

-- The windows a leave names (UI.open's names); any other is "other", none open is "none".
LeaveRules.WINDOWS = table.freeze({
	"none",
	"Shop",
	"CatPass",
	"Crate",
	"Pets",
	"Checkin",
	"CatIndex",
	"Queue",
	"Settings",
	"Starter",
	"EventBooth",
	"other",
}) :: { string }

function LeaveRules.window(name: string?): string
	if name == nil then
		return "none"
	end
	return if table.find(LeaveRules.WINDOWS, name) then name else "other"
end

-- Seconds between a change on the device and its report, so a burst of changes sends one (ReportStep is 2 a second).
LeaveRules.REPORT_DELAY = 0.5

-- What a player was doing as they left (session_end field 1).
LeaveRules.ACTIVITIES = table.freeze({
	"loading", -- left before the save loaded
	"opening", -- the opening and the kitten's wash (the save still in the box stage)
	"carrying", -- a customer's cat in their arms
	"washing", -- a cat in the tub: field 2 is the wash step
	"window", -- a window open: field 2 is the window
	"idle", -- in the spa or town with nothing under way
	"server_close", -- the server shut down (a publish or restart), not the player's choice
}) :: { string }

export type Leave = {
	closing: boolean, -- the server is shutting down
	loaded: boolean, -- the save loaded this session
	kitten: boolean, -- the save is still in the opening (SudsRules.BOX)
	carrying: boolean, -- a customer's cat in the player's arms
	washAt: string, -- the device's wash step (WASH_AT)
	inTub: boolean, -- the server's wash try is past in_tub and not paid
	window: string, -- the device's open window (WINDOWS)
}

-- session_end's fields 1 and 2: what the player was doing and its detail.
function LeaveRules.activity(leave: Leave): (string, string)
	if leave.closing then
		return "server_close", "none"
	elseif not leave.loaded then
		return "loading", "none"
	elseif leave.kitten then
		return "opening", leave.washAt
	elseif leave.carrying then
		return "carrying", "none"
	elseif leave.washAt ~= "none" then
		return "washing", leave.washAt
	elseif leave.inTub then
		return "washing", "unknown" -- the server's try is in the tub but the device never said its step
	elseif leave.window ~= "none" then
		return "window", leave.window
	end
	return "idle", "none"
end

-- session_end's field 3: the session's minutes band, first_ for the save's first session, later_ for any other. A player
-- who left before the save loaded is a later_ one too: new or not is not known yet (field 1 says loading).
-- (issue 4827) The first two were one band, 0_1m, in builds before; health.py adds all three for the first minute.
LeaveRules.BANDS = table.freeze({
	{ upTo = 10 / 60, name = "0_10s" },
	{ upTo = 1, name = "10_60s" },
	{ upTo = 3, name = "1_3m" },
	{ upTo = 5, name = "3_5m" },
	{ upTo = 10, name = "5_10m" },
	{ upTo = 20, name = "10_20m" },
	{ upTo = 40, name = "20_40m" },
	{ upTo = math.huge, name = "40m_up" },
})

function LeaveRules.band(seconds: number, first: boolean): string
	local minutes = math.max(seconds, 0) / 60
	local name = "40m_up"
	for _, band in LeaveRules.BANDS do
		if minutes < band.upTo then
			name = band.name
			break
		end
	end
	return `{if first then "first" else "later"}_{name}`
end

-- session_end's value: the session's minutes, to a tenth.
function LeaveRules.minutes(seconds: number): number
	return math.floor(math.max(seconds, 0) / 6) / 10
end

-- wash_v3's field 2: the cat's rarity in lower case, "common" when unknown.
function LeaveRules.rarity(rarity: string?): string
	return string.lower(rarity or "common")
end

return LeaveRules
