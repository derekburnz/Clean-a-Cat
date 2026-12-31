--!strict
-- Telemetry: the one place the game sends analytics to Roblox (AnalyticsService). Server only: Roblox records
-- nothing from a client or from Studio, and a client could send anything.
--
--   Telemetry.funnelStep(player, "onboarding_v1", 2, "first_win")   once per save (remembered in save.funnel)
--   Telemetry.onboarding(player, "first_scrub")   a step of TelemetryRules.ONBOARDING_STEPS, with its milestone_time
--   Telemetry.playtime(player, session, 3, first)  a mark of TelemetryRules.PLAYTIME_MARKS, once per session
--   Telemetry.startSession(player, save) / endSession(player)  FunnelService: where this session's play time starts
--   Telemetry.event(player, "shop_opened", 1, { "phone", "tier_2" })  a custom event, 3 fields at most
--   Telemetry.economy(player, "coins", "source", 50, balance, "Gameplay", "quest_reward")
--   Telemetry.onboardingV2(player, "box_opened", "phone")  (switch onboardingV2) a step of ONBOARDING_V2_STEPS
--   Telemetry.playtimeV2(player, session, 3, "phone", first)  (switch playtimeV2) a mark of PLAYTIME_V2_MARKS
--   Telemetry.funnelStep(player, "onboarding_v3", 5, "box_opened", { "phone" })  (switch cleanFunnels) FunnelService
--   Telemetry.tabTry(player, flag, "wash_v1", steps, session, 2, { "phone" })  (issue 2153) a step of a funnel tab per try
--   Telemetry.tabOnce(player, flag, "starter_v1", steps, 1, { "phone" })  (issue 2153) a step of a once per save tab
--   Telemetry.hook(player, "brushed")  (issue 2155) tells FunnelService a step happened; sends nothing itself
--   Telemetry.onEvent / onOnboarding / onEconomy / onHook(fn)  FunnelService and BadgeService hear what the game logs
--
-- (switch countQueue, issue 5415) What goes to Roblox waits in one queue that stays under Roblox's limit for a server
-- (CountQueueRules): funnel steps first and in order, then the rest. A player's own go out as they leave, how the visit ended before all else. Listeners
-- (onEvent and the like) still hear everything at once. Telemetry.onLost(fn) hears of each count Roblox may not have.
--
-- Every call is wrapped in pcall: analytics must never break gameplay. A wrong call (a bad name, a 4th field)
-- warns in Studio and the log and is not sent. In Studio the last LOG_SIZE calls are kept in Telemetry.recent for QA.
-- Read the results in Creator Hub > Analytics (funnels and custom events), about a day late.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local AdWordRules = require(Shared:WaitForChild("AdWordRules"))
local CountQueueRules = require(Shared:WaitForChild("CountQueueRules"))
local DataService = require(script.Parent.DataService)
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SplitRules = require(Shared:WaitForChild("SplitRules"))
local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))

local FUNNEL_FLAG = "onboardingFunnel"
local V2_FLAG = "onboardingV2" -- onboarding_v2, stuck and left_at_v2 (issue 2061)
local PLAYTIME_V2_FLAG = "playtimeV2" -- playtime_v2 (issue 2061)

-- (switch cleanFunnels, issues 2356 and 2304) The funnel set for the real game: with it on, the side by side copies
-- (onboarding_v1, the built in Onboarding funnel of onboarding_v2, playtime_v1 and playtime_v2) send nothing; FunnelService
-- sends onboarding_v3 and playtime_v3 through Telemetry.funnelStep instead, and stops wash_v1 and return_v1.
local function cleanOn(): boolean
	return LiveFlags.isOn(TelemetryRules.CLEAN_FLAG)
end

local Telemetry = {}

local LOG_SIZE = 200
Telemetry.recent = {} :: { string }

-- This session's start: the save's play time when it loaded and the os.time() then. The save's own playSeconds
-- moves on each autosave, so it is read once, at load.
local sessions: { [Player]: { play: number, at: number } } = {}

