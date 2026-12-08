--!strict
-- TelemetryRules: the checks every analytics call passes before it goes to Roblox. Pure, so
-- tests/specs/TelemetryRules.spec.luau covers it; server/Services/Telemetry uses it.
--
-- Roblox facts these rules follow (AnalyticsService):
-- - At most 3 custom fields per event (CustomField01 to 03). A 4th is dropped without an error, so we refuse it.
-- - A field with more than about 8,000 distinct values is folded into "Other": send short words ("phone", "tier_2"),
--   never a player's name, an id or free text.
-- - Funnel and event names show up in Creator Hub about a day later. Keep names stable; a funnel whose steps
--   change gets a new name (onboarding_v2) and is never compared across the change.

local TelemetryRules = {}

TelemetryRules.MAX_FIELDS = 3
TelemetryRules.MAX_FIELD_LENGTH = 50
TelemetryRules.MAX_NAME_LENGTH = 50

-- Lower case letters, digits and underscores: the same name everywhere, easy to search for in Creator Hub.
function TelemetryRules.validName(name: string): boolean
	return #name > 0
		and #name <= TelemetryRules.MAX_NAME_LENGTH
		and name:match("^[a-z][a-z0-9_]*$") ~= nil
end

-- A field value as sent: trimmed to MAX_FIELD_LENGTH, with anything but letters, digits, _ - . and spaces removed.
function TelemetryRules.cleanField(value: string): string
	local cleaned = value:gsub("[^%w_%-%. ]", "")
	return cleaned:sub(1, TelemetryRules.MAX_FIELD_LENGTH)
end

-- The custom fields table AnalyticsService takes, or nil plus a reason when the call is wrong.
function TelemetryRules.fields(values: { string }?): ({ [string]: string }?, string?)
	if values == nil or #values == 0 then
		return {}, nil
	end
	if #values > TelemetryRules.MAX_FIELDS then
		return nil, `{#values} custom fields; Roblox keeps only {TelemetryRules.MAX_FIELDS}`
	end
	local out: { [string]: string } = {}
	for i, value in values do
		out[string.format("CustomField%02d", i)] = TelemetryRules.cleanField(value)
	end
	return out, nil
end

