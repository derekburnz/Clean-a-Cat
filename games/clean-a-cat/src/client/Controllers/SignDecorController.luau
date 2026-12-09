--!strict
-- SignDecorController: puts each spa owner's sign trims on their gate name sign on the town ring (SignDecorRules,
-- issue 2580). The server sets the owner's Player attribute SignDecorRules.ATTRIBUTE from their save; this client
-- reads it for every plot's owner and clones Model-Agent's CleanACat_Decor_Sign<id> models from Assets onto that
-- slot's gate sign, pivoted on the sign's face (the part Screen of <town asset>_Gate<slot>_Screen, as
-- SpaSignController finds it): every trim is built in that face's frame. Each client draws every sign, so everyone
-- sees everyone's trims and nothing new crosses the network. A free plot or a sign off the ring shows none.
-- The trims are client copies: anchored, no collision, no touch, no query (taps and the camera pass through).
-- Behind the LiveFlags switch signDecor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SignDecorRules = require(Shared:WaitForChild("SignDecorRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local SCREEN_NAME = "Screen"
local KEY_ATTRIBUTE = "SignDecorKey"
local LEAVING_KEEP = 10

local SignDecorController = {}

local watched: { [Player]: { RBXScriptConnection } } = {}
local leaving: { [Player]: boolean } = {}

local function ownerOf(slot: number): Player?
	for _, player in Players:GetPlayers() do
		if not leaving[player] and SpaLayout.slotOf(player) == slot then
			return player
		end
	end
	return nil
end

-- The face of slot's gate name sign on the placed town ring, or nil off the ring or before it streams in.
local function gateScreenOf(slot: number): BasePart?
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	local gate = if town
		then town:FindFirstChild(`{SpaLayout.RING_ASSET}_Gate{slot}_Screen`, true)
		else nil
	local screen = if gate then gate:FindFirstChild(SCREEN_NAME) else nil
	return if screen and screen:IsA("BasePart") then screen :: BasePart else nil
end

local function trimOf(id: string): Model?
	local name = SignDecorRules.asset(id)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets and name then assets:FindFirstChild(name) else nil
	return if asset and asset:IsA("Model") then asset :: Model else nil
end

local function draw(slot: number, on: boolean)
	local screen = gateScreenOf(slot)
	local holder = if screen then screen.Parent else nil
	if screen == nil or holder == nil then
		return
	end
	local owner = if on then ownerOf(slot) else nil
	local ids: { string } = {}
	if owner then
		ids = SignDecorRules.parse(owner:GetAttribute(SignDecorRules.ATTRIBUTE))
	end
	local key = table.concat(ids, ",")
	local existing = holder:FindFirstChild(SignDecorRules.MODEL)
	if existing and existing:GetAttribute(KEY_ATTRIBUTE) == key then
		return -- the same trims already stand on this sign
	end
	if existing then
		existing:Destroy()
	end
	if #ids == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = SignDecorRules.MODEL
	folder:SetAttribute(KEY_ATTRIBUTE, key)
	local at = (screen :: BasePart).CFrame
	for _, id in ids do
		local asset = trimOf(id)
		if asset then
			local model = asset:Clone()
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					local base = part :: BasePart
					base.Anchored = true
					base.CanCollide = false
					base.CanTouch = false
					base.CanQuery = false
				end
			end
			model:PivotTo(at)
			model.Parent = folder
		end
	end
	folder.Parent = holder
end

local function refresh()
	local on = LiveFlags.isOn(SignDecorRules.FLAG)
	for slot = 1, SpaLayout.PLOT_COUNT do
		draw(slot, on)
	end
end

local function watch(player: Player)
	local existing: { RBXScriptConnection }? = watched[player]
	if existing == nil then
		watched[player] = {
			player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(refresh),
			player:GetAttributeChangedSignal(SignDecorRules.ATTRIBUTE):Connect(refresh),
		}
	end
	refresh()
end

function SignDecorController.Init(_controllers: { [string]: any }) end

function SignDecorController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SignDecorRules.FLAG)
		:Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(refresh)
	-- The ring can stream in after the attribute that says it is placed: draw again once a gate's Screen shows up.
	local pending = false
	local function refreshSoon()
		if not pending then
			pending = true
			task.defer(function()
				pending = false
				refresh()
			end)
		end
	end
	local function watchPlots(folder: Instance)
		folder.DescendantAdded:Connect(function(descendant: Instance)
			if
				descendant.Name == SCREEN_NAME
				and descendant:FindFirstAncestor(SpaLayout.RING_NAME) ~= nil
			then
				refreshSoon()
			end
		end)
		refreshSoon()
	end
	Workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == SpaLayout.PLOTS_FOLDER then
			watchPlots(child)
		end
	end)
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if plots then
		watchPlots(plots)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		leaving[player] = true
		local connections: { RBXScriptConnection }? = watched[player]
		watched[player] = nil
		if connections then
			for _, connection in connections do
				connection:Disconnect()
			end
		end
		refresh() -- the leaver's sign goes plain
		task.delay(LEAVING_KEEP, function()
			leaving[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return SignDecorController
