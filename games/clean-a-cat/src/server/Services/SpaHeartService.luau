--!strict
-- SpaHeartService: spa hearts (SpaHeartRules, issue 2187, switch spaHearts). With the switch on and the plots placed,
-- every plot gets one heart sign in its Props folder (Model-Agent's CleanACat_Prop_HeartSign when it is in
-- ReplicatedStorage.Assets, else a PH_ placeholder built here), at the plot's SpotHeartSign or beside its opening spot.
-- Each sign carries its slot and the owner's heart count as attributes; nothing else about the owner.
--
-- LikeSpa(slot): 1 a second, bursts of 2. The switch on, slot a whole number 1 to PLOT_COUNT, a player in that slot
-- other than the caller with their save loaded, both with real user ids, the caller's character within REACH studs of
-- that sign, and the caller not among the owner's kept likers (SpaHeartRules.canLike). Then the owner's save gets one
-- more heart and the caller's key, the sign's count goes up, and the caller gets SpaHeartLiked. Anything else does
-- nothing. SpaHeartLiked goes to each player alone with the slots whose current owner they liked, whenever that changes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SpaHeartRules = require(Shared:WaitForChild("SpaHeartRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))

local SpaHeartService = {}

local WOOD = Color3.fromHex("8A5A3B")
local CREAM = Color3.fromHex("FFF6D6")

local sentLiked: { [Player]: string } = {} -- the last SpaHeartLiked list sent, joined, so a same list is not resent
local watched: { [Player]: RBXScriptConnection } = {}

local function on(): boolean
	return LiveFlags.isOn(SpaHeartRules.FLAG)
end

local function placed(): boolean
	return ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true
end

local function ownerOf(slot: number): Player?
	for _, player in Players:GetPlayers() do
		if SpaLayout.slotOf(player) == slot then
			return player
		end
	end
	return nil
end

-- The owner's hearts, made safe; nil while their save is not loaded.
local function stateOf(owner: Player): SpaHeartRules.State?
	local save = DataService.get(owner)
	if save == nil then
		return nil
	end
	return SpaHeartRules.clean(save.spaHearts)
end

-- A placeholder sign: a post and a square board on top, its pivot at the post's foot, the board's front (-Z) out.
local function placeholder(): Model
	local model = Instance.new("Model")
	model.Name = "PH_HeartSign"
	local post = Instance.new("Part")
	post.Name = "Post"
	post.Size = Vector3.new(0.35, 3.2, 0.35)
	post.CFrame = CFrame.new(0, 1.6, 0)
	post.Color = WOOD
	post.Material = Enum.Material.Wood
	post.Parent = model
	local face = Instance.new("Part")
	face.Name = SpaHeartRules.FACE
	face.Size = Vector3.new(2.6, 2.6, 0.25)
	face.CFrame = CFrame.new(0, 4.3, -0.3)
	face.Color = CREAM
	face.Material = Enum.Material.SmoothPlastic
	face.Parent = model
	local edge = Instance.new("Part")
	edge.Name = "Frame"
	edge.Size = Vector3.new(2.9, 2.9, 0.2)
	edge.CFrame = CFrame.new(0, 4.3, -0.15)
	edge.Color = WOOD
	edge.Material = Enum.Material.Wood
	edge.Parent = model
	local pad = Instance.new("Attachment")
	pad.Name = SpaHeartRules.PAD
	pad.Position = Vector3.new(0, -1.3, -0.6)
	pad.Parent = face
	model.WorldPivot = CFrame.new()
	return model
end

local function signFrame(plot: Model, slot: number): CFrame
	local spot = plot:FindFirstChild(SpaHeartRules.SPOT, true)
	if spot and spot:IsA("Attachment") then
		return (spot :: Attachment).WorldCFrame
	end
	return SpaLayout.slotSpot(SpaHeartRules.FALLBACK_SPOT, slot) * CFrame.new(SpaHeartRules.OFFSET)
end

local function makeSign(): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(SpaHeartRules.ASSET) else nil
	local made: Model = if asset and asset:IsA("Model")
		then (asset :: Model):Clone() :: Model
		else placeholder()
	made.Name = SpaHeartRules.NAME
	for _, part in made:GetDescendants() do
		if part:IsA("BasePart") then
			local base = part :: BasePart
			base.Anchored = true
			base.CanCollide = base.Name ~= SpaHeartRules.FACE
		end
	end
	return made
end

local function refreshSigns()
	local show = on() and placed()
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local props = if plot then plot:FindFirstChild(SpaLayout.PROPS_FOLDER) else nil
		if plot == nil or props == nil then
			continue
		end
		local found = props:FindFirstChild(SpaHeartRules.NAME)
		if not show then
			if found then
				found:Destroy()
			end
			continue
		end
		local sign: Model
		if found and found:IsA("Model") then
			sign = found :: Model
		else
			if found then
				found:Destroy()
			end
			sign = makeSign()
			sign:PivotTo(signFrame(plot :: Model, slot))
			sign:SetAttribute(SpaHeartRules.SLOT_ATTRIBUTE, slot)
			sign.Parent = props
		end
		local owner = ownerOf(slot)
		local state = if owner then stateOf(owner) else nil
		local count = if state then state.count else 0
		if sign:GetAttribute(SpaHeartRules.COUNT_ATTRIBUTE) ~= count then
			sign:SetAttribute(SpaHeartRules.COUNT_ATTRIBUTE, count)
		end
	end
end

-- Sends each player the slots whose current owner they liked, when that list changed.
local function pushLiked()
	if not on() then
		return
	end
	local states: { [number]: SpaHeartRules.State } = {}
	for slot = 1, SpaLayout.PLOT_COUNT do
		local owner = ownerOf(slot)
		local state = if owner then stateOf(owner) else nil
		if state then
			states[slot] = state
		end
	end
	for _, player in Players:GetPlayers() do
		local key = SpaHeartRules.keyOf(player.UserId)
		local set: { [number]: boolean } = {}
		if key then
			for slot, state in states do
				if SpaHeartRules.has(state, key) then
					set[slot] = true
				end
			end
		end
		local list = SpaHeartRules.slotList(set)
		local joined = table.concat(list, ",")
		if sentLiked[player] ~= joined then
			sentLiked[player] = joined
			NetService.fire(player, SpaHeartRules.STATE_REMOTE, list)
		end
	end
end

local pending = false
local function refreshSoon()
	if pending then
		return
	end
	pending = true
	task.defer(function()
		pending = false
		refreshSigns()
		pushLiked()
	end)
end

local function signIn(slot: number): Model?
	local plot = SpaLayout.plotModel(slot)
	local props = if plot then plot:FindFirstChild(SpaLayout.PROPS_FOLDER) else nil
	local found = if props then props:FindFirstChild(SpaHeartRules.NAME) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function onLike(player: Player, rawSlot: unknown)
	if not on() or not placed() then
		return
	end
	local slot = Guard.int(rawSlot, 1, SpaLayout.PLOT_COUNT)
	if slot == nil then
		return
	end
	local owner = ownerOf(slot)
	if owner == nil or owner == player then
		return
	end
	local save = DataService.get(owner)
	if save == nil then
		return
	end
	local sign = signIn(slot)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if sign == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	local distance = ((root :: BasePart).Position - sign:GetPivot().Position).Magnitude
	if distance > SpaHeartRules.REACH then
		return
	end
	local state = SpaHeartRules.clean(save.spaHearts)
	local liker = SpaHeartRules.keyOf(player.UserId)
	local ok = SpaHeartRules.canLike(state, liker, SpaHeartRules.keyOf(owner.UserId))
	if not ok or liker == nil then
		return
	end
	save.spaHearts = SpaHeartRules.like(state, liker)
	refreshSoon()
end

local function watch(player: Player)
	local existing: RBXScriptConnection? = watched[player]
	if existing == nil then
		watched[player] =
			player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(refreshSoon)
	end
	refreshSoon()
end

function SpaHeartService.Init(_services: { [string]: any }) end

function SpaHeartService.Start()
	NetService.on(SpaHeartRules.REMOTE, { perSecond = 1, burst = 2 }, onLike)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaHeartRules.FLAG)
		:Connect(function()
			for player in sentLiked do
				sentLiked[player] = nil
			end
			refreshSoon()
		end)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(refreshSoon)
	DataService.onLoaded:Connect(function(_player: Player, _save: SaveSchema.Save)
		refreshSoon()
	end)
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		sentLiked[player] = nil
		local connection: RBXScriptConnection? = watched[player]
		watched[player] = nil
		if connection then
			connection:Disconnect()
		end
		refreshSoon()
	end)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	-- A plot rebuilt (a layout switch, a bigger spa) loses its sign with it: look again now and then.
	task.spawn(function()
		while true do
			task.wait(5)
			if on() then
				refreshSigns()
			end
		end
	end)
end

return SpaHeartService
