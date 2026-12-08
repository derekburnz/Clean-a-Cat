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
local Remotes = require(Shared:WaitForChild("Remotes"))
local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))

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

function FunnelController.Init(_controllers: { [string]: any }) end

function FunnelController.Start()
	task.spawn(reportWashClean)
	task.spawn(reportWashScrubbed)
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
