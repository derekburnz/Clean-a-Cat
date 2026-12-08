--!strict
-- FriendWashController: the friend wash's prompt and paw (switch friendWash, issue 2059; FriendWashRules).
--   - At each other player's tub that Roblox says is a friend of this player, a "Help wash" prompt (hold), shown only
--     while this player has friend washes left today (LEFT_ATTRIBUTE) and that spa is open to visitors. A hold asks the
--     server (RequestFriendWash); the server checks everything again.
--   - Over every tub where a friend wash runs (the owner's PROGRESS_ATTRIBUTE), a paw picture with a bar that fills,
--     so everyone on the street sees a friend is helping. Drawn on this device only.
-- Nothing opens by itself; the prompt shows only when the player walks up to a friend's tub.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FriendWashRules = require(Shared:WaitForChild("FriendWashRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local VisitRules = require(Shared:WaitForChild("VisitRules"))

local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))

local REFRESH_SECONDS = 1
local PAW_HEIGHT = 6 -- studs over the tub
local BAR_FILL = Color3.fromRGB(255, 196, 64)
local BAR_BACK = Color3.fromRGB(60, 45, 75)

local FriendWashController = {}

local player = Players.LocalPlayer
local friendOf: { [Player]: boolean } = {} -- Roblox's answer, asked once a player
local asking: { [Player]: boolean } = {}
-- What stands at each other player's tub on this device: the anchor part, its prompt and its paw.
type Spot = { part: Part, prompt: ProximityPrompt?, paw: BillboardGui?, fill: Frame?, slot: number }
local spots: { [Player]: Spot } = {}

local function ask(other: Player)
	if friendOf[other] ~= nil or asking[other] then
		return
	end
	asking[other] = true
	task.spawn(function()
		local ok, yes = pcall(function()
			return player:IsFriendsWithAsync(other.UserId)
		end)
		asking[other] = nil
		if other.Parent == Players then
			friendOf[other] = ok and yes == true
		end
	end)
end

local function clear(other: Player)
	local spot = spots[other]
	if spot then
		spot.part:Destroy()
		spots[other] = nil
	end
end

local function spotFor(other: Player, slot: number): Spot
	local spot = spots[other]
	if spot and spot.slot == slot then
		return spot
	end
	clear(other)
	local part = Instance.new("Part")
	part.Name = "FriendWashSpot"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.CFrame = SpaLayout.slotTubSpot(slot) + Vector3.new(0, 2, 0)
	part.Parent = Workspace
	local made: Spot = { part = part, prompt = nil, paw = nil, fill = nil, slot = slot }
	spots[other] = made
	return made
end

local function setPrompt(spot: Spot, wanted: boolean)
	if not wanted then
		if spot.prompt then
			spot.prompt:Destroy()
			spot.prompt = nil
		end
		return
	end
	if spot.prompt then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Help wash"
	prompt.ObjectText = "Friend's tub"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = FriendWashRules.PROMPT_REACH
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		Remotes.event(FriendWashRules.REMOTE):FireServer()
	end)
	prompt.Parent = spot.part
	spot.prompt = prompt
end

local function setPaw(spot: Spot, progress: number?)
	if progress == nil then
		if spot.paw then
			spot.paw:Destroy()
			spot.paw, spot.fill = nil, nil
		end
		return
	end
	if spot.paw == nil then
		local gui = Instance.new("BillboardGui")
		gui.Name = "FriendWashPaw"
		gui.Size = UDim2.fromScale(3, 3.6)
		gui.StudsOffset = Vector3.new(0, PAW_HEIGHT, 0)
		gui.LightInfluence = 0
		gui.AlwaysOnTop = false
		gui.MaxDistance = 80
		local paw = Instance.new("ImageLabel")
		paw.BackgroundTransparency = 1
		paw.Size = UDim2.fromScale(1, 0.8)
		paw.Image = Icons.IMAGES.Paw
		paw.ScaleType = Enum.ScaleType.Fit
		paw.Parent = gui
		local back = Instance.new("Frame")
		back.BackgroundColor3 = BAR_BACK
		back.BorderSizePixel = 0
		back.Position = UDim2.fromScale(0.1, 0.84)
		back.Size = UDim2.fromScale(0.8, 0.12)
		back.Parent = gui
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = back
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = BAR_FILL
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(0, 1)
		fill.Parent = back
		round:Clone().Parent = fill
		gui.Adornee = spot.part
		gui.Parent = spot.part
		spot.paw, spot.fill = gui, fill
	end
	local fill = spot.fill
	if fill then
		fill.Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
	end
end

local function refresh()
	local on = LiveFlags.isOn(FriendWashRules.FLAG)
	local left = player:GetAttribute(FriendWashRules.LEFT_ATTRIBUTE)
	local canHelp = on and type(left) == "number" and left > 0
	for _, other in Players:GetPlayers() do
		if other == player then
			continue
		end
		local slot = SpaLayout.slotOf(other)
		if not on or slot == nil then
			clear(other)
			continue
		end
		ask(other)
		local spot = spotFor(other, slot :: number)
		local raw = other:GetAttribute(FriendWashRules.PROGRESS_ATTRIBUTE)
		local progress: number? = if type(raw) == "number" then raw else nil
		local open = other:GetAttribute(VisitRules.ALLOWED_ATTRIBUTE) ~= false
		setPrompt(spot, canHelp and friendOf[other] == true and open and progress == nil)
		setPaw(spot, progress)
	end
end

function FriendWashController.Init(_controllers: { [string]: any }) end

function FriendWashController.Start()
	Players.PlayerRemoving:Connect(function(other: Player)
		clear(other)
		friendOf[other] = nil
		asking[other] = nil
	end)
	while true do
		refresh()
		task.wait(REFRESH_SECONDS)
	end
end

return FriendWashController
