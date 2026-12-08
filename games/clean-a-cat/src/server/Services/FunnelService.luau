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
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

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

-- The steps read off the save, once a second while the watch runs.
local function checkSave(player: Player, save: any)
	if hasV2(player, save, "helper_hired") then
		return -- the last step: nothing more to watch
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
		stepV2(player, "customer_cat_taken")
	elseif carry == nil and watch.carry == CarryRules.ARMS then
		stepV2(player, "customer_cat_in_tub")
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

local function onEvent(player: Player, name: string, _value: number?, fields: { string }?)
	if watches[player] == nil then
		return
	end
	local step = EVENT_STEPS[name]
	if step then
		stepV2(player, step)
	elseif name == "visitor_result" and fields and fields[1] == "washed" then
		stepV2(player, "visitor_cat_done")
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
	if watch.first and TelemetryRules.isStuck(elapsed, os.clock() - watch.lastStepAt) then
		local step, name = TelemetryRules.lastStepV2(save.funnel)
		if step > 0 and step < #TelemetryRules.ONBOARDING_V2_STEPS and not watch.stuck[step] then
			watch.stuck[step] = true
			Telemetry.event(player, "stuck", step, { name, deviceOf(player) })
		end
	end
end

local function logStep(player: Player, step: string)
	Telemetry.onboarding(player, step)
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
	if rawDetail ~= nil then
		onSideEvent(player, rawStep, rawDetail)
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
	Telemetry.onOnboarding(function(player: Player, stepName: string)
		if watches[player] == nil then
			return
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
		if Telemetry.onboarding(player, "joined") then
			firstSession[player] = true
		end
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
			local step, name = TelemetryRules.lastStep(save.funnel)
			Telemetry.event(player, "left_at", step, { name })
		end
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
		devices[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		pending[player] = nil
		playtimes[player] = nil
		stopWatch(player)
		if watches[player] == nil then
			devices[player] = nil -- no save loaded: no last write will clear it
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
			end
		end
	end)
end

return FunnelService
