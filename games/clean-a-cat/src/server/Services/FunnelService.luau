--!strict
-- FunnelService: the parts of the onboarding_v1 funnel (TelemetryRules.ONBOARDING_STEPS) that belong to no
-- feature. Behind the LiveFlags switch `onboardingFunnel` (Telemetry.onboarding checks it).
-- - joined: the save's first load.
-- - loaded, first_move and first_scrub: only the client sees these, so it reports them through ReportStep. A report
--   that arrives before the save has loaded waits for it. A lie only moves our own chart; nothing else changes.
-- - playtime_v1: the play time marks of every session (TelemetryRules.PLAYTIME_MARKS), checked every TICK seconds;
--   its first mark, moved, is the session's first_move report.
-- - The client's side events (ReportStep(name, detail), TelemetryRules.CLIENT_EVENTS): hint_shown,
--   hint_followed_10s and window_opened, only in the save's first session, window_opened only in its first 5 minutes.
-- - left_at: when a player leaves during their first session, the last step they reached (value and field).
-- The feature steps (first_reveal and on) are logged where they happen: SpaService, ToolService, BuildService.
--
-- (switches onboardingV2 and playtimeV2, issue 2061) onboarding_v2, the first five minutes step by step
-- (TelemetryRules.ONBOARDING_V2_STEPS), built here with no hook in the features: it watches what the game already
-- shows (the SudsBox, CarryCat and CarryKind attributes, the save once a second) and hears what it already logs
-- (Telemetry.onEvent, onOnboarding, onEconomy). The client adds loaded (with its device), index_opened, checkin_seen
-- and wash_clean. Steps wait up to DEVICE_WAIT seconds for the device, since it is field 1 and Roblox filters a
-- funnel on step 1 only. Also playtime_v2 (every session), stuck and left_at_v2 (the first session only). No name or
-- id is ever sent: the fields are fixed short words.
--
-- (switches washFunnel, shopFunnel, starterFunnel and returnFunnel, issue 2153) the launch funnel tabs wash_v1,
-- shop_v1, starter_v1 and return_v1 (TelemetryRules), built the same way: they hear what the game already logs
-- (wash_done, purchase_step, pack_offer_shown, shop_opened, pack_bought, checkin_claimed) and the player's CarryCat
-- attribute, and the client adds wash_scrubbed and the Shop window reports (ReportStep "shop" with opened, tab or
-- info). wash_v1 and shop_v1 give each try (a cat, a Shop visit) its own session id; starter_v1 and return_v1 log
-- once per save. return_v1 follows brand new saves only.
--
-- (switches washFunnelV2 and returnFunnelV2, issue 2155) wash_v2 and return_v2, the same tries with the steps v1
-- could not see: SpaService and BuildService call Telemetry.hook where they already check a step (scrubbed, brushed,
-- bow_tied, photo_taken, build_collected) and the client reports foamed, rinsed and recap_closed (ReportStep "wash_v2")
-- and starter_info (starter_v1's info_viewed). wash_v1 and return_v1 are left as they are.
--
-- (switch cleanFunnels, issues 2356 and 2304) The funnel set for the real game, modelled on Catch a Cat Cafe's newest:
-- onboarding_v3, every beat of the opening and the first wash one by one and then the player path, and playtime_v3, the
-- save's whole play time to 12 hours (TelemetryRules). Each is one run per brand new save, field 1 the device. The fact
-- steps are read off the save once a second (and at once when a moment comes); the moments come from what the game
-- already reports (the carry, SpaService's hooks, the opening's tips, the wash bars, the recap card) plus the opening's
-- truck_arrived and box_landed. With the switch on, onboarding_v1, the Onboarding funnel of onboarding_v2, playtime_v1,
-- playtime_v2, wash_v1 and return_v1 send nothing (Telemetry and here); stuck and quit_point follow onboarding_v3.
--
-- (switch onboardingV4, issue 4601) onboarding_v4 in onboarding_v3's place, from the same watch (OnboardingV4Rules): the
-- same first 25 steps, then the steps after the first customer's recap. Its details are remembered in the save as they
-- happen (rememberV4): windows opened (the client's path_window), the Hire tap, the second and third cat's wash.
--
-- (switch visitFunnel, issue 4532) visit_v1, the minutes of each visit: VisitFunnelService, called from here.
-- (switch buildWait, issue 4590) build_wait, players who leave while a build runs: BuildWaitService, called from here.
-- (switch leaveWhere, issue 4763) leave_where, where players stand as they leave: LeaveWhereService, called from here.
-- (switch questSteps, issue 5135) quest_steps_v1, inside each of the ten Main Quests: QuestStepService, called from here.
-- (switch returnWho, issue 5300) return_who, which new players come back the next day: ReturnWhoService, called from here.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OnboardingV4Rules = require(Shared:WaitForChild("OnboardingV4Rules"))
local QuestStepRules = require(Shared:WaitForChild("QuestStepRules"))
local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))

local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LeaveRules = require(Shared:WaitForChild("LeaveRules"))

