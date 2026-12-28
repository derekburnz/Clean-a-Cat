--!strict
-- SpectateController: the owner's spectate and owner mode rows (OwnerModeRules, issues 3385 and 3386). It does
-- nothing for anyone but the owner: the server sets the Player attribute OwnerAccount for him alone, the Settings rows
-- stay hidden without it and the server refuses both remotes from anyone else.
--   Owner mode: the row's pick is sent as RequestOwnerMode("on" | "off").
--   Spectate: picking a player closes Settings, sends RequestSpectate(userId) (the server hides the owner's avatar)
--     and points the camera at that player's Humanoid; Prev and Next walk through the other players, Exit (or the
--     Spectate row's Off) sends RequestSpectate(nil) and gives the camera back to the owner's own character.
--   Play time (switch ownerSpectateTime, issue 4714): the server answers each RequestSpectate with SpectateTime, the
--     watched player's seconds in all and this visit; it is counted on here and shown above the bar, "..." until then.
--   Wash (switch ownerSpectateWash, issue 4754): while the watched player washes a cat, Spa/WashWatch puts that wash on
--     the owner's screen. The other side of it, a player's device that sends its wash while the owner watches it
--     (Spa/WashShare), is started here for everyone and waits for the server's word.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerModeRules = require(Shared:WaitForChild("OwnerModeRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local SettingsCard = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Settings"))
local SpectateBar = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("SpectateBar"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local WashShare = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashShare"))
local WashWatch = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashWatch"))

local SpectateController = {}

local me = Players.LocalPlayer
local target: Player? = nil
local follow: RBXScriptConnection? = nil
local TIME_LOOK = 0.2 -- seconds between looks at the play time while watching
local times: { id: number, total: number, visit: number, at: number }? = nil -- the server's last answer, at os.clock()
local timeHeard = false
local ASK_AGAIN = 3 -- seconds without an answer before asking again (a fast Next, Next can pass the rate limit)
local askedAt = 0
local nextLook = 0
local scrub: any = nil -- ScrubController

local function others(): { number }
	local ids: { number } = {}
	for _, other in Players:GetPlayers() do
		if other ~= me then
			table.insert(ids, other.UserId)
		end
	end
	table.sort(ids)
	return ids
end

local function backToMe()
	local camera = Workspace.CurrentCamera
	local character = me.Character
	local humanoid = if character
		then character:FindFirstChildOfClass("Humanoid") :: Humanoid?
		else nil
	if camera and humanoid then
		camera.CameraSubject = humanoid
	end
end

local function aim()
	if WashWatch.showing() then
		return -- the camera is in the watched player's wash
	end
	local camera = Workspace.CurrentCamera
	local who = target
	local character = if who then who.Character else nil
	local humanoid = if character
		then character:FindFirstChildOfClass("Humanoid") :: Humanoid?
		else nil
	if camera and humanoid and camera.CameraSubject ~= humanoid then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
	end
end

local function showTime()
	nextLook = os.clock() + TIME_LOOK
	local who = target
	if who == nil or not LiveFlags.isOn(OwnerModeRules.TIME_FLAG) then
		SpectateBar.time(nil)
		return
	end
	local known = times
	if known and known.id == who.UserId then
		local since = os.clock() - known.at
		SpectateBar.time(OwnerModeRules.timeWords(known.total + since, known.visit + since))
	else
		SpectateBar.time(OwnerModeRules.timeWords(nil, nil))
		if os.clock() - askedAt >= ASK_AGAIN then
			askedAt = os.clock()
			Remotes.event(OwnerModeRules.SPECTATE_REMOTE):FireServer(who.UserId)
		end
	end
end

-- Listens for the server's answers from the first watch on, so only the owner's device ever does.
local function hearTime()
	if timeHeard then
		return
	end
	timeHeard = true
	Remotes.event(OwnerModeRules.TIME_REMOTE).OnClientEvent
		:Connect(function(id: number, total: number, visit: number)
			times = { id = id, total = total, visit = visit, at = os.clock() }
			showTime()
		end)
end

local function stop(tellServer: boolean)
	local connection = follow
	follow = nil
	if connection then
		connection:Disconnect()
	end
	target = nil
	times = nil
	WashWatch.follow(nil)
	SpectateBar.show(nil)
	SpectateBar.time(nil)
	backToMe()
	if tellServer then
		Remotes.event(OwnerModeRules.SPECTATE_REMOTE):FireServer(nil)
	end
end

local function watch(who: Player)
	target = who
	times = nil
	WashWatch.follow(who)
	hearTime()
	askedAt = os.clock()
	Remotes.event(OwnerModeRules.SPECTATE_REMOTE):FireServer(who.UserId)
	SpectateBar.show(who.DisplayName)
	showTime()
	if follow == nil then
		-- keep the camera on the watched player's body, also after their respawn or when they stream in
		follow = game:GetService("RunService").RenderStepped:Connect(function()
			aim()
			if os.clock() >= nextLook then
				showTime()
			end
		end)
	end
	aim()
end

local function stepTo(direction: number)
	local nextId = OwnerModeRules.step(others(), if target then target.UserId else nil, direction)
	local who = if nextId then Players:GetPlayerByUserId(nextId) else nil
	if who then
		watch(who)
	else
		stop(true)
	end
end

function SpectateController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function SpectateController.Start()
	if scrub then
		WashShare.start(scrub)
		WashWatch.start(scrub)
	end
	SpectateBar.setHandlers(function()
		stepTo(-1)
	end, function()
		stepTo(1)
	end, function()
		stop(true)
	end)
	SettingsCard.onOwner(function(action: string, value: string)
		if me:GetAttribute(OwnerModeRules.OWNER_ATTRIBUTE) ~= true then
			return
		end
		if action == "mode" then
			local mode = OwnerModeRules.parseMode(value)
			if mode ~= nil and LiveFlags.isOn(OwnerModeRules.MODE_FLAG) then
				Remotes.event(OwnerModeRules.MODE_REMOTE):FireServer(value)
			end
		elseif LiveFlags.isOn(OwnerModeRules.SPECTATE_FLAG) then
			local id = tonumber(value)
			local who = if id then Players:GetPlayerByUserId(id) else nil
			if who and who ~= me then
				UI.close("Settings")
				watch(who)
			else
				stop(true)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(who: Player)
		if who == target then
			task.defer(stepTo, 1) -- the watched player left: on to the next, or out when nobody is left
		end
	end)
	me.CharacterAdded:Connect(function()
		if target then
			stop(true) -- a respawn of the owner's own body ends it, and the server shows the new body
		end
	end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. OwnerModeRules.SPECTATE_FLAG)
		:Connect(function()
			if target and not LiveFlags.isOn(OwnerModeRules.SPECTATE_FLAG) then
				stop(false)
			end
		end)
end

return SpectateController
