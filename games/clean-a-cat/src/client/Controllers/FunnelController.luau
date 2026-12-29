--!strict
-- FunnelController: reports what only the client sees to the server's funnel (FunnelService, behind the switch
-- onboardingFunnel), which logs it; this only says it happened.
-- - loaded: the game has loaded and the character can move.
-- - first_move: the session's first input (a key, a tap, a click or a gamepad button). The onboarding funnel logs
--   it once per save and the play time funnel once per session (its first mark, moved).
-- - window_opened: the first time each window shows in the session's first 5 minutes (TelemetryRules.WINDOW_SECONDS),
--   so window reports never crowd the funnel steps out of ReportStep's rate limit (Review-QA on #437). The server
--   keeps only the first session's.
-- first_scrub is reported by ScrubController, the opening's hints by OpeningController.
--
-- (issue 2061, onboarding_v2; the server logs only with its switch on) loaded also names the device
-- (TelemetryRules.deviceFrom), field 1 of every step; index_opened and checkin_seen the first time those windows show
-- in a session; wash_clean when the server says one of the session's first two cats left dirty (the kitten's, then a
-- customer's), which the server turns into suds_clean or customer_cat_done.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LeaveRules = require(Shared:WaitForChild("LeaveRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OnboardingV4Rules = require(Shared:WaitForChild("OnboardingV4Rules"))
local QuestStepRules = require(Shared:WaitForChild("QuestStepRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))
local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local FunnelController = {}

local INPUTS = {
	[Enum.UserInputType.Keyboard] = true,
	[Enum.UserInputType.Touch] = true,
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.MouseButton2] = true,
	[Enum.UserInputType.Gamepad1] = true,
}

local function reportFirstInput()
	local connection: RBXScriptConnection? = nil
	connection = UserInputService.InputBegan:Connect(function(input: InputObject)
		if not INPUTS[input.UserInputType] then
			return
		end
		local own = connection
		if own then
			own:Disconnect()
			connection = nil
		end
		Remotes.event("ReportStep"):FireServer("first_move")
	end)
end

-- The device this client plays on, one of TelemetryRules.DEVICES.
local function device(): string
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	return TelemetryRules.deviceFrom(
		UserInputService.PreferredInput.Name,
		math.min(size.X, size.Y),
		GuiService:IsTenFootInterface(),
		UserInputService.VREnabled
	)
end

local V2_WINDOWS: { [string]: string } = { CatIndex = "index_opened", Checkin = "checkin_seen" }
local SHOP_WINDOW = "Shop"
local WASH_CATS = 2 -- the session's first cats whose scrub end is reported: the kitten's and a customer's

-- wash_clean for the session's first WASH_CATS cats, once each, when the server's stage leaves dirty.
local function reportWashClean()
	local reported: { number } = {}
	Remotes.event("CatStage").OnClientEvent
		:Connect(function(catId: unknown, _seq: unknown, stage: unknown)
			if
				#reported >= WASH_CATS
				or type(catId) ~= "number"
				or catId == 0
				or type(stage) ~= "string"
				or stage == "dirty"
				or table.find(reported, catId)
			then
				return
			end
			table.insert(reported, catId)
			Remotes.event("ReportStep"):FireServer("wash_clean")
		end)
end

-- wash_scrubbed for every cat once, when the server's stage leaves dirty (the last 20 cats are remembered).
local function reportWashScrubbed()
	local seen: { number } = {}
	Remotes.event("CatStage").OnClientEvent
		:Connect(function(catId: unknown, _seq: unknown, stage: unknown)
			if
				type(catId) ~= "number"
				or catId == 0
				or type(stage) ~= "string"
				or stage == "dirty"
				or table.find(seen, catId)
			then
				return
			end
			table.insert(seen, catId)
			if #seen > 20 then
				table.remove(seen, 1)
			end
			Remotes.event("ReportStep"):FireServer("wash_scrubbed")
		end)
end

-- (washFunnelV2, issue 2155) The wash steps only this device sees, for wash_v2: foamed and rinsed when the lather or
-- rinse bar fills (ScrubController.meterChanged, switch washMeter), recap_closed when the recap card closes. Each
-- once per bar: a bar that fills again in the same wash (a shake holds it full) is not sent twice. The server keeps
-- a report only once its own scrub (or pay) is in the try. (leaveTrack, issue 2634) The claws and perfume bars report
-- clipped and perfumed the same way, for wash_v3 (LeaveRules.BAR_STEPS); a server without them drops the report.
local BAR_STEPS = LeaveRules.BAR_STEPS
local scrub: any = nil
local recap: any = nil

local function reportWashV2()
	local sentBar: { [string]: boolean } = {}
	if scrub then
		scrub.meterChanged:Connect(function(fill: number?, step: string?)
			if step == "scrub" then
				sentBar = {} -- a new cat's scrub: its bars may report again
				return
			end
			local name = if step then BAR_STEPS[step] else nil
			if name and fill and fill >= 1 and not sentBar[name] then
				sentBar[name] = true
				Remotes.event("ReportStep"):FireServer(TelemetryRules.WASH_V2, name)
			end
		end)
	end
	if recap then
		recap.closed:Connect(function()
			Remotes.event("ReportStep"):FireServer(TelemetryRules.WASH_V2, "recap_closed")
		end)
	end
end

-- (leaveTrack, issue 2634) The wash step this device is on (LeaveRules.washAt, from the step bar and the wash meter)
-- and the window it has open, each sent when it changes, at most once per REPORT_DELAY, so the server can say what a
-- player was doing as they left (session_end). Nothing is sent with the switch off.
local function reportWhere()
	local stage: string? = nil
	local meter: string? = nil
	local window = "none"
	local sentWash = "none"
	local sentWindow = "none"
	local queued = false
	local function flush()
		queued = false
		if not LiveFlags.isOn(LeaveRules.FLAG) then
			return
		end
		local wash = LeaveRules.washAt(stage, meter)
		if wash ~= sentWash then
			sentWash = wash
			Remotes.event("ReportStep"):FireServer("wash_at", wash)
		end
		if window ~= sentWindow then
			sentWindow = window
			Remotes.event("ReportStep"):FireServer("window_at", window)
		end
	end
	local function changed()
		if not queued then
			queued = true
			task.delay(LeaveRules.REPORT_DELAY, flush)
		end
	end
	if scrub then
		scrub.stageChanged:Connect(function(now: string?)
			stage = now
			changed()
		end)
		scrub.meterChanged:Connect(function(_fill: number?, step: string?)
			if step ~= meter then
				meter = step
				changed()
			end
		end)
	end
	UI.onOpened(function(name: string)
		window = LeaveRules.window(name)
		changed()
	end)
	UI.onWindowsChanged(function(open: boolean)
		if not open then
			window = "none"
			changed()
		end
	end)
end

-- (starterFunnel, issue 2155) starter_v1's info_viewed: the pack's window still open STARTER_INFO_SECONDS after it
-- opened, so the cards were read. Once a session; the server logs it once per save, after pack_opened.
local function reportStarterInfo()
	local sent = false
	local openedAt = 0
	UI.onOpened(function(name: string)
		if name ~= StarterViewRules.WINDOW or sent then
			return
		end
		local at = os.clock()
		openedAt = at
		task.delay(TelemetryRules.STARTER_INFO_SECONDS, function()
			if not sent and openedAt == at and UI.isOpen(StarterViewRules.WINDOW) then
				sent = true
				Remotes.event("ReportStep"):FireServer("starter_info")
			end
		end)
	end)
end

-- (onboardingV4, issue 4601) The first time a session each window on the way to a quest opens (OnboardingV4Rules.WINDOWS).
local function reportPathWindows()
	local sent: { [string]: boolean } = {}
	UI.onOpened(function(name: string)
		if OnboardingV4Rules.WINDOWS[name] == nil or sent[name] then
			return
		end
		if LiveFlags.isOn(OnboardingV4Rules.FLAG) then
			sent[name] = true
			Remotes.event("ReportStep"):FireServer(OnboardingV4Rules.WINDOW_REPORT, name)
		end
	end)
end

-- (questSteps, issue 5135) The window of the quest on the card is open: as it opens, and when the quest comes up or a
-- build's coins come with it open already. Never before the coins are there, when the server would not take it.
local QUEST_REPORT_GAP = 2 -- seconds, so opening and closing never crowds the other reports out
local function reportQuestWindows()
	local player = Players.LocalPlayer
	local last = -math.huge
	local waiting = false
	local told: string? = nil -- the quest reported since a window last opened
	local function check()
		if not LiveFlags.isOn(QuestStepRules.FLAG) then
			return
		end
		local at = player:GetAttribute(GuideRules.AT_ATTRIBUTE)
		local place = if type(at) == "number" then QuestStepRules.place(at) else nil
		local quest: GuideRules.Step? = if place then GuideRules.TEN[place] else nil
		if place == nil or quest == nil or told == quest.id then
			return
		end
		local open = false
		local windows: { string } = QuestStepRules.WINDOWS[quest.id] or {}
		for _, window in windows do
			open = open or UI.isOpen(window)
		end
		local coins = player:GetAttribute(Wallet.ATTRIBUTE)
		if
			not open
			or not QuestStepRules.enough(
				place,
				if type(coins) == "number" then coins else 0,
				LiveFlags.isOn
			)
		then
			return
		end
		local left = last + QUEST_REPORT_GAP - os.clock()
		if left <= 0 then
			last = os.clock()
			told = quest.id
			Remotes.event("ReportStep"):FireServer(QuestStepRules.REPORT, quest.id)
		elseif not waiting then
			waiting = true
			task.delay(left, function()
				waiting = false
				check()
			end)
		end
	end
	UI.onOpened(function()
		told = nil
		check()
	end)
	player:GetAttributeChangedSignal(GuideRules.AT_ATTRIBUTE):Connect(check)
	player:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(check)
end

function FunnelController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	recap = controllers.RecapController
end

function FunnelController.Start()
	task.spawn(reportWashClean)
	task.spawn(reportWashScrubbed)
	reportWashV2()
	reportWhere()
	reportStarterInfo()
	reportPathWindows()
	reportQuestWindows()
	UI.onShopUse(function(use: string)
		Remotes.event("ReportStep"):FireServer("shop", use)
	end)
	local windowNames = TelemetryRules.CLIENT_EVENTS.window_opened
	local startedAt = os.clock()
	local sent: { [string]: boolean } = {}
	local sentV2: { [string]: boolean } = {}
	UI.onOpened(function(opened: string)
		if opened == SHOP_WINDOW then
			Remotes.event("ReportStep"):FireServer("shop", "opened")
		end
		local step = V2_WINDOWS[opened]
		if step and not sentV2[step] then
			sentV2[step] = true
			Remotes.event("ReportStep"):FireServer(step)
		end
		local name = if table.find(windowNames, opened) then opened else "other"
		if sent[name] or os.clock() - startedAt > TelemetryRules.WINDOW_SECONDS then
			return
		end
		sent[name] = true
		Remotes.event("ReportStep"):FireServer("window_opened", name)
	end)
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	local player = Players.LocalPlayer
	if player.Character == nil then
		player.CharacterAdded:Wait()
	end
	Remotes.event("ReportStep"):FireServer("loaded", device())
	reportFirstInput()
end

return FunnelController