local BuildWaitService = require(script.Parent:WaitForChild("BuildWaitService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EventFunnelService = require(script.Parent:WaitForChild("EventFunnelService"))
local LeaveTrackService = require(script.Parent:WaitForChild("LeaveTrackService"))
local LeaveWhereService = require(script.Parent:WaitForChild("LeaveWhereService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local QuestStepService = require(script.Parent:WaitForChild("QuestStepService"))
local ReturnWhoService = require(script.Parent:WaitForChild("ReturnWhoService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local VisitFunnelService = require(script.Parent:WaitForChild("VisitFunnelService"))

local FunnelService = {}

local TICK = 1 -- seconds between play time, stuck and save checks
local V2_FLAG = "onboardingV2"

type Playtime = {
	id: string,
	startedAt: number,
	logged: { [number]: boolean },
	loggedV2: { [number]: boolean },
}

-- One player's onboarding_v2 watch for this session.
type V2 = {
	waitFrom: number, -- os.clock() of the load: steps wait for the device until DEVICE_WAIT after it
	queue: { string }, -- steps that wait for the device
	first: boolean, -- the save's first session (a brand new save as it loaded)
	lastStepAt: number, -- os.clock() of the last step sent, or of the load
	stuck: { [number]: boolean }, -- last steps a stuck event was already sent for
	box: unknown, -- the SudsBox attribute as last seen
	carry: unknown, -- the CarryCat attribute as last seen
	connections: { RBXScriptConnection },
}

local pending: { [Player]: { string } } = {} -- client steps reported before the save loaded
local firstSession: { [Player]: boolean } = {} -- players whose `joined` was logged this session
local playtimes: { [Player]: Playtime } = {} -- this session's play time marks
local watches: { [Player]: V2 } = {} -- this session's onboarding_v2 watch, until the save's last write
local devices: { [Player]: string } = {} -- the device each client said it plays on, for this session's fields

local function deviceOf(player: Player): string
	return devices[player] or "unknown"
end
FunnelService.deviceOf = deviceOf -- (shopFunnelV2) field 1 of shop_v2, sent by ShopTrackService

-- The player is leaving. Later, not now: session_end comes in the same moment, before or after this, and EventTallyService
-- asks for its device then (issue 4826).
local function forgetDevice(player: Player)
	task.delay(10, function()
		devices[player] = nil
	end)
end

-- (issue 2153) the launch funnel tabs: one try per cat (wash_v1) or per Shop visit (shop_v1); a try is its session id
-- (a random GUID: the user id is never in it) and the last step it logged.
type Try = { id: string, step: number }
local washes: { [Player]: Try } = {}
local shops: { [Player]: Try } = {}
local newSaves: { [Player]: boolean } = {} -- a brand new save as it loaded (return_v1's cohort)
local visitDays: { [Player]: number } = {} -- (issue 4358) the UTC days from the first join this session counts for

local function newTry(): Try
	return { id = HttpService:GenerateGUID(false), step = 0 }
end

-- Logs `step` for the try when it is later than the last one it logged.
local function advance(
	player: Player,
	attempt: Try,
	flag: string,
	funnel: string,
	steps: { string },
	step: number,
	fields: { string }
)
	if TelemetryRules.later(attempt.step, step) then
		if Telemetry.tabTry(player, flag, funnel, steps, attempt.id, step, fields) then
			attempt.step = step
		end
	end
end

local function washStep(player: Player, name: string)
	if
		not LiveFlags.isOn(TelemetryRules.WASH_FLAG) or LiveFlags.isOn(TelemetryRules.CLEAN_FLAG)
	then
		return
	end
	local save = DataService.get(player)
	local step = table.find(TelemetryRules.WASH_TRY_STEPS, name)
	if save == nil or step == nil or save.suds == SudsRules.BOX then
		return -- the kitten's wash is in onboarding_v2
	end
	local attempt = washes[player]
	if attempt == nil then
		if step ~= 1 then
			return -- a cat taken before the switch went on: no try to put the step in
		end
		attempt = newTry()
		washes[player] = attempt
	end
	local watch = watches[player]
	advance(
		player,
		attempt,
		TelemetryRules.WASH_FLAG,
		TelemetryRules.WASH,
		TelemetryRules.WASH_TRY_STEPS,
		step,
		{
			deviceOf(player),
			if watch and watch.first then "first_session" else "later_session",
		}
	)
	if step == #TelemetryRules.WASH_TRY_STEPS then
		washes[player] = nil
	end
end

-- (washFunnelV2, issue 2155) A step of wash_v2: one try per customer cat, from picked to recap_closed. `fromClient` is
-- a client report (foamed, rinsed, recap_closed): it logs only once the try reached the server step before it
-- (TelemetryRules.WASH_V2_CLIENT_AFTER), so a made up report cannot start or skip ahead in a try.
local washesV2: { [Player]: Try } = {}

local function washV2Step(player: Player, name: string, fromClient: boolean)
	-- (leaveTrack, issue 2634) wash_v3 takes its place, so a wash sends one funnel's events, not two
	if not LiveFlags.isOn(TelemetryRules.WASH_V2_FLAG) or LiveFlags.isOn(LeaveRules.FLAG) then
		return
	end
	local save = DataService.get(player)
	local steps = TelemetryRules.WASH_V2_STEPS
	local step = table.find(steps, name)
	if save == nil or step == nil or save.suds == SudsRules.BOX then
		return -- the kitten's wash is in onboarding_v2
	end
	local attempt = washesV2[player]
	if step == 1 then
		attempt = newTry() -- a new cat: a try left open (no recap card) ends here
		washesV2[player] = attempt
	elseif attempt == nil then
		return -- no cat picked with the switch on: no try to put the step in
	end
	if fromClient then
		local after = table.find(steps, TelemetryRules.WASH_V2_CLIENT_AFTER[name] or "")
		if after == nil or attempt.step < after then
			return
		end
	end
	local watch = watches[player]
	advance(player, attempt, TelemetryRules.WASH_V2_FLAG, TelemetryRules.WASH_V2, steps, step, {
		deviceOf(player),
		if watch and watch.first then "first_session" else "later_session",
	})
	if step == #steps then
		washesV2[player] = nil
	end
end

-- A Shop report from the client ("opened", "tab" or "info"), or a purchase step; a visit starts at "opened".
local function shopStep(player: Player, name: string)
	if
		not LiveFlags.isOn(TelemetryRules.SHOP_FLAG) or LiveFlags.isOn(ShopTrackRules.FUNNEL_FLAG)
	then
		return -- (shopFunnelV2, issue 4711) shop_v2 takes its place: a visit here never ends, so it counts any prompt
	end
	local step = table.find(TelemetryRules.SHOP_STEPS, name)
	if step == nil then
		return
	end
	local attempt = shops[player]
	if step == 1 then
		attempt = newTry()
		shops[player] = attempt
	elseif attempt == nil then
		return -- not in a visit: a prompt from the Starter Pack's own window, a gift and the like
	end
	advance(
		player,
		attempt,
		TelemetryRules.SHOP_FLAG,
		TelemetryRules.SHOP,
		TelemetryRules.SHOP_STEPS,
		step,
		{ deviceOf(player) }
	)
	if step == #TelemetryRules.SHOP_STEPS then
		shops[player] = nil
	end
end

-- starter_v1, once per save; (issue 2155) a step logs only if it is later than the last one this save logged, so
-- info_viewed counts only between pack_opened and the prompt.
local function starterStep(player: Player, name: string)
	local step = table.find(TelemetryRules.STARTER_STEPS, name)
	local save = DataService.get(player)
	if step == nil or save == nil then
		return
	end
	local last = TelemetryRules.lastLogged(
		save.funnel,
		TelemetryRules.STARTER,
		#TelemetryRules.STARTER_STEPS
	)
	if step > 1 and not TelemetryRules.later(last, step) then
		return
	end
	Telemetry.tabOnce(
		player,
		TelemetryRules.STARTER_FLAG,
		TelemetryRules.STARTER,
		TelemetryRules.STARTER_STEPS,
		step,
		{ deviceOf(player) }
	)
end

-- The return tabs: return_v1 (issue 2153) and return_v2 (issue 2155, adds build_collected). Each runs on its own
-- switch and keeps its own steps in the save.
type ReturnTab = { flag: string, funnel: string, steps: { string } }
local RETURN_TABS: { ReturnTab } = {
	{
		flag = TelemetryRules.RETURN_FLAG,
		funnel = TelemetryRules.RETURN,
		steps = TelemetryRules.RETURN_STEPS,
	},
	{
		flag = TelemetryRules.RETURN_V2_FLAG,
		funnel = TelemetryRules.RETURN_V2,
		steps = TelemetryRules.RETURN_V2_STEPS,
	},
}

-- Whether a return tab sends: its own switch, and return_v1 not once cleanFunnels is on (return_v2 replaces it).
local function returnTabOn(tab: ReturnTab): boolean
	return LiveFlags.isOn(tab.flag)
		and not (tab.funnel == TelemetryRules.RETURN and LiveFlags.isOn(TelemetryRules.CLEAN_FLAG))
end

-- `name` in every return tab that has that step.
local function returnStep(player: Player, name: string)
	for _, tab in RETURN_TABS do
		if not returnTabOn(tab) then
			continue
		end
		local step = table.find(tab.steps, name)
		if step then
			Telemetry.tabOnce(player, tab.flag, tab.funnel, tab.steps, step, { deviceOf(player) })
		end
	end
end

-- (returnFunnelV2) A finished build collected: a step of return_v2 only in a session begun on a later UTC day than the
-- first join, so it reads as "came back for the build", not the first session's short builds.
local function onBuildCollected(player: Player)
	if (visitDays[player] or 0) >= 1 then
		returnStep(player, "build_collected")
	end
end

-- The return tabs, once a tick: first_session for a new save, then the day steps for the UTC day the session began on
-- (issue 4358: never the clock now, or a first session played past midnight UTC would count as a return).
local function checkReturn(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	if devices[player] == nil and Telemetry.sessionSeconds(player) < TelemetryRules.DEVICE_WAIT then
		return -- field 1 is the device: wait for it
	end
	local offset = visitDays[player] or 0
	for _, tab in RETURN_TABS do
		if not returnTabOn(tab) then
			continue
		end
		local joined = save.funnel[`{tab.funnel}:1`] == true
		if not joined then
			if newSaves[player] then
				-- the day steps follow once step 1 is in the save; an older save is not in the tab
				Telemetry.tabOnce(player, tab.flag, tab.funnel, tab.steps, 1, { deviceOf(player) })
			end
			continue
		end
		for name, days in TelemetryRules.RETURN_DAYS do
			local step = table.find(tab.steps, name)
			if offset == days and step then
				Telemetry.tabOnce(
					player,
					tab.flag,
					tab.funnel,
					tab.steps,
					step,
					{ deviceOf(player) }
				)
			end
		end
	end
end

-- (cleanFunnels) onboarding_v3 and playtime_v3: this session's watch of one save, from its load to its last write.
type Moment = { name: string, fromClient: boolean }
type V3 = {
	waitFrom: number, -- os.clock() of the load: steps wait for the device until DEVICE_WAIT after it
	queue: { Moment }, -- moments that came while the steps wait for the device
	first: boolean, -- a brand new save as it loaded: only these start the two funnels
	lastStepAt: number, -- os.clock() of the last onboarding_v3 step, or of the load
	stuck: { [number]: boolean }, -- last steps a stuck event was already sent for
	moved: boolean, -- the player's first input came this session
	done: boolean, -- both funnels finished or out: nothing more to read
	quests: OnboardingV4Rules.Quests?, -- (onboardingV4) where the save is in its quests, read again when that moves
	questsAt: string?,
}
local v3s: { [Player]: V3 } = {}
local early: { [Player]: { Moment } } = {} -- moments before the save loaded
local MOMENTS_HELD = 16 -- at most this many moments wait, so a client cannot grow the list

local function cleanOn(): boolean
	return LiveFlags.isOn(TelemetryRules.CLEAN_FLAG)
end

-- The fact steps that hold for this save now.
local function v3FactsOf(
	player: Player,
	save: any,
	state: V3,
	logged: number
): { [string]: boolean }
	local facts = TelemetryRules.v3Facts(
		save,
		GuideRules.state(save),
		player:GetAttribute(SudsRules.BOX_ATTRIBUTE),
		{ box = SudsRules.BOX, done = SudsRules.DONE }
	)
	facts.joined = state.first or logged >= 1
	return facts
end

local function v4On(): boolean
	return cleanOn() and LiveFlags.isOn(OnboardingV4Rules.FLAG)
end

-- The furthest step of the onboarding funnel in play: its number, its name and how many steps it has.
local function lastOnboarding(save: any): (number, string, number)
	if v4On() then
		local step, name = OnboardingV4Rules.last(save.funnel)
		return step, name, OnboardingV4Rules.COUNT
	end
	local step, name = TelemetryRules.lastStepV3(save.funnel)
	return step, name, TelemetryRules.ONBOARDING_V3_COUNT
end

-- (onboardingV4) Where the save is in its quests; nil until the switches are read and it has a guide.
local function questsOf(state: V3, save: any): OnboardingV4Rules.Quests?
	if save.guide == nil or not LiveFlags.isOn(GuideRules.FLAG) or not LiveFlags.read() then
		return nil
	end
	local guide = GuideRules.clean(save.guide)
	local at = `{guide.at}:{guide.count}`
	if state.questsAt ~= at then
		state.questsAt = at
		state.quests = OnboardingV4Rules.quests(guide, LiveFlags.isOn)
	end
	return state.quests
end

-- logV3 for onboarding_v4: True when the save is still in the funnel and not finished.
local function logV4(player: Player, state: V3, save: any, moment: Moment?): boolean
	local logged = OnboardingV4Rules.last(save.funnel)
	if
		(logged == 0 and not OnboardingV4Rules.mayStart(save.funnel, state.first))
		or logged >= OnboardingV4Rules.COUNT
	then
		return false
	end
	local due = OnboardingV4Rules.due(
		save.funnel,
		v3FactsOf(player, save, state, logged),
		GuideRules.state(save),
		questsOf(state, save),
		if moment then moment.name else nil,
		if moment then moment.fromClient else nil
	)
	local played = Telemetry.played(player) or 0
	for _, step in due do
		local name = OnboardingV4Rules.name(step) :: string
		local fields = Telemetry.adFields(player, { deviceOf(player) })
		if not Telemetry.funnelStep(player, OnboardingV4Rules.FUNNEL, step, name, fields) then
			break
		end
		state.lastStepAt = os.clock()
		Telemetry.event(player, "step_time", math.floor(played), { name })
	end
	return #due == 0 or due[#due] < OnboardingV4Rules.COUNT
end

-- Logs what is due in onboarding_v3 for the save, with `moment` the one happening now (nil for none). True when the
-- save is still in the funnel and not finished.
local function logV3(player: Player, state: V3, save: any, moment: Moment?): boolean
	if v4On() then
		return logV4(player, state, save, moment)
	end
	local funnel = TelemetryRules.ONBOARDING_V3
	local count = TelemetryRules.ONBOARDING_V3_COUNT
	local logged = TelemetryRules.lastLogged(save.funnel, funnel, count)
	if (logged == 0 and not state.first) or logged >= count then
		return false -- an older save stays out; a save through it is done
	end
	local due = TelemetryRules.v3Due(
		logged,
		v3FactsOf(player, save, state, logged),
		if moment then moment.name else nil,
		if moment then moment.fromClient else nil
	)
	local played = Telemetry.played(player) or 0
	for _, step in due do
		local name = TelemetryRules.ONBOARDING_V3_STEPS[step].name
		local fields = Telemetry.adFields(player, { deviceOf(player) })
		if not Telemetry.funnelStep(player, funnel, step, name, fields) then
			break -- not sent (a bad call, or logged already): the order holds
		end
		state.lastStepAt = os.clock()
		-- the seconds of play to reach each step, every session counted (Cat Cafe's step_time)
		Telemetry.event(player, "step_time", math.floor(played), { name })
	end
	return #due == 0 or due[#due] < count
end

-- Logs what is due in playtime_v3. True while the save is still in it.
local function logPlaytimeV3(player: Player, state: V3, save: any): boolean
	local funnel = TelemetryRules.PLAYTIME_V3
	local marks = TelemetryRules.PLAYTIME_V3_MARKS
	local logged = TelemetryRules.lastLogged(save.funnel, funnel, #marks)
	if (logged == 0 and not state.first) or logged >= #marks then
		return false
	end
	local played = Telemetry.played(player) or 0
	local moved = state.moved or logged >= TelemetryRules.PLAYTIME_V3_MOVED
	for _, step in TelemetryRules.playtimeV3Due(logged, played, moved) do
		local fields = Telemetry.adFields(player, { deviceOf(player) })
		if not Telemetry.funnelStep(player, funnel, step, marks[step].name, fields) then
			break
		end
	end
	return true
end

-- Both funnels for the player: what the save shows now, then `moment` (nil for none). Before the device came (or
-- DEVICE_WAIT passed) a moment waits in the queue, since field 1 is the device and Roblox filters on step 1.
local function checkV3(player: Player, moment: Moment?)
	if not cleanOn() then
		return
	end
	local state = v3s[player]
	if state == nil then
		if moment then
			local held = early[player] or {}
			early[player] = held
			if #held < MOMENTS_HELD then
				table.insert(held, moment)
			end
		end
		return
	end
	if state.done then
		return
	end
	if devices[player] == nil and os.clock() - state.waitFrom < TelemetryRules.DEVICE_WAIT then
		if moment and #state.queue < MOMENTS_HELD then
			table.insert(state.queue, moment)
		end
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local waiting = state.queue
	state.queue = {}
	local inOnboarding = logV3(player, state, save, nil)
	for _, held in waiting do
		inOnboarding = logV3(player, state, save, held)
	end
	if moment then
		inOnboarding = logV3(player, state, save, moment)
	end
	local inPlaytime = logPlaytimeV3(player, state, save)
	state.done = not inOnboarding and not inPlaytime
end

-- (onboardingV4) A detail of the path happened (OnboardingV4Rules.PATH's marks): kept in the save, then sent if due.
local function rememberV4(player: Player, name: string?)
	local save = DataService.get(player)
	if name and save and v4On() and OnboardingV4Rules.remember(save.funnel, name) then
		checkV3(player, nil)
	end
end

local function momentV3(player: Player, name: string, fromClient: boolean)
	QuestStepService.moment(player, name) -- (questSteps)
	checkV3(player, { name = name, fromClient = fromClient })
	local save = DataService.get(player)
	if save then
		rememberV4(player, OnboardingV4Rules.washStep(save.funnel, name, fromClient))
	end
end

-- (onboardingV4) A customer's wash paid: the save's count of them, and the second and third one's step.
local function paidV4(player: Player)
	local save = DataService.get(player)
	if save and v4On() then
		rememberV4(player, OnboardingV4Rules.paidWash(save.funnel))
	end
end

-- Once a tick: the facts, the play time marks, and a stuck player in their first minutes.
local function tickV3(player: Player, elapsed: number)
	local state = v3s[player]
	if state == nil or not cleanOn() then
		return
	end
	if
		v4On()
		and table.find(
			SupplyRules.readyList(player:GetAttribute(SupplyRules.READY_ATTRIBUTE)),
			ShampooGoalRules.ITEM
		)
	then
		rememberV4(player, "shampoo_readied")
	end
	checkV3(player, nil)
	local save = DataService.get(player)
	if not state.first or save == nil or AdHold.waiting(player) then
		return -- (adHold, issue 3470) never stuck behind Roblox's pre-roll ad
	end
	if TelemetryRules.isStuck(elapsed, os.clock() - state.lastStepAt) then
		local step, name, count = lastOnboarding(save)
		if step > 0 and step < count and not state.stuck[step] then
			state.stuck[step] = true
			Telemetry.event(player, "stuck", step, { name, deviceOf(player) })
		end
	end
end

local function startV3(player: Player, save: any)
	v3s[player] = {
		waitFrom = os.clock(),
		quests = nil,
		questsAt = nil,
		queue = early[player] or {},
		first = save.playSeconds <= 0,
		lastStepAt = os.clock(),
		stuck = {},
		moved = false,
		done = false,
	}
	early[player] = nil
	checkV3(player, nil)
end

-- On the save's last write, for a first session: the last onboarding_v3 step reached (quit_point, value the step
-- number), with held moments sent first, as "unknown" if the device never came.
local function quitV3(player: Player, save: any)
	local state = v3s[player]
	early[player] = nil
	if state ~= nil and state.first and cleanOn() then
		state.waitFrom = -math.huge
		checkV3(player, nil)
		local step, name = lastOnboarding(save)
		if step > 0 then
			local fields = { name, deviceOf(player) }
			if v4On() then
				table.insert(fields, OnboardingV4Rules.washedWord(save.funnel))
			end
			Telemetry.event(player, "quit_point", step, fields)
			LeaveTrackService.atStep(player, step, name) -- (quitWhen, issue 5114) quit_when
		end
	end
	v3s[player] = nil
end

local function v2Key(name: string): string
	return `{TelemetryRules.ONBOARDING_V2}:{TelemetryRules.v2StepNumber(name) or 0}`
end

-- Sends one step, or holds it while the device may still come.
local function stepV2(player: Player, name: string)
	local watch = watches[player]
	if watch == nil or not LiveFlags.isOn(V2_FLAG) then
		return
	end
	if devices[player] == nil and os.clock() - watch.waitFrom < TelemetryRules.DEVICE_WAIT then
		if not table.find(watch.queue, name) then
			table.insert(watch.queue, name)
		end
		return
	end
	if Telemetry.onboardingV2(player, name, deviceOf(player)) then
		watch.lastStepAt = os.clock()
	end
end

-- The held steps, in funnel order (joined first, or the rest are refused).
local function flushV2(player: Player)
	local watch = watches[player]
	if watch == nil or #watch.queue == 0 then
		return
	end
	local waiting = watch.queue
	watch.queue = {}
	watch.waitFrom = -math.huge -- nothing waits any more
	table.sort(waiting, function(a: string, b: string): boolean
		return (TelemetryRules.v2StepNumber(a) or 0) < (TelemetryRules.v2StepNumber(b) or 0)
	end)
	for _, name in waiting do
		stepV2(player, name)
	end
end

-- Whether the save already has the step, or it waits: the checks below skip it then.
local function hasV2(player: Player, save: any, name: string): boolean
	local watch = watches[player]
	return save.funnel[v2Key(name)] == true
		or (watch ~= nil and table.find(watch.queue, name) ~= nil)
end

-- A paid customer wash (not the kitten's): counted in the save up to WASH_COUNT_MAX, and steps 16, 17, 20, 28.
local function customerWashPaid(player: Player, save: any)
	if save.funnel[`{TelemetryRules.ONBOARDING_V2}:1`] ~= true then
		return -- not in the funnel: nothing to count
	end
	for count = 1, TelemetryRules.WASH_COUNT_MAX do
		if TelemetryRules.markOnce(save.funnel, `{TelemetryRules.ONBOARDING_V2}:wash{count}`) then
			local name = TelemetryRules.WASH_STEPS[count]
			if name then
				stepV2(player, name)
			end
			return
		end
	end
end

-- The steps checkSave reads off the save.
local SAVE_STEPS = table.freeze({
	"box_seen",
	"box_opened",
	"first_step_done",
	"spa_opened",
	"first_tool_bought",
	"pet_out",
	"helper_hired",
})

-- The steps read off the save, once a second while the watch runs.
local function checkSave(player: Player, save: any)
	-- (issue 2182) every step read here logged: nothing more to watch. Not helper_hired alone: with openingBonus Jo is
	-- hired after the first customer, and the tool and pet steps after him were never looked at again.
	local all = true
	for _, name in SAVE_STEPS do
		if not hasV2(player, save, name) then
			all = false
			break
		end
	end
	if all then
		return
	end
	local function check(name: string, reached: boolean)
		if reached and not hasV2(player, save, name) then
			stepV2(player, name)
		end
	end
	check("box_seen", player:GetAttribute(SudsRules.BOX_ATTRIBUTE) == true)
	check("box_opened", (tonumber(save.suds) or 0) >= SudsRules.BOX)
	if save.suds == SudsRules.BOX and type(save.met) == "table" then
		-- his second step started, so his first is done (save.met, switch firstPointer)
		local started = 0
		for _, need in SudsRules.NEEDS do
			if save.met[need] == true then
				started += 1
			end
		end
		check("first_step_done", started >= 2)
	end
	check("spa_opened", save.suds == SudsRules.DONE)
	check("first_tool_bought", next(save.tools) ~= nil or next(save.bows) ~= nil)
	local placed = false
	for _, pet in save.pets do
		if pet.slot ~= nil then
			placed = true
			break
		end
	end
	check("pet_out", placed)
	check("helper_hired", next(save.workers) ~= nil)
end

local function onBox(player: Player)
	local watch = watches[player]
	if watch == nil then
		return
	end
	local box = player:GetAttribute(SudsRules.BOX_ATTRIBUTE)
	if box == true then
		stepV2(player, "box_seen")
	elseif box == nil and watch.box == false then
		stepV2(player, "suds_in_tub") -- set down by the player, or by himself after CARRY_SECONDS
	end
	watch.box = box
end

local function onCarry(player: Player)
	local watch = watches[player]
	if watch == nil then
		return
	end
	local carry = player:GetAttribute(CarryRules.ATTRIBUTE)
	if carry == CarryRules.ARMS then
		momentV3(player, "cat_taken", false)
		stepV2(player, "customer_cat_taken")
		washStep(player, "picked")
		washV2Step(player, "picked", false)
	elseif carry == nil and watch.carry == CarryRules.ARMS then
		momentV3(player, "cat_in_tub", false)
		stepV2(player, "customer_cat_in_tub")
		washStep(player, "in_tub")
		washV2Step(player, "in_tub", false)
	end
	watch.carry = carry
	local kind = player:GetAttribute(CarryRules.KIND_ATTRIBUTE)
	if type(kind) == "string" and CatRules.isSpecial(kind) then
		stepV2(player, "visitor_seen")
	end
end

local function startWatch(player: Player, save: any)
	local watch: V2 = {
		waitFrom = os.clock(),
		queue = {},
		first = save.playSeconds <= 0,
		lastStepAt = os.clock(),
		stuck = {},
		box = player:GetAttribute(SudsRules.BOX_ATTRIBUTE),
		carry = player:GetAttribute(CarryRules.ATTRIBUTE),
		connections = {},
	}
	watches[player] = watch
	stepV2(player, "joined")
	table.insert(
		watch.connections,
		player:GetAttributeChangedSignal(SudsRules.BOX_ATTRIBUTE):Connect(function()
			onBox(player)
		end)
	)
	for _, attribute in { CarryRules.ATTRIBUTE, CarryRules.KIND_ATTRIBUTE } do
		table.insert(
			watch.connections,
			player:GetAttributeChangedSignal(attribute):Connect(function()
				onCarry(player)
			end)
		)
	end
end

-- On leave: the attribute watch stops; the watch itself stays for left_at_v2 until the save's last write.
local function stopWatch(player: Player)
	local watch = watches[player]
	if watch then
		for _, connection in watch.connections do
			connection:Disconnect()
		end
		watch.connections = {}
	end
end

-- What the game already logs, turned into onboarding_v2 steps.
local EVENT_STEPS: { [string]: string } = {
	box_opened = "box_opened",
	checkin_claimed = "checkin_claimed",
	crate_earned = "crate_got",
	crate_opened = "crate_opened",
	worker_hired = "helper_hired",
}
local V1_STEPS: { [string]: string } = {
	first_customer = "customer_seen",
	first_build_started = "first_build_started",
}

local function onEvent(player: Player, name: string, value: number?, fields: { string }?)
	if watches[player] == nil then
		return
	end
	-- (issue 2153) the funnel tabs hear what the game already logs
	if name == "wash_done" then
		washStep(player, "paid")
		washV2Step(player, "paid", false)
		paidV4(player)
	elseif name == "crate_earned" then
		rememberV4(player, "crate_got")
	elseif name == "purchase_step" and fields and fields[2] ~= "cancelled" then
		local key, what = fields[1], fields[2]
		if key == StarterRules.PRODUCT then
			if what == "prompt" then
				starterStep(player, "prompt_shown")
			elseif what == "granted" then
				starterStep(player, "bought")
			end
		elseif what == "prompt" then
			shopStep(player, "prompt_shown")
		elseif what == "granted" then
			shopStep(player, "bought")
		end
	elseif name == "pack_offer_shown" then
		starterStep(player, "ad_seen")
	elseif name == "shop_opened" and fields and fields[1] == "pack_button" then
		starterStep(player, "pack_opened")
	elseif name == "pack_bought" then
		starterStep(player, "bought")
	elseif name == "checkin_claimed" and value == 2 and not newSaves[player] then
		-- (issue 4358) not in the first session: past midnight the second day can be claimed without ever leaving
		returnStep(player, "checkin_day_2")
	end
	local step = EVENT_STEPS[name]
	if step then
		stepV2(player, step)
	elseif name == "visitor_result" and fields and fields[1] == "washed" then
		stepV2(player, "visitor_cat_done")
		-- (cleanFunnels) remembered for onboarding_v3's visitor_cat_washed, only in a save that is in it
		local save = DataService.get(player)
		if save ~= nil and save.funnel[`{TelemetryRules.ONBOARDING_V3}:1`] == true then
			save.funnel[TelemetryRules.V3_VISITOR] = true
			checkV3(player, nil)
		end
	elseif name == "wash_done" then
		-- a paid wash; the kitten's photo pays nothing and never logs it
		local save = DataService.get(player)
		if save ~= nil and LiveFlags.isOn(V2_FLAG) then
			customerWashPaid(player, save)
		end
	end
end

local function markPlaytime(player: Player, step: number)
	local state = playtimes[player]
	if state == nil or state.logged[step] then
		return
	end
	-- marked only once sent: a mark passed while the switch was off logs when it goes on
	if Telemetry.playtime(player, state.id, step, firstSession[player] == true) then
		state.logged[step] = true
	end
end

local function markPlaytimeV2(player: Player, step: number)
	local state = playtimes[player]
	local watch = watches[player]
	if state == nil or state.loggedV2[step] then
		return
	end
	local first = watch ~= nil and watch.first
	if Telemetry.playtimeV2(player, state.id, step, deviceOf(player), first) then
		state.loggedV2[step] = true
	end
end

-- Once a tick: steps held too long go without the device, the save's steps are read, and a stuck player is logged.
local function checkV2(player: Player, elapsed: number)
	local watch = watches[player]
	if watch == nil or not LiveFlags.isOn(V2_FLAG) then
		return
	end
	if devices[player] == nil and os.clock() - watch.waitFrom >= TelemetryRules.DEVICE_WAIT then
		flushV2(player)
	end
	local save = DataService.get(player)
	if save == nil or save.funnel[`{TelemetryRules.ONBOARDING_V2}:1`] ~= true then
		return -- not in the funnel (an older save, or joined still waits)
	end
	checkSave(player, save)
	if
		watch.first
		and not AdHold.waiting(player) -- (adHold, issue 3470) never stuck behind Roblox's pre-roll ad
		and TelemetryRules.isStuck(elapsed, os.clock() - watch.lastStepAt)
	then
		local step, name = TelemetryRules.lastStepV2(save.funnel)
		if step > 0 and step < #TelemetryRules.ONBOARDING_V2_STEPS and not watch.stuck[step] then
			watch.stuck[step] = true
			Telemetry.event(player, "stuck", step, { name, deviceOf(player) })
		end
	end
end

local function logStep(player: Player, step: string)
	Telemetry.onboarding(player, step)
	-- (cleanFunnels) the same moments in onboarding_v3, and the first input for playtime_v3's moved
	if step == "loaded" then
		momentV3(player, "loaded", true)
	elseif step == "first_scrub" then
		momentV3(player, "first_scrub", true)
	elseif step == "first_move" then
		local state = v3s[player]
		if state then
			state.moved = true
			checkV3(player, nil)
		end
	end
	if step == "loaded" or step == "first_scrub" then
		stepV2(player, step) -- the same moment in onboarding_v2
	end
	if step == "first_move" then
		markPlaytime(player, 1) -- PLAYTIME_MARKS[1], moved: every session's first input
		markPlaytimeV2(player, 1) -- PLAYTIME_V2_MARKS[1], moved
	end
end

local function onSideEvent(player: Player, rawName: unknown, rawDetail: unknown)
	if not TelemetryRules.clientEvent(rawName, rawDetail) then
		return
	end
	local name, detail = rawName :: string, rawDetail :: string
	-- (cleanFunnels) the opening's tips are onboarding_v3's kitten_out and suds_picked_up
	if name == "hint_shown" and detail == "pick" then
		momentV3(player, "kitten_out", true)
	elseif name == "hint_shown" and detail == "wash" then
		momentV3(player, "suds_picked_up", true)
	end
	if
		name == "hint_shown"
		and detail == "wash"
		and player:GetAttribute(SudsRules.BOX_ATTRIBUTE) == false
	then
		stepV2(player, "suds_picked") -- "Wash him" shows as he lands in the player's arms (OpeningController)
	end
	if not firstSession[player] then
		return
	end
	local state = playtimes[player]
	if
		name == "window_opened"
		and (state == nil or os.clock() - state.startedAt > TelemetryRules.WINDOW_SECONDS)
	then
		return
	end
	Telemetry.clientEvent(player, name, detail)
end

-- loaded with the client's device (issue 2061): kept for this session's fields, never in the save. It may come
-- before the save loads; the first answer stands.
local function onDevice(player: Player, rawDevice: unknown)
	local device = Guard.oneOf(rawDevice, TelemetryRules.DEVICES)
	if device ~= nil and devices[player] == nil and player.Parent ~= nil then
		devices[player] = device
		flushV2(player)
		checkV3(player, nil) -- (cleanFunnels) the held steps go now, with the device
	end
end

-- onboarding_v2's client steps (TelemetryRules.CLIENT_STEPS_V2).
local function onClientStepV2(player: Player, step: string)
	if step == "wash_clean" then
		local save = DataService.get(player)
		if save == nil then
			return
		end
		stepV2(player, if save.suds == SudsRules.BOX then "suds_clean" else "customer_cat_done")
		return
	end
	stepV2(player, step)
end

local function onReportStep(player: Player, rawStep: unknown, rawDetail: unknown)
	if rawStep == "loaded" and rawDetail ~= nil then
		onDevice(player, rawDetail)
		rawDetail = nil -- and loaded itself, as before
	end
	if rawStep == "shop" and rawDetail ~= nil then
		-- (shopFunnel, issue 2153) the client says what it did in the Shop window
		local detail = Guard.oneOf(rawDetail, TelemetryRules.SHOP_REPORTS)
		local name = if detail then TelemetryRules.SHOP_REPORT_STEPS[detail] else nil
		if name then
			shopStep(player, name)
		end
		return
	end
	if rawStep == OnboardingV4Rules.WINDOW_REPORT then
		-- (onboardingV4) a window on the way to a quest opened on the device
		if type(rawDetail) == "string" then
			rememberV4(player, OnboardingV4Rules.WINDOWS[rawDetail])
		end
		return
	end
	if rawStep == QuestStepRules.REPORT then
		QuestStepService.window(player, rawDetail) -- (questSteps) the current quest's window opened on the device
		return
	end
	if rawStep == "window_at" then
		EventFunnelService.window(player, rawDetail) -- (eventFunnel, issue 2987) the event booth opened
	end
	if LeaveTrackService.report(player, rawStep, rawDetail) then
		return -- (leaveTrack, issue 2634) the device's wash step or open window, kept for session_end
	end
	if rawStep == TelemetryRules.WASH_V2 and rawDetail ~= nil then
		-- (washFunnelV2, issue 2155) a wash step only the client sees: foamed, rinsed or recap_closed; (leaveTrack,
		-- issue 2634) also clipped and perfumed, for wash_v3 only
		local detail = Guard.oneOf(rawDetail, LeaveRules.REPORTS)
		if detail then
			LeaveTrackService.washStep(player, detail, true)
		end
		if detail and table.find(TelemetryRules.WASH_V2_REPORTS, detail) then
			washV2Step(player, detail, true)
			momentV3(player, detail, true) -- (cleanFunnels) cat_foamed, cat_rinsed, spa_opened, first_recap_closed
		end
		return
	end
	if rawDetail ~= nil then
		onSideEvent(player, rawStep, rawDetail)
		return
	end
	if rawStep == "wash_scrubbed" then
		washStep(player, "scrubbed") -- (washFunnel) the server's CatStage left dirty, as the client saw it
		return
	end
	if rawStep == "starter_info" then
		starterStep(player, "info_viewed") -- (starterFunnel, issue 2155) the pack's window stayed open
		return
	end
	local stepV3Name = Guard.oneOf(rawStep, TelemetryRules.CLIENT_STEPS_V3)
	if stepV3Name ~= nil then
		momentV3(player, stepV3Name, true) -- (cleanFunnels) truck_arrived, box_landed
		return
	end
	local stepV2Name = Guard.oneOf(rawStep, TelemetryRules.CLIENT_STEPS_V2)
	if stepV2Name ~= nil then
		onClientStepV2(player, stepV2Name)
		return
	end
	local step = Guard.oneOf(rawStep, TelemetryRules.CLIENT_STEPS)
	if step == nil then
		return
	end
	if DataService.get(player) == nil then
		local waiting = pending[player] or {}
		pending[player] = waiting
		if not table.find(waiting, step) then
			table.insert(waiting, step)
		end
		return
	end
	logStep(player, step)
end

function FunnelService.Init(_services: { [string]: any }) end

function FunnelService.Start()
	NetService.on("ReportStep", { perSecond = 2, burst = 4 }, onReportStep)
	Telemetry.onEvent(onEvent)
	Telemetry.onHook(function(player: Player, name: string)
		-- (issue 2155) steps SpaService and BuildService check: scrubbed, brushed, bow_tied, photo_taken, build_collected
		if name == "build_collected" then
			onBuildCollected(player)
		elseif name == "hire_asked" then
			rememberV4(player, "hire_tapped") -- (onboardingV4) WorkerService heard a Hire tap
			QuestStepService.moment(player, name) -- (questSteps)
		elseif watches[player] ~= nil then
			washV2Step(player, name, false)
			momentV3(player, name, false) -- (cleanFunnels) scrubbed, brushed, bow_tied, photo_taken
		end
	end)
	Telemetry.onOnboarding(function(player: Player, stepName: string)
		if watches[player] == nil then
			return
		end
		if stepName == "first_customer" then
			momentV3(player, "customer_at_door", false) -- (cleanFunnels) a customer at the door with their cat
		end
		local step = V1_STEPS[stepName]
		if step then
			stepV2(player, step)
		elseif stepName == "first_photo" then
			-- every photo reports it; the kitten's comes while the save is still in the box stage (this runs before
			-- SpaService names him)
			local save = DataService.get(player)
			if save ~= nil and save.suds == SudsRules.BOX then
				stepV2(player, "suds_photo")
			end
		end
	end)
	Telemetry.onEconomy(
		function(
			player: Player,
			currency: string,
			flow: "source" | "sink",
			transactionType: string,
			sku: string
		)
			if
				currency == "coins"
				and flow == "sink"
				and transactionType == "Shop"
				and table.find(SupplyRules.ITEMS, sku) ~= nil
				and watches[player]
			then
				stepV2(player, "first_tool_bought") -- a supply; tools and bows are read off the save
			end
		end
	)
	DataService.onLoaded:Connect(function(player: Player, save)
		if player.Parent == nil then
			return -- left while the save loaded: nothing to track
		end
		Telemetry.startSession(player, save)
		playtimes[player] = {
			id = `{player.UserId}-{os.time()}`,
			startedAt = os.clock(),
			logged = {},
			loggedV2 = {},
		}
		startWatch(player, save)
		newSaves[player] = save.playSeconds <= 0 -- (returnFunnel) a brand new save
		visitDays[player] =
			TelemetryRules.visitDay(save.createdAt, os.time(), save.playSeconds <= 0)
		-- (cleanFunnels) onboarding_v1 sends nothing then, so a brand new save is its first session all the same
		local joinedV1 = Telemetry.onboarding(player, "joined")
		if joinedV1 or (cleanOn() and save.playSeconds <= 0) then
			firstSession[player] = true
		end
		startV3(player, save)
		VisitFunnelService.start(player, save.playSeconds <= 0) -- (visitFunnel, issue 4532) visit_v1
		BuildWaitService.start(player, save.playSeconds <= 0) -- (buildWait, issue 4590) build_wait
		LeaveWhereService.start(player, save.playSeconds <= 0) -- (leaveWhere, issue 4763) leave_where
		ReturnWhoService.start(player) -- (returnWho, issue 5300) return_who
		-- (adHold, issue 3470) the stuck and early window timers count from the player coming in from behind
		-- Roblox's pre-roll ad, not from the load
		AdHold.onConnected(player, function()
			local now = os.clock()
			local playtime = playtimes[player]
			if playtime then
				playtime.startedAt = now
			end
			local watch = watches[player]
			if watch then
				watch.lastStepAt = now
			end
			local v3 = v3s[player]
			if v3 then
				v3.lastStepAt = now
			end
		end)
		local waiting = pending[player]
		pending[player] = nil
		if waiting then
			-- In funnel order, so loaded comes before first_scrub.
			table.sort(waiting, function(a: string, b: string): boolean
				return (TelemetryRules.stepNumber(a) or 0) < (TelemetryRules.stepNumber(b) or 0)
			end)
			for _, step in waiting do
				logStep(player, step)
			end
		end
	end)
	-- Runs once, as the save is written for the last time.
	DataService.beforeRelease(function(player: Player, save)
		if firstSession[player] then
			firstSession[player] = nil
			if not cleanOn() then
				local step, name = TelemetryRules.lastStep(save.funnel)
				Telemetry.event(player, "left_at", step, { name })
			end
		end
		quitV3(player, save) -- (cleanFunnels) quit_point
		VisitFunnelService.quit(player, devices[player])
		BuildWaitService.quit(player)
		QuestStepService.tick(player, devices[player]) -- (questSteps) a step done in the last second
		LeaveWhereService.quit(player)
		ReturnWhoService.quit(player, save)
		-- (onboardingV2) the same for onboarding_v2, with the device; held steps go first, as "unknown" if need be
		local watch = watches[player]
		if watch and watch.first and LiveFlags.isOn(V2_FLAG) then
			flushV2(player) -- left before the device came: the held steps go as "unknown"
			local step, name = TelemetryRules.lastStepV2(save.funnel)
			if step > 0 then
				Telemetry.event(player, "left_at_v2", step, { name, deviceOf(player) })
			end
		end
		watches[player] = nil
		forgetDevice(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		washes[player] = nil
		washesV2[player] = nil
		shops[player] = nil
		newSaves[player] = nil
		visitDays[player] = nil
		pending[player] = nil
		early[player] = nil
		playtimes[player] = nil
		stopWatch(player)
		if watches[player] == nil then
			forgetDevice(player) -- no save loaded: no last write will clear it
		end
		Telemetry.endSession(player)
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			for player, state in playtimes do
				local elapsed = os.clock() - state.startedAt
				for _, step in TelemetryRules.playtimeDue(elapsed, state.logged) do
					markPlaytime(player, step)
				end
				for _, step in
					TelemetryRules.marksDue(
						TelemetryRules.PLAYTIME_V2_MARKS,
						elapsed,
						state.loggedV2
					)
				do
					markPlaytimeV2(player, step)
				end
				checkV2(player, elapsed)
				tickV3(player, elapsed)
				VisitFunnelService.tick(player, devices[player])
				BuildWaitService.tick(player)
				LeaveWhereService.tick(player)
				QuestStepService.tick(player, devices[player])
				checkReturn(player)
				ReturnWhoService.tick(player)
			end
		end
	end)
end

return FunnelService
