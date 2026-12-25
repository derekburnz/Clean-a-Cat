--!strict
-- SpaFrontWinterService (issue 2434): while the winter town stands (Workspace SpaLayout.WINTER_ON_ATTRIBUTE, switch
-- townWinter), Model-Agent's CleanACat_Area_SpaFrontWinter (PR 2433) stands at each of the six plot pivots, owned or
-- closed, in Workspace.SpaPlots' SpaFrontsWinter folder (WinterLayerRules). Its show pieces (the tier 2 awning snow)
-- follow the plot's own show pieces as SpaShowService sets them, and stand on no closed spa: a front is drawn again
-- whenever what it shows changes. Looks only: anchored, no collision, touch or query. Reads the save; no remote,
-- nothing saved. Gone with the winter town, and with the street (the folder is inside it).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))
local WinterLayerRules = require(Shared:WaitForChild("WinterLayerRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local StationService = require(script.Parent:WaitForChild("StationService"))

local SpaFrontWinterService = {}

local state = {
	queued = false,
	warned = false,
	leaving = {} :: { [Player]: boolean }, -- their spa closes as they go
}

-- The tier `player`'s spa shows its pieces at, or nil for every piece: as SpaShowService reads it.
local function tierFor(player: Player): number?
	if not (LiveFlags.isOn(SpaTierRules.FLAG) and LiveFlags.isOn(BuildLineRules.FLAG)) then
		return nil
	end
	local save = DataService.get(player)
	if save == nil then
		return nil
	end
	return SpaTierRules.tier(save.stations)
end

-- A fresh copy of the layer for a plot that is `owned` by a spa of `tier`, its hidden show pieces taken out.
local function makeFront(
	asset: Model,
	slot: number,
	owned: boolean,
	tier: number?,
	pivot: CFrame
): Model
	local front = asset:Clone() :: Model
	front.Name = `{WinterLayerRules.SPA_FRONT_PREFIX}{slot}`
	front:SetAttribute(WinterLayerRules.SHOWN_ATTRIBUTE, WinterLayerRules.frontKey(owned, tier))
	local hidden: { Instance } = {}
	for _, item in front:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		elseif
			item:IsA("Model") and not WinterLayerRules.frontPieceShown(item.Name, owned, tier)
		then
			table.insert(hidden, item)
		end
	end
	for _, piece in hidden do
		piece:Destroy()
	end
	front:PivotTo(pivot)
	return front
end

local function draw()
	state.queued = false
	local street = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if street == nil then
		return -- the fronts went with the street
	end
	local folder = street:FindFirstChild(WinterLayerRules.SPA_FRONT_FOLDER)
	if Workspace:GetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE) ~= true then
		if folder then
			folder:Destroy()
		end
		return
	end
	local asset = AssetStashService.find(WinterLayerRules.SPA_FRONT_ASSET)
	if asset == nil or not asset:IsA("Model") then
		if not state.warned then
			state.warned = true
			warn(
				`[SpaFrontWinterService] the winter town stands but {WinterLayerRules.SPA_FRONT_ASSET} is missing; plain spa fronts`
			)
		end
		return
	end
	if folder == nil then
		local made = Instance.new("Folder")
		made.Name = WinterLayerRules.SPA_FRONT_FOLDER
		made.Parent = street
		folder = made
	end
	local owners: { [number]: Player } = {}
	local here: { [Player]: boolean } = {}
	for _, player in Players:GetPlayers() do
		here[player] = true
		local slot = SpaLayout.slotOf(player)
		if slot and not state.leaving[player] then
			owners[slot] = player
		end
	end
	for player in state.leaving do
		if not here[player] then
			state.leaving[player] = nil
		end
	end
	for slot = 1, SpaLayout.PLOT_COUNT do
		local name = `{WinterLayerRules.SPA_FRONT_PREFIX}{slot}`
		local placed = (folder :: Instance):FindFirstChild(name)
		local plot = SpaLayout.plotModel(slot)
		if plot == nil then
			if placed then
				placed:Destroy()
			end
			continue
		end
		local owner: Player? = owners[slot]
		local tier = if owner then tierFor(owner) else nil
		local key = WinterLayerRules.frontKey(owner ~= nil, tier)
		if placed and placed:GetAttribute(WinterLayerRules.SHOWN_ATTRIBUTE) == key then
			continue
		end
		if placed then
			placed:Destroy()
		end
		makeFront(asset :: Model, slot, owner ~= nil, tier, (plot :: Model):GetPivot()).Parent =
			folder
	end
end

-- Draws on the next resume point, once however many things changed together.
local function queue()
	if state.queued then
		return
	end
	state.queued = true
	task.defer(draw)
end

function SpaFrontWinterService.Init(_services: { [string]: any }) end

function SpaFrontWinterService.Start()
	Workspace:GetAttributeChangedSignal(SpaLayout.WINTER_ON_ATTRIBUTE):Connect(queue)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(queue)
	for _, flag in { SpaTierRules.FLAG, BuildLineRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(queue)
	end
	-- an owner's tier: their save read, a tier up built (the plot is drawn again), a slot taken or freed
	DataService.onLoaded:Connect(function(_player: Player)
		queue()
	end)
	StationService.onDrawn(function(_player: Player, _folder: Folder)
		queue()
	end)
	local function watch(player: Player)
		player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(queue)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		state.leaving[player] = true
		queue()
	end)
	queue()
end

return SpaFrontWinterService