function Telemetry.startSession(player: Player, save: { playSeconds: number })
	local session = { play = save.playSeconds, at = os.time() }
	sessions[player] = session
	-- (adHold, issue 3470) the session's clock starts once the player is in from behind Roblox's pre-roll ad
	AdHold.onConnected(player, function()
		session.at = os.time()
	end)
end

function Telemetry.endSession(player: Player)
	sessions[player] = nil
end

-- Seconds this save has been played, this session included; nil before its save loaded. Also
-- Telemetry.played(player), for the check in card's first wait.
local function playedSeconds(player: Player): number?
	local session = sessions[player]
	if session == nil then
		return nil
	end
	if AdHold.waiting(player) then
		return session.play
	end
	return session.play + math.max(0, os.time() - session.at)
end

function Telemetry.played(player: Player): number?
	return playedSeconds(player)
end

-- Seconds of this session so far; 0 before the save loaded.
function Telemetry.sessionSeconds(player: Player): number
	local session = sessions[player]
	return if session and not AdHold.waiting(player) then math.max(0, os.time() - session.at) else 0
end

local function remember(line: string)
	if not RunService:IsStudio() then
		return
	end
	table.insert(Telemetry.recent, line)
	if #Telemetry.recent > LOG_SIZE then
		table.remove(Telemetry.recent, 1)
	end
end

local function sendNow(what: string, fn: () -> ())
	local ok, err = pcall(function()
		fn()
		return nil :: any
	end)
	if not ok then
		warn(`Telemetry: {what} failed: {err}`)
	end
end

-- (countQueue, issue 5415) What waits to go to Roblox, oldest first.
type Waiting = { player: Player, what: string, fn: () -> () }
local funnelSteps: { Waiting } = {}
local others: { Waiting } = {}
local sentAt: { number } = {} -- os.clock() of each count sent in the last minute
local leaving: { [Player]: boolean } = {}
local closing = false
local lostListeners: { (name: string, why: string) -> () } = {}

-- fn(name, why): the funnel, event or sku ("funnel_wash_v4") that was sent past the limit as the player "left", or
-- not sent at all because the queue was "full".
function Telemetry.onLost(fn: (name: string, why: string) -> ())
	table.insert(lostListeners, fn)
end

local function lose(entry: Waiting, why: string)
	local name = string.gsub(entry.what, " ", "_")
	for _, fn in lostListeners do
		task.spawn(fn, name, why)
	end
end

local function sendWaiting(entry: Waiting)
	table.insert(sentAt, os.clock())
	sendNow(entry.what, entry.fn)
end

