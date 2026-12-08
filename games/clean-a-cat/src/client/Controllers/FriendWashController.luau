--!strict
-- FriendWashController: the friend wash's prompt and paw (switch friendWash, issue 2059; FriendWashRules).
--   - At each other player's tub that Roblox says is a friend of this player, a "Help wash" prompt (hold), shown only
--     while this player has friend washes left today (LEFT_ATTRIBUTE) and that spa is open to visitors. A hold asks the
--     server (RequestFriendWash); the server checks everything again.
--   - Over every tub where a friend wash runs (the owner's PROGRESS_ATTRIBUTE), a paw picture with a bar that fills,
--     so everyone on the street sees a friend is helping. Drawn on this device only.
--   - (issue 2172) In that tub, the cat being washed (the owner's FriendWashCat and FriendWashDirt attributes): the dirty
--     sitting cat from ReplicatedStorage.Assets, a client copy on this device, with the mud pieces fading and a puff as
--     the bar passes each dirt level (DirtRules.helperLevel, the helper wash's own rule and HelperPuff). It goes when the
--     wash ends. Reduced Motion drops the mud at once and makes no puff. Cosmetic: no remotes.
-- Nothing opens by itself; the prompt shows only when the player walks up to a friend's tub.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local FriendWashRules = require(Shared:WaitForChild("FriendWashRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local VisitRules = require(Shared:WaitForChild("VisitRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local HelperPuff = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("HelperPuff"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))

local REFRESH_SECONDS = 1
local PAW_HEIGHT = 6 -- studs over the tub
local BAR_FILL = Color3.fromRGB(255, 196, 64)
local BAR_BACK = Color3.fromRGB(60, 45, 75)
local CAT_SCALE = 1.5 -- as the player's own tub (ScrubController)
local SEAT_HEIGHT = 1.5 -- the tub's inner floor, as ScrubController
local ASSET_WAIT_SECONDS = 0 -- never waits: the next refresh tries again

local FriendWashController = {}

local player = Players.LocalPlayer
local friendOf: { [Player]: boolean } = {} -- Roblox's answer, asked once a player
local asking: { [Player]: boolean } = {}
-- What stands at each other player's tub on this device: the anchor part, its prompt and its paw.
type Spot = {
	part: Part,
	prompt: ProximityPrompt?,
	paw: BillboardGui?,
	fill: Frame?,
	slot: number,
	cat: Model?, -- the client copy of the cat in the tub
	catKind: string?,
	dirt: number, -- the dirt level the cat came in at
	level: number, -- the mud level shown now
}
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
		if spot.cat then
			spot.cat:Destroy()
		end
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
	local made: Spot = {
		part = part,
		prompt = nil,
		paw = nil,
		fill = nil,
		slot = slot,
		cat = nil,
		catKind = nil,
		dirt = 1,
		level = 1,
	}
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

local function anchorAll(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
end

local function removeCat(spot: Spot)
	if spot.cat then
		spot.cat:Destroy()
	end
	spot.cat, spot.catKind = nil, nil
end

-- Sits the owner's cat in the tub while a friend wash runs (kind and dirt from the owner's attributes) and takes mud off
-- it as `progress` passes each level. A level the bar skips past takes all its pieces at once.
local function setCat(spot: Spot, kind: unknown, dirtRaw: unknown, progress: number?)
	local asset = FriendWashRules.catAsset(kind)
	if progress == nil or asset == nil then
		removeCat(spot)
		return
	end
	if spot.cat and spot.catKind ~= kind then
		removeCat(spot)
	end
	if spot.cat == nil then
		local assets = ReplicatedStorage:WaitForChild("Assets", ASSET_WAIT_SECONDS)
		local template = if assets then assets:FindFirstChild(asset) else nil
		if template == nil or not template:IsA("Model") then
			return
		end
		local dirt = DirtRules.clean(dirtRaw) or 1
		local cat = (template :: Model):Clone() :: Model
		cat.Name = "FriendWashCat"
		for _, piece in cat:GetDescendants() do
			if
				piece:IsA("Model")
				and not DirtRules.keeps(piece:GetAttribute(DirtRules.ATTRIBUTE), dirt)
			then
				piece:Destroy()
			end
		end
		anchorAll(cat)
		cat:ScaleTo(CAT_SCALE)
		cat:PivotTo(SpaLayout.slotTubSpot(spot.slot) * CFrame.new(0, SEAT_HEIGHT, 0))
		cat.Parent = Workspace
		spot.cat, spot.catKind, spot.dirt, spot.level = cat, kind :: string, dirt, dirt
	end
	local cat = spot.cat :: Model
	local level = DirtRules.helperLevel(spot.dirt, progress)
	if level >= spot.level then
		return
	end
	spot.level = level
	local still = Comfort.reducedMotion()
	local gone: { Model } = {}
	for _, item in cat:GetDescendants() do
		if
			item:IsA("Model") and not DirtRules.keeps(item:GetAttribute(DirtRules.ATTRIBUTE), level)
		then
			table.insert(gone, item :: Model)
		end
	end
	if not still then
		HelperPuff.play(gone, level == 0)
	end
	for _, piece in gone do
		piece:Destroy()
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
		setCat(
			spot,
			other:GetAttribute(FriendWashRules.CAT_ATTRIBUTE),
			other:GetAttribute(FriendWashRules.DIRT_ATTRIBUTE),
			progress
		)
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