-- The first session funnel (Growth-Agent's funnel spec, #421). Step numbers are the positions in this list. If the
-- steps ever change once a live server has logged them, the funnel gets a new name (onboarding_v2).
TelemetryRules.ONBOARDING = "onboarding_v1"
TelemetryRules.ONBOARDING_STEPS = table.freeze({
	"joined", -- the save's first load
	"loaded", -- the client finished loading and the character can move (reported by the client)
	"first_move", -- the player's first input (reported by the client)
	"first_scrub", -- the first rub on a dirty cat (reported by the client)
	"first_reveal", -- the server accepted the first fully scrubbed cat: the mud is gone and the coat shows
	"first_photo", -- the first photo paid: the before and after card shows
	"first_customer", -- the first customer handed over a cat
	"first_upgrade", -- the first tool bought or station build started
	"first_build_started", -- the first build timer started
	"first_long_build_started", -- the first build of BuildRules.LONG_SECONDS (an hour) or more (optional in session one)
})
-- Steps only the client can see. It reports them through ReportStep; a lie only moves our own chart.
TelemetryRules.CLIENT_STEPS = table.freeze({ "loaded", "first_move", "first_scrub" })
TelemetryRules.DAY_SECONDS = 86400

-- The play time funnel: marks every session passes, logged once per session (not per save), so it reads as how
-- long sessions last. Step 1 is the first input; the rest are seconds since the session's save loaded.
TelemetryRules.PLAYTIME = "playtime_v1"
export type Mark = { name: string, seconds: number? }
local marks: { Mark } = {
	{ name = "moved" },
	{ name = "sec_30", seconds = 30 },
	{ name = "min_1", seconds = 60 },
	{ name = "min_2", seconds = 120 },
	{ name = "min_3", seconds = 180 },
	{ name = "min_4", seconds = 240 },
	{ name = "min_5", seconds = 300 },
	{ name = "min_10", seconds = 600 },
	{ name = "min_15", seconds = 900 },
	{ name = "min_30", seconds = 1800 },
	{ name = "hour_1", seconds = 3600 },
}
TelemetryRules.PLAYTIME_MARKS = table.freeze(marks)

-- The play time marks reached by `elapsed` seconds that `logged` (this session's marks, by step number) does not
-- have yet, in order. "moved" is never due by time: the client's first input logs it.
function TelemetryRules.playtimeDue(elapsed: number, logged: { [number]: boolean }): { number }
	local due = {}
	for step, mark in TelemetryRules.PLAYTIME_MARKS do
		local seconds = mark.seconds
		if seconds ~= nil and elapsed >= seconds and not logged[step] then
			table.insert(due, step)
		end
	end
	return due
end

-- Side events the client reports (ReportStep with a second argument), each with the details it may name. The
-- server logs each pair once per save, only in the save's first session.
local clientEvents: { [string]: { string } } = {
	hint_shown = { "pick", "wash" }, -- the opening's tip line showed (OpeningController)
	hint_followed_10s = { "pick", "wash" }, -- the player did what it said within HINT_FOLLOW_SECONDS
	window_opened = { "Settings", "Queue", "CatIndex", "Example", "other" }, -- UI.open's window names
}
TelemetryRules.CLIENT_EVENTS = table.freeze(clientEvents)
TelemetryRules.HINT_FOLLOW_SECONDS = 10
TelemetryRules.WINDOW_SECONDS = 300 -- window_opened counts only in the first 5 minutes of the first session

-- True when `name` and `detail` are a side event the client may report.
function TelemetryRules.clientEvent(name: unknown, detail: unknown): boolean
	if type(name) ~= "string" or type(detail) ~= "string" then
		return false
	end
	local details: { string }? = TelemetryRules.CLIENT_EVENTS[name]
	return details ~= nil and table.find(details, detail) ~= nil
end

-- The step's number in the onboarding funnel, or nil for a name not in it.
function TelemetryRules.stepNumber(name: string): number?
	return table.find(TelemetryRules.ONBOARDING_STEPS, name)
end

-- The once per save rule: true the first time `key` is seen in `logged` (the save's funnel table), and records
-- it. Every later call for the same key is false. A step missed earlier is not filled in by a later one.
function TelemetryRules.markOnce(logged: { [string]: boolean }, key: string): boolean
	if logged[key] then
		return false
	end
	logged[key] = true
	return true
end

-- Only a save whose first session ran with the funnel on is in it: `joined` (step 1) goes in only for a brand new
-- save (no play time yet), and every later step only for a save that logged `joined`. A save from before the
-- switch went on stays out, so it never looks like a first session.
function TelemetryRules.inFunnel(
	logged: { [string]: boolean },
	step: number,
	playSeconds: number
): boolean
	if step == 1 then
		return playSeconds <= 0
	end
	return logged[`{TelemetryRules.ONBOARDING}:1`] == true
end

-- The highest onboarding step this save has logged: its number and name, or 0 and "none".
function TelemetryRules.lastStep(logged: { [string]: boolean }): (number, string)
	for step = #TelemetryRules.ONBOARDING_STEPS, 1, -1 do
		if logged[`{TelemetryRules.ONBOARDING}:{step}`] then
			return step, TelemetryRules.ONBOARDING_STEPS[step]
		end
	end
	return 0, "none"
end

-- True when `now` falls on the day after the first join (UTC days), which is what returned_day_2 counts.
function TelemetryRules.isDay2(createdAt: number, now: number): boolean
	local day = TelemetryRules.DAY_SECONDS
	return math.floor(now / day) == math.floor(createdAt / day) + 1
end

-- (switch onboardingV2, issue 2061) onboarding_v2: the first five minutes step by step, from Growth-Agent's funnels
-- plan (shared folder growth/funnels-plan-2026-12-08.md). One step per thing the player does, in the order the game
-- leads them, logged once per save with Roblox's own onboarding funnel (LogOnboardingFunnelStepEvent), field 1 the
-- device. Steps 3, 12, 21 and 23 are things the game does: a player who quits while waiting shows there. Roblox
-- counts a skipped step as done, so a step a switch takes out (no box, no carry) never shows as a cliff.
-- onboarding_v1 keeps running beside it until v2 has run a week. Changing a step once live has logged it means a
-- new name (onboarding_v3).
TelemetryRules.ONBOARDING_V2 = "onboarding_v2"
TelemetryRules.ONBOARDING_V2_STEPS = table.freeze({
	"joined", -- 1 a brand new save loaded
	"loaded", -- 2 the client can move (client)
	"box_seen", -- 3 the server holds the kitten for the box: the truck scene plays (SudsBox true)
	"box_opened", -- 4 the box tapped open (the box_opened event)
	"suds_picked", -- 5 Suds in the player's arms: the "Wash him" tip showed (client hint_shown wash)
	"suds_in_tub", -- 6 Suds handed to the tub (SudsBox false to nil)
	"first_scrub", -- 7 the first rub (client)
	"first_step_done", -- 8 Suds's second wash step started, so his first is done (save.met)
	"suds_clean", -- 9 all his scrub steps done (client: the server's CatStage left dirty)
	"suds_photo", -- 10 his photo taken (onboarding_v1 first_photo while the save's kitten is in the box stage); the
	-- plan's suds_bow, renamed: Suds never gets a bow (SudsRules.NO_BOWS)
	"spa_opened", -- 11 he is named and his "Open the spa!" card shows (save.suds DONE, the same second as his photo)
	"customer_seen", -- 12 the first customer handed a cat over (onboarding_v1 first_customer)
	"customer_cat_taken", -- 13 took a customer's cat from the counter (CarryCat arms)
	"customer_cat_in_tub", -- 14 put it in the tub (CarryCat arms to nil)
	"customer_cat_done", -- 15 its scrub done (client: CatStage left dirty, not the kitten)
	"first_coins", -- 16 the first customer wash paid: coins and stars (wash_done)
	"cat_2_done", -- 17 the second customer wash paid
	"first_tool_bought", -- 18 the first tool, bow or supply bought with coins
	"index_opened", -- 19 the Cat Index window opened (client)
	"cat_3_done", -- 20 the third customer wash paid
	"checkin_seen", -- 21 the check in card showed (client)
	"checkin_claimed", -- 22 a check in day claimed
	"visitor_seen", -- 23 a special visitor's cat at the counter (CarryKind a special cat)
	"visitor_cat_done", -- 24 a special visitor's cat washed (visitor_result washed)
	"crate_got", -- 25 the first crate earned (crate_earned)
	"crate_opened", -- 26 a crate opened (crate_opened)
	"pet_out", -- 27 a pet placed beside someone (a save pet with a slot)
	"cat_5_done", -- 28 the fifth customer wash paid
	"first_build_started", -- 29 the first build started (onboarding_v1 first_build_started)
	"helper_hired", -- 30 the first helper hired
})
-- Steps the client reports (ReportStep with no detail) for onboarding_v2 only; wash_clean becomes suds_clean or
-- customer_cat_done on the server. A lie only moves our own chart.
TelemetryRules.CLIENT_STEPS_V2 = table.freeze({ "index_opened", "checkin_seen", "wash_clean" })
-- How many paid customer washes the save has had are counted to here, then no more (cat_5_done is the last).
TelemetryRules.WASH_STEPS = table.freeze({
	[1] = "first_coins",
	[2] = "cat_2_done",
	[3] = "cat_3_done",
	[5] = "cat_5_done",
})
TelemetryRules.WASH_COUNT_MAX = 5

-- The step's number in onboarding_v2, or nil for a name not in it.
function TelemetryRules.v2StepNumber(name: string): number?
	return table.find(TelemetryRules.ONBOARDING_V2_STEPS, name)
end

-- The same rule as inFunnel for onboarding_v2: joined only for a brand new save, later steps only for a save that
-- logged it, so a save from before the switch went on never looks like a first session.
function TelemetryRules.inFunnelV2(
	logged: { [string]: boolean },
	step: number,
	playSeconds: number
): boolean
	if step == 1 then
		return playSeconds <= 0
	end
	return logged[`{TelemetryRules.ONBOARDING_V2}:1`] == true
end

-- The highest onboarding_v2 step this save has logged: its number and name, or 0 and "none".
function TelemetryRules.lastStepV2(logged: { [string]: boolean }): (number, string)
	for step = #TelemetryRules.ONBOARDING_V2_STEPS, 1, -1 do
		if logged[`{TelemetryRules.ONBOARDING_V2}:{step}`] then
			return step, TelemetryRules.ONBOARDING_V2_STEPS[step]
		end
	end
	return 0, "none"
end

-- The device a client says it plays on: one of DEVICES. Field 1 of every onboarding_v2 step and of stuck and
-- left_at_v2. "unknown" when the client never said (an old client, or it left first).
TelemetryRules.DEVICES = table.freeze({ "phone", "tablet", "computer", "console", "vr", "unknown" })
TelemetryRules.DEVICE_WAIT = 15 -- seconds the first steps wait for the client's device before going as "unknown"
TelemetryRules.PHONE_SIDE = 600 -- a touch screen whose short side is under this many pixels is a phone

-- The device from what the client sees: its PreferredInput name ("Touch", "KeyboardAndMouse", "Gamepad"), the
-- screen's short side in pixels, whether it is a TV (ten foot) interface and whether VR is on.
function TelemetryRules.deviceFrom(
	input: string,
	shortSide: number,
	tenFoot: boolean,
	vr: boolean
): string
	if vr then
		return "vr"
	elseif tenFoot then
		return "console"
	elseif input == "Touch" then
		return if shortSide < TelemetryRules.PHONE_SIDE then "phone" else "tablet"
	end
	return "computer"
end

-- (switch playtimeV2) playtime_v2: the first five minutes of every session, finer than playtime_v1. Step 1 is the
-- first input, then every 15 s to 2 minutes, then every 30 s to 5 minutes. Once per session.
TelemetryRules.PLAYTIME_V2 = "playtime_v2"
local marksV2: { Mark } = { { name = "moved" } }
for seconds = 15, 120, 15 do
	table.insert(marksV2, { name = `sec_{seconds}`, seconds = seconds })
end
for seconds = 150, 300, 30 do
	table.insert(marksV2, { name = `sec_{seconds}`, seconds = seconds })
end
TelemetryRules.PLAYTIME_V2_MARKS = table.freeze(marksV2)

-- The marks of `list` reached by `elapsed` seconds that `logged` does not have yet, in order (playtimeDue for any
-- list of marks).
function TelemetryRules.marksDue(
	list: { Mark },
	elapsed: number,
	logged: { [number]: boolean }
): { number }
	local due = {}
	for step, mark in list do
		local seconds = mark.seconds
		if seconds ~= nil and elapsed >= seconds and not logged[step] then
			table.insert(due, step)
		end
	end
	return due
end

-- (switch onboardingV2) stuck: in the first STUCK_WINDOW seconds of the save's first session, no new onboarding_v2
-- step for STUCK_SECONDS. Logged once for each last step, so one stall is one event.
TelemetryRules.STUCK_SECONDS = 30
TelemetryRules.STUCK_WINDOW = 300

-- True when a player whose session is `elapsed` seconds old and whose last onboarding_v2 step came `sinceStep`
-- seconds ago counts as stuck.
function TelemetryRules.isStuck(elapsed: number, sinceStep: number): boolean
	return elapsed <= TelemetryRules.STUCK_WINDOW and sinceStep >= TelemetryRules.STUCK_SECONDS
end

-- (switches washFunnel, shopFunnel, starterFunnel, returnFunnel; issue 2153) the launch funnel tabs, from Growth-Agent's
-- funnels plan (shared folder growth/funnels-plan-2026-12-08.md, ideas 3, 4, 5 and 8). Each is its own tab in Creator
-- Hub > Analytics > Funnels and has its own switch. Wash and shop run again for every try (a funnelSessionId per cat or
-- per visit); starter and return run once per save. A step logs only when it is later than the last one of its try, so
-- a step that comes late (a tab viewed after an info card) is dropped, never counted twice. Fields are fixed short
-- words, never a name or id. Changing a step list once live has logged it means a new name (wash_v2).
TelemetryRules.WASH = "wash_v1"
TelemetryRules.WASH_FLAG = "washFunnel"
TelemetryRules.WASH_TRY_STEPS = table.freeze({
	"picked", -- 1 a customer's cat taken from the counter (CarryCat arms; the kitten's wash is onboarding_v2's)
	"in_tub", -- 2 set down (CarryCat arms to nil)
	"scrubbed", -- 3 its mud is gone (the client sees the server's CatStage leave dirty)
	"paid", -- 4 the wash paid (wash_done)
})
TelemetryRules.SHOP = "shop_v1"
TelemetryRules.SHOP_FLAG = "shopFunnel"
TelemetryRules.SHOP_STEPS = table.freeze({
	"shop_opened", -- 1 the Shop window opened (client)
	"tab_viewed", -- 2 a tab other than the first tapped (client)
	"item_info", -- 3 an item's info card opened (client)
	"prompt_shown", -- 4 Roblox's purchase prompt opened for something other than the Starter Pack (purchase_step prompt)
	"bought", -- 5 it went through (purchase_step granted)
})
-- What the client may say about the Shop window (ReportStep("shop", detail)) and the step each is.
TelemetryRules.SHOP_REPORTS = table.freeze({
	"opened",
	"tab",
	"info",
})
local shopReportSteps: { [string]: string } =
	{ opened = "shop_opened", tab = "tab_viewed", info = "item_info" }
TelemetryRules.SHOP_REPORT_STEPS = table.freeze(shopReportSteps)
TelemetryRules.STARTER = "starter_v1"
TelemetryRules.STARTER_FLAG = "starterFunnel"
TelemetryRules.STARTER_STEPS = table.freeze({
	"ad_seen", -- 1 the pack's button showed (pack_offer_shown)
	"pack_opened", -- 2 its window opened (shop_opened, pack_button)
	"info_viewed", -- 3 (issue 2155) its window stayed open STARTER_INFO_SECONDS: the cards were read (client)
	"prompt_shown", -- 4 Roblox's purchase prompt opened (purchase_step prompt)
	"bought", -- 5 the pack was granted (pack_bought)
})
-- (issue 2155) Seconds the pack's window must stay open before the client reports starter_info. starter_v1 had not
-- gone live when info_viewed went in at 3, so it keeps its name (dev rows from before have the old numbers).
TelemetryRules.STARTER_INFO_SECONDS = 3
TelemetryRules.RETURN = "return_v1"
TelemetryRules.RETURN_FLAG = "returnFunnel"
TelemetryRules.RETURN_STEPS = table.freeze({
	"first_session", -- 1 a brand new save loaded (only these saves are in it)
	"day_2", -- 2 a session on the UTC day after the first join
	"checkin_day_2", -- 3 the second check in day claimed
	"day_3", -- 4 a session two UTC days after the first join
	"day_7", -- 5 a session six UTC days after the first join (day 7 of play)
})
local returnDays: { [string]: number } = { day_2 = 1, day_3 = 2, day_7 = 6 }
TelemetryRules.RETURN_DAYS = table.freeze(returnDays)

-- (switches washFunnelV2 and returnFunnelV2, issue 2155) The second wash and return tabs: the same tries as wash_v1
-- and return_v1 with the steps those could not see. wash_v1 and return_v1 stay as they are, so their data keeps.
-- The server steps come from where SpaService and BuildService already check the step (Telemetry.hook); the client
-- reports only foamed, rinsed and recap_closed, which are a look on its device. A customer's claws and perfume are left
-- out: only some cats have them, and a step that most tries skip reads as a drop that is not one.
TelemetryRules.WASH_V2 = "wash_v2"
TelemetryRules.WASH_V2_FLAG = "washFunnelV2"
TelemetryRules.WASH_V2_STEPS = table.freeze({
	"picked", -- 1 a customer's cat taken from the counter (CarryCat arms)
	"in_tub", -- 2 set down in the tub (CarryCat arms to nil)
	"scrubbed", -- 3 the mud is off (server: SpaRules.scrubbed)
	"foamed", -- 4 Foam up done (client: the lather bar full)
	"rinsed", -- 5 the rinse done (client: the rinse bar full)
	"brushed", -- 6 the brushing done (server: the stroke that fluffs)
	"bow_tied", -- 7 a bow picked (server: SpaRules.pickBow)
	"photo_taken", -- 8 the photo asked for (server: SpaRules.askPhoto)
	"paid", -- 9 the wash paid (wash_done)
	"recap_closed", -- 10 the recap card closed (client)
})
-- The first step a client report may follow: foamed and rinsed only after the server's scrub, recap_closed after pay.
local washV2After: { [string]: string } =
	{ foamed = "scrubbed", rinsed = "scrubbed", recap_closed = "paid" }
TelemetryRules.WASH_V2_CLIENT_AFTER = table.freeze(washV2After)
-- What the client may report for wash_v2 (ReportStep("wash_v2", detail)).
TelemetryRules.WASH_V2_REPORTS = table.freeze({ "foamed", "rinsed", "recap_closed" })
TelemetryRules.RETURN_V2 = "return_v2"
TelemetryRules.RETURN_V2_FLAG = "returnFunnelV2"
TelemetryRules.RETURN_V2_STEPS = table.freeze({
	"first_session", -- 1 a brand new save loaded (only these saves are in it)
	"day_2", -- 2 a session on the UTC day after the first join
	"checkin_day_2", -- 3 the second check in day claimed
	"build_collected", -- 4 a finished build collected on a later UTC day than the first join (BuildService's collect)
	"day_3", -- 5 a session two UTC days after the first join
	"day_7", -- 6 a session six UTC days after the first join (day 7 of play)
})

-- Steps only the client sees, for the funnel tabs (ReportStep with no detail).
TelemetryRules.CLIENT_STEPS_TABS = table.freeze({ "wash_scrubbed", "starter_info" })

-- Whole UTC days from the first join to `now`: 1 is the day after.
function TelemetryRules.dayOffset(createdAt: number, now: number): number
	local day = TelemetryRules.DAY_SECONDS
	return math.floor(now / day) - math.floor(createdAt / day)
end

-- True when step number `step` is later than `last` (the try's last step); step numbers are positions in the list.
function TelemetryRules.later(last: number, step: number): boolean
	return step > last
end

-- A once per save tab may log step `step` only after its step 1 (so a save that missed the start never shows as a
-- step with no first).
function TelemetryRules.tabEntered(
	logged: { [string]: boolean },
	funnel: string,
	step: number
): boolean
	return step == 1 or logged[`{funnel}:1`] == true
end

-- (issue 2155) The highest step of a once per save tab this save has logged (0 for none), of `count` steps.
function TelemetryRules.lastLogged(
	logged: { [string]: boolean },
	funnel: string,
	count: number
): number
	for step = count, 1, -1 do
		if logged[`{funnel}:{step}`] == true then
			return step
		end
	end
	return 0
end

return TelemetryRules