local function sendDue()
	local room = CountQueueRules.room(sentAt, os.clock(), #Players:GetPlayers(), false)
	for _, list in { funnelSteps, others } do
		local count = math.min(room, #list)
		if count == 0 then
			continue
		end
		room -= count
		local due = table.move(list, 1, count, 1, {} :: { Waiting })
		table.move(list, count + 1, #list + count, 1) -- the rest moves up, nil fills the end
		for _, entry in due do
			sendWaiting(entry)
		end
	end
end

-- Takes the counts of `player` (nil: of everyone) out of `list`, in order.
local function take(list: { Waiting }, player: Player?): { Waiting }
	local taken: { Waiting } = {}
	local kept = 0
	for i = 1, #list do
		local entry = list[i]
		list[i] = nil :: any
		if player == nil or entry.player == player then
			table.insert(taken, entry)
		else
			kept += 1
			list[kept] = entry
		end
	end
	return taken
end

-- The last chance for the counts of `player` (nil: of everyone): all sent now. Past the limit Roblox may refuse them,
-- but keeping them back would lose them for sure (issue 5415: it lost more than Roblox ever refused).
local function sendLast(player: Player?)
	local room = CountQueueRules.room(sentAt, os.clock(), #Players:GetPlayers(), true)
	local last = take(funnelSteps, player)
	local rest = take(others, player)
	table.move(rest, 1, #rest, #last + 1, last)
	for i, entry in last do
		sendWaiting(entry)
		if i > room then
			lose(entry, "left")
		end
	end
end

local function send(player: Player, what: string, isFunnel: boolean, fn: () -> ())
	if not LiveFlags.isOn(CountQueueRules.FLAG) then
		sendWaiting({ player = player, what = what, fn = fn }) -- counted all the same: the switches are read after the first joins
		return
	end
	table.insert(
		if isFunnel then funnelSteps else others,
		{ player = player, what = what, fn = fn }
	)
	if closing or leaving[player] or player.Parent == nil then
		task.defer(sendLast, player) -- once every service has said its last about them
	elseif #funnelSteps + #others > CountQueueRules.MAX_WAITING then
		local oldest = table.remove(if #others > 0 then others else funnelSteps, 1)
		if oldest then
			lose(oldest, "full")
		end
	end
end

function Telemetry.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		leaving[player] = true
		task.defer(sendLast, player)
		task.delay(30, function()
			leaving[player] = nil
		end)
	end)
	game:BindToClose(function()
		closing = true
		sendLast(nil)
	end)
	task.spawn(function()
		while true do
			task.wait(CountQueueRules.TICK)
			sendDue()
		end
	end)
end

-- One step of a funnel, sent once per save. Steps are numbered from 1 in the order players reach them.
-- Returns true when it was sent (the first time for this save).
function Telemetry.funnelStep(
	player: Player,
	funnel: string,
	step: number,
	stepName: string,
	fields: { string }?
): boolean
	if not TelemetryRules.validName(funnel) or not TelemetryRules.validName(stepName) then
		warn(`Telemetry: bad funnel or step name {funnel} {stepName}`)
		return false
	end
	local custom, reason = TelemetryRules.fields(fields)
	if custom == nil then
		warn(`Telemetry: {funnel} {stepName}: {reason}`)
		return false
	end
	local save = DataService.get(player)
	if save == nil or not TelemetryRules.markOnce(save.funnel, `{funnel}:{step}`) then
		return false
	end
	remember(`funnel {funnel} {step} {stepName}`)
	send(player, `funnel {funnel}`, true, function()
		AnalyticsService:LogFunnelStepEvent(
			player,
			funnel,
			tostring(player.UserId),
			step,
			stepName,
			custom
		)
	end)
	return true
end

-- (switch adWord, issue 4363) `fields` with the word of the ad campaign that brought this save (AdWordRules) as the
-- next one; the same `fields` with the switch off or for a save that has no word.
function Telemetry.adFields(player: Player, fields: { string }): { string }
	local save = DataService.get(player)
	if save == nil or not LiveFlags.isOn(AdWordRules.FLAG) then
		return fields
	end
	local word = AdWordRules.of(save.funnel, function(): unknown
		local ok, data = pcall(function(): any
			return player:GetJoinData()
		end)
		return if ok and type(data) == "table" then data.LaunchData else nil
	end)
	if word then
		table.insert(fields, word)
	end
	return fields
end

-- A step of the first session funnel (TelemetryRules.ONBOARDING_STEPS), once per save, behind the switch
-- onboardingFunnel. The first time, a milestone_time event follows with the seconds played to reach it.
type OnboardingListener = (player: Player, stepName: string) -> ()
local onboardingListeners: { OnboardingListener } = {}

-- (issue 2061) fn(player, stepName) on every onboarding_v1 step a feature reports, switch on or off and before the
-- once per save check, so onboarding_v2 can reuse a step (first_customer, first_build_started) with no new hook in
-- the feature. Each runs in its own thread.
function Telemetry.onOnboarding(fn: OnboardingListener)
	table.insert(onboardingListeners, fn)
end

function Telemetry.onboarding(player: Player, stepName: string): boolean
	local step = TelemetryRules.stepNumber(stepName)
	if step == nil then
		warn(`Telemetry: {stepName} is not an onboarding step`)
		return false
	end
	for _, fn in onboardingListeners do
		task.spawn(fn, player, stepName)
	end
	if not LiveFlags.isOn(FUNNEL_FLAG) or cleanOn() then
		return false
	end
	local current = DataService.get(player)
	if current == nil or not TelemetryRules.inFunnel(current.funnel, step, current.playSeconds) then
		return false
	end
	-- (switch splitTests, issue 1398) the player's split group, or H when held out, so each half reads apart
	local tag = player:GetAttribute(SplitRules.TAG_ATTRIBUTE)
	local fields: { string }? = if type(tag) == "string" then { tag } else nil
	if not Telemetry.funnelStep(player, TelemetryRules.ONBOARDING, step, stepName, fields) then
		return false
	end
	-- The seconds of play it took to get here, every session counted (the first session's steps: since its load).
	local played = playedSeconds(player)
	if played then
		Telemetry.event(player, "milestone_time", played, { stepName })
	end
	return true
end

-- A mark of the play time funnel (TelemetryRules.PLAYTIME_MARKS), behind onboardingFunnel. `session` names this
-- session (FunnelService keeps which marks it logged, so each logs once per session). The one field says whether
-- this is the save's first session. True when it was sent.
function Telemetry.playtime(
	player: Player,
	session: string,
	step: number,
	firstSession: boolean
): boolean
	local mark = TelemetryRules.PLAYTIME_MARKS[step]
	if mark == nil or not LiveFlags.isOn(FUNNEL_FLAG) or cleanOn() then
		return false
	end
	local custom =
		TelemetryRules.fields({ if firstSession then "first_session" else "later_session" })
	remember(`funnel {TelemetryRules.PLAYTIME} {step} {mark.name}`)
	send(player, `funnel {TelemetryRules.PLAYTIME}`, true, function()
		AnalyticsService:LogFunnelStepEvent(
			player,
			TelemetryRules.PLAYTIME,
			session,
			step,
			mark.name,
			custom
		)
	end)
	return true
end

-- (switch onboardingV2, issue 2061) A step of onboarding_v2 (TelemetryRules.ONBOARDING_V2_STEPS), once per save, on
-- Roblox's own onboarding funnel (Creator Hub > Analytics > Funnels > Onboarding). Field 1 is the device
-- (TelemetryRules.DEVICES); no name or id is ever sent. True when it was sent.
function Telemetry.onboardingV2(player: Player, stepName: string, device: string): boolean
	local step = TelemetryRules.v2StepNumber(stepName)
	if step == nil then
		warn(`Telemetry: {stepName} is not an onboarding_v2 step`)
		return false
	end
	if not LiveFlags.isOn(V2_FLAG) or cleanOn() then
		return false
	end
	local save = DataService.get(player)
	if save == nil or not TelemetryRules.inFunnelV2(save.funnel, step, save.playSeconds) then
		return false
	end
	local custom = TelemetryRules.fields({
		if table.find(TelemetryRules.DEVICES, device) then device else "unknown",
	})
	if not TelemetryRules.markOnce(save.funnel, `{TelemetryRules.ONBOARDING_V2}:{step}`) then
		return false
	end
	remember(`funnel {TelemetryRules.ONBOARDING_V2} {step} {stepName}`)
	send(player, `funnel {TelemetryRules.ONBOARDING_V2}`, true, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, stepName, custom)
	end)
	return true
end

-- (switch playtimeV2, issue 2061) A mark of playtime_v2 (TelemetryRules.PLAYTIME_V2_MARKS), once per session
-- (FunnelService keeps which). Fields: the device, and whether this is the save's first session.
function Telemetry.playtimeV2(
	player: Player,
	session: string,
	step: number,
	device: string,
	firstSession: boolean
): boolean
	local mark = TelemetryRules.PLAYTIME_V2_MARKS[step]
	if mark == nil or not LiveFlags.isOn(PLAYTIME_V2_FLAG) or cleanOn() then
		return false
	end
	local custom = TelemetryRules.fields({
		if table.find(TelemetryRules.DEVICES, device) then device else "unknown",
		if firstSession then "first_session" else "later_session",
	})
	remember(`funnel {TelemetryRules.PLAYTIME_V2} {step} {mark.name}`)
	send(player, `funnel {TelemetryRules.PLAYTIME_V2}`, true, function()
		AnalyticsService:LogFunnelStepEvent(
			player,
			TelemetryRules.PLAYTIME_V2,
			session,
			step,
			mark.name,
			custom
		)
	end)
	return true
end

-- (switches washFunnel and shopFunnel, issue 2153) A step of a recurring funnel tab (wash_v1, shop_v1): `session` is
-- one try (one cat, one shop visit), `steps` the tab's step names. The caller keeps which steps the try has logged.
-- True when it was sent.
function Telemetry.tabTry(
	player: Player,
	flag: string,
	funnel: string,
	steps: { string },
	session: string,
	step: number,
	fields: { string }?
): boolean
	local stepName = steps[step]
	if stepName == nil or not LiveFlags.isOn(flag) then
		return false
	end
	local custom, reason = TelemetryRules.fields(fields)
	if custom == nil then
		warn(`Telemetry: {funnel} {stepName}: {reason}`)
		return false
	end
	remember(`funnel {funnel} {step} {stepName}`)
	send(player, `funnel {funnel}`, true, function()
		AnalyticsService:LogFunnelStepEvent(player, funnel, session, step, stepName, custom)
	end)
	return true
end

-- (switches starterFunnel and returnFunnel, issue 2153) A step of a once per save funnel tab, in order: step 1, then
-- the rest only for a save that logged step 1. True when it was sent now.
function Telemetry.tabOnce(
	player: Player,
	flag: string,
	funnel: string,
	steps: { string },
	step: number,
	fields: { string }?
): boolean
	local stepName = steps[step]
	if stepName == nil or not LiveFlags.isOn(flag) then
		return false
	end
	local save = DataService.get(player)
	if save == nil or not TelemetryRules.tabEntered(save.funnel, funnel, step) then
		return false
	end
	return Telemetry.funnelStep(player, funnel, step, stepName, fields)
end

-- A side event the client reported (TelemetryRules.CLIENT_EVENTS), once per save for each name and detail, behind
-- onboardingFunnel. Value: the seconds played so far.
function Telemetry.clientEvent(player: Player, name: string, detail: string)
	if not LiveFlags.isOn(FUNNEL_FLAG) or not TelemetryRules.clientEvent(name, detail) then
		return
	end
	local save = DataService.get(player)
	if save == nil or not TelemetryRules.markOnce(save.funnel, `{name}:{detail}`) then
		return
	end
	Telemetry.event(player, name, playedSeconds(player) or 0, { detail })
end

-- returned_day_2, once per save: the player is back on the day after their first join. The one field says
-- whether a long build was running when they left, which tells us if the day 2 hook works.
-- Behind the switch onboardingFunnel.
function Telemetry.returnedDay2(player: Player, longBuildRunning: boolean)
	if not LiveFlags.isOn(FUNNEL_FLAG) then
		return
	end
	local save = DataService.get(player)
	if save == nil or not TelemetryRules.isDay2(save.createdAt, os.time()) then
		return
	end
	-- Only saves in the funnel (their first session logged joined), like every onboarding step. (issue 4358) With
	-- cleanFunnels on that is onboarding_v3's joined: onboarding_v1 logs nothing then.
	if
		not TelemetryRules.inFunnel(save.funnel, 2, save.playSeconds)
		and save.funnel[`{TelemetryRules.ONBOARDING_V3}:1`] ~= true
		and save.funnel["onboarding_v4:1"] ~= true -- (onboardingV4) OnboardingV4Rules.FUNNEL
	then
		return
	end
	if not TelemetryRules.markOnce(save.funnel, "returned_day_2") then
		return
	end
	Telemetry.event(
		player,
		"returned_day_2",
		1,
		{ if longBuildRunning then "long_build" else "no_long_build" }
	)
end

-- (badges, issue 2054) Functions told of every custom event, so a feature can count something the game already
-- logs (BadgeService counts wash_done and wash_stars) without a hook in the code that logs it. Each runs in its own
-- thread, so an error there never stops the event. `fields` are the event's own short words (FunnelService reads
-- visitor_result's "washed"); a listener must not change them.
type Listener = (player: Player, name: string, value: number?, fields: { string }?) -> ()
local listeners: { Listener } = {}

function Telemetry.onEvent(fn: Listener)
	table.insert(listeners, fn)
end

-- (issue 2155) A funnel hook: a feature says a step happened where it already checks it (SpaService's scrub, brush,
-- bow and photo; BuildService's collect) and FunnelService decides whether a tab logs it. Nothing is sent from here,
-- so a hook costs nothing with every tab off. Each listener runs in its own thread.
type HookListener = (player: Player, name: string) -> ()
local hookListeners: { HookListener } = {}

function Telemetry.onHook(fn: HookListener)
	table.insert(hookListeners, fn)
end

function Telemetry.hook(player: Player, name: string)
	for _, fn in hookListeners do
		task.spawn(fn, player, name)
	end
end

-- A custom event with a number value (a count, seconds, an amount) and up to 3 short fields.
function Telemetry.event(player: Player, name: string, value: number?, fields: { string }?)
	if not TelemetryRules.validName(name) then
		warn(`Telemetry: bad event name {name}`)
		return
	end
	local custom, reason = TelemetryRules.fields(fields)
	if custom == nil then
		warn(`Telemetry: {name}: {reason}`)
		return
	end
	for _, fn in listeners do
		task.spawn(fn, player, name, value, fields)
	end
	remember(`event {name} {value or 1}`)
	if CountQueueRules.UNREAD[name] and LiveFlags.isOn(CountQueueRules.FLAG) then
		return
	end
	local what = `event {name}`
	local function log()
		AnalyticsService:LogCustomEvent(player, name, value or 1, custom)
	end
	if CountQueueRules.AT_ONCE[name] then
		sendWaiting({ player = player, what = what, fn = log })
	else
		send(player, what, false, log)
	end
end

type EconomyListener = (
	player: Player,
	currency: string,
	flow: "source" | "sink",
	transactionType: string,
	sku: string,
	amount: number
) -> ()
local economyListeners: { EconomyListener } = {}

-- (issue 2061) fn(player, currency, flow, transactionType, sku, amount) on every economy event, so onboarding_v2's
-- first_tool_bought hears a supply bought with coins and the Best spa board (issue 2049) hears spa pay. Each runs in
-- its own thread.
function Telemetry.onEconomy(fn: EconomyListener)
	table.insert(economyListeners, fn)
end

-- Currency in (a source) or out (a sink). transactionType is an Enum.AnalyticsEconomyTransactionType name, such
-- as "Gameplay", "Shop" or "IAP"; sku names what it was for.
function Telemetry.economy(
	player: Player,
	currency: string,
	flow: "source" | "sink",
	amount: number,
	balance: number,
	transactionType: string,
	sku: string,
	fields: { string }?
)
	if amount <= 0 then
		return
	end
	local custom, reason = TelemetryRules.fields(fields)
	if custom == nil then
		warn(`Telemetry: economy {sku}: {reason}`)
		return
	end
	for _, fn in economyListeners do
		task.spawn(fn, player, currency, flow, transactionType, sku, amount)
	end
	remember(`economy {flow} {currency} {amount} {sku}`)
	send(player, `economy {sku}`, false, function()
		AnalyticsService:LogEconomyEvent(
			player,
			if flow == "source"
				then Enum.AnalyticsEconomyFlowType.Source
				else Enum.AnalyticsEconomyFlowType.Sink,
			currency,
			amount,
			math.max(0, math.floor(balance)),
			transactionType,
			sku,
			custom
		)
	end)
end

return Telemetry
