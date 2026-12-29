--!strict
-- LeaveTrackService (switch leaveTrack, issue 2634): wash_v3 (wash_v4 while sprayFirst puts the perfume before the bow,
-- issue 4360) and session_end (LeaveRules). It hears what the game already says (the CarryCat attribute, SpaService's hooks, wash_done) and what the device reports through
-- FunnelService's ReportStep (the wash bars, the wash step and the open window), and sends nothing with the switch
-- off. No name or id goes out: a try's session id is a random GUID and every field is a fixed short word.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LeaveRules = require(Shared:WaitForChild("LeaveRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuitWhenRules = require(Shared:WaitForChild("QuitWhenRules"))
local SprayFirstRules = require(Shared:WaitForChild("SprayFirstRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local LeaveTrackService = {}

type Try = { id: string, step: number, rarity: string, spray: boolean } -- spray: a wash_v4 run (issue 4360)
type State = {
	joinedAt: number, -- os.clock() as the player joined
	loaded: boolean,
	first: boolean, -- a brand new save as it loaded
	kitten: boolean, -- the save in the opening, as last seen
	carry: unknown, -- the CarryCat attribute as last seen
	washAt: string, -- the device's wash step (LeaveRules.WASH_AT)
	window: string, -- the device's open window (LeaveRules.WINDOWS)
	try: Try?, -- this cat's wash_v3 or wash_v4 run
	connection: RBXScriptConnection?,
}

local states: { [Player]: State } = {}
local closing = false
local SERVER_HOOKS = { "scrubbed", "brushed", "bow_tied", "photo_taken" }
local IN_TUB = table.find(LeaveRules.WASH_STEPS, "in_tub") :: number
local PAID = table.find(LeaveRules.WASH_STEPS, "paid") :: number

local function on(): boolean
	return LiveFlags.isOn(LeaveRules.FLAG)
end

-- The save is still in the opening (the kitten's wash is onboarding_v3's, never a wash_v3 run).
local function kittenNow(player: Player, state: State): boolean
	local save = DataService.get(player)
	if save ~= nil then
		state.kitten = save.suds == SudsRules.BOX
	end
	return state.kitten
end

-- A wash_v3 step for the player's cat: `fromClient` for a device report (LeaveRules.due checks its order).
function LeaveTrackService.washStep(player: Player, name: string, fromClient: boolean)
	local state = states[player]
	if not on() or state == nil or not state.loaded or kittenNow(player, state) then
		return
	end
	if name == LeaveRules.WASH_STEPS[1] then
		local kind = player:GetAttribute(CarryRules.KIND_ATTRIBUTE)
		local rarity = if type(kind) == "string" then CatRules.rarityOf(kind) else nil
		state.try = -- a new cat: a run left open ends here
			{
				id = HttpService:GenerateGUID(false),
				step = 0,
				rarity = LeaveRules.rarity(rarity),
				spray = LiveFlags.isOn(SprayFirstRules.FLAG), -- kept for the whole wash
			}
	end
	local try = state.try
	if try == nil then
		return -- no cat picked with the switch on: no run to put the step in
	end
	local session = if state.first then "first_session" else "later_session"
	local funnel, steps = LeaveRules.washFunnel(try.spray)
	for _, step in LeaveRules.due(try.step, name, fromClient, try.spray) do
		if
			not Telemetry.tabTry(
				player,
				LeaveRules.FLAG,
				funnel,
				steps,
				try.id,
				step,
				{ session, try.rarity }
			)
		then
			break -- not sent: the order holds
		end
		try.step = step
	end
	if try.step >= #steps then
		state.try = nil
	end
end

-- A device report through ReportStep: "wash_at" (the wash step it is on) or "window_at" (the open window). True when
-- it was one of these, sent or not. Kept as the latest only; nothing is logged until the player leaves.
function LeaveTrackService.report(player: Player, rawStep: unknown, rawDetail: unknown): boolean
	if rawStep ~= "wash_at" and rawStep ~= "window_at" then
		return false
	end
	local state = states[player]
	if state == nil then
		return true
	end
	if rawStep == "wash_at" then
		local at = Guard.oneOf(rawDetail, LeaveRules.WASH_AT)
		if at then
			state.washAt = at
		end
	else
		local window = Guard.oneOf(rawDetail, LeaveRules.WINDOWS)
		if window then
			state.window = window
		end
	end
	return true
end

local function onCarry(player: Player)
	local state = states[player]
	if state == nil then
		return
	end
	local carry = player:GetAttribute(CarryRules.ATTRIBUTE)
	if carry == CarryRules.ARMS and state.carry ~= CarryRules.ARMS then
		LeaveTrackService.washStep(player, "picked", false)
	elseif carry == nil and state.carry == CarryRules.ARMS then
		LeaveTrackService.washStep(player, "in_tub", false)
	end
	state.carry = carry
end

local function onLoaded(player: Player, save: any)
	local state = states[player]
	if state == nil or state.loaded or player.Parent == nil then
		return
	end
	state.loaded = true
	state.first = save.playSeconds <= 0
	state.kitten = save.suds == SudsRules.BOX
	state.carry = player:GetAttribute(CarryRules.ATTRIBUTE)
	state.connection = player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(function()
		onCarry(player)
	end)
end

local function onJoined(player: Player)
	if states[player] then
		return
	end
	local state: State = {
		joinedAt = os.clock(),
		loaded = false,
		first = false,
		kitten = false,
		carry = nil,
		washAt = "none",
		window = "none",
		try = nil,
		connection = nil,
	}
	states[player] = state
	-- (adHold, issue 3470) the session's length counts from the player coming in from behind Roblox's pre-roll ad
	AdHold.onConnected(player, function()
		if states[player] == state then
			state.joinedAt = os.clock()
		end
	end)
	local save = DataService.get(player)
	if save then
		onLoaded(player, save) -- the save was in before this heard of the join: the services start in no fixed order
	end
end

-- (quitWhen, issue 5114) quit_when, once both halves of it are in: the step (atStep) and the leave (onLeft).
local halves: { [Player]: QuitWhenRules.Halves } = {}

local function quitWhen(player: Player, step: QuitWhenRules.Step?, leave: QuitWhenRules.Leave?)
	if not LiveFlags.isOn(QuitWhenRules.FLAG) then
		return
	end
	local both: QuitWhenRules.Halves = halves[player] or {}
	if halves[player] == nil then
		halves[player] = both
		task.delay(QuitWhenRules.WAIT, function()
			halves[player] = nil
		end)
	end
	both.step = step or both.step
	both.leave = leave or both.leave
	local value, fields = QuitWhenRules.ready(both)
	if value and fields then
		Telemetry.event(player, QuitWhenRules.EVENT, value, fields)
	end
end

-- FunnelService, as a first session's save is let go: the last step the player reached.
function LeaveTrackService.atStep(player: Player, number: number, name: string)
	local state = states[player]
	if state and LiveFlags.isOn(QuitWhenRules.FLAG) then
		kittenNow(player, state) -- the last look at the save, before onLeft asks: still in the opening or not
	end
	quitWhen(player, { number = number, name = name }, nil)
end

-- session_end, once per player as they leave.
local function onLeft(player: Player)
	local state = states[player]
	states[player] = nil
	if state == nil then
		return
	end
	if state.connection then
		state.connection:Disconnect()
	end
	if not on() then
		return
	end
	if AdHold.waiting(player) then
		-- (adHold, issue 3470) gone before Roblox's pre-roll ad ended: never in the game, so no session (Roblox does
		-- not count these against the game either)
		return
	end
	local try = state.try
	local activity, detail = LeaveRules.activity({
		closing = closing,
		loaded = state.loaded,
		kitten = state.loaded and kittenNow(player, state),
		carrying = player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS,
		washAt = state.washAt,
		inTub = try ~= nil and try.step >= IN_TUB and try.step < PAID,
		window = state.window,
	})
	local seconds = os.clock() - state.joinedAt
	Telemetry.event(
		player,
		LeaveRules.EVENT,
		LeaveRules.minutes(seconds),
		{ activity, detail, LeaveRules.band(seconds, state.first) }
	)
	if state.first then
		quitWhen(player, nil, { seconds = seconds, activity = activity })
	end
end

function LeaveTrackService.Init(_services: { [string]: any }) end

function LeaveTrackService.Start()
	Players.PlayerAdded:Connect(onJoined)
	for _, player in Players:GetPlayers() do
		onJoined(player)
	end
	Players.PlayerRemoving:Connect(onLeft)
	game:BindToClose(function()
		closing = true
	end)
	DataService.onLoaded:Connect(onLoaded)
	for _, player in Players:GetPlayers() do
		local save = DataService.get(player)
		if save ~= nil then
			onLoaded(player, save)
		end
	end
	Telemetry.onHook(function(player: Player, name: string)
		if table.find(SERVER_HOOKS, name) then
			LeaveTrackService.washStep(player, name, false)
		end
	end)
	Telemetry.onEvent(function(player: Player, name: string, _value: number?, _fields: { string }?)
		if name == "wash_done" then
			LeaveTrackService.washStep(player, "paid", false)
		end
	end)
end

return LeaveTrackService
