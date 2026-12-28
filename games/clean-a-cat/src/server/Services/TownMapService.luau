--!strict
-- TownMapService: one tap travel round the town ring (TownMapRules, issue 2047), behind townMap and only while the
-- ring is placed. TownTravel(spot): the spot must be one of TownMapRules' trips, the player must not be carrying a
-- cat (CarryRules.ATTRIBUTE; with homeDoorCat only one in their arms counts) and their last trip must be TownMapRules.COOLDOWN seconds back; then the server moves
-- the character: to a station's spot on the square, to their own spa's spawn for Home, or to another spa's front
-- step. A trip that can't happen does nothing; the map card dims what can't be tapped.
-- (issue 2127) It also stands the station props on the square, each at its Spot_<station> behind its own switch
-- (TownPropRules); a prop whose model is missing is left out with a warning. (issue 2415) A prop with a swap stands
-- as the swap's asset while the swap's switch is on, and is swapped in place when that changes.
-- (issue 2434) While the winter town stands, each placed prop whose asset has a winter layer (WinterLayerRules) gets
-- it on its pivot, in the town's StationsWinter folder; it goes when winter ends, the prop goes or its asset swaps.
-- (stationLayout, issue 2567) With the switch on the mailbox stands at its SPREAD spot and every
-- prop with a body but no box or barrier of its own gets the invisible box players bump into; turning it places
-- every prop again. Trips to a station follow the same spot. (standsAside, issue 3307) With that switch on too the two
-- stand at their ASIDE spots, beside the spa walks; turning it places them again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local WinterLayerRules = require(Shared:WaitForChild("WinterLayerRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local TownMapService = {}

local LIFT = Vector3.new(0, 3, 0) -- the root stands this far over the ground

local lastTrip: { [Player]: number } = {}

-- (issue 2127) The station props on the square (TownPropRules): each wanted one at its Spot_<station>, the rest
-- taken away. Redrawn when the town is placed or taken away and when a prop's switch changes.
local warned: { [string]: boolean } = {}

local function findSpot(name: string): CFrame?
	local attachment = SpaLayout.townAttachment(name)
	return if attachment then attachment.WorldCFrame else nil
end

local function drawProps()
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	local wanted = TownPropRules.wanted(town ~= nil and SpaLayout.ring(), LiveFlags.isOn)
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local keep: { [string]: boolean } = {}
	for _, prop in wanted do
		keep[TownPropRules.NAME_PREFIX .. prop.station] = true
	end
	if stations then
		for _, child in stations:GetChildren() do
			if not keep[child.Name] then
				child:Destroy()
			end
		end
	end
	if town == nil or #wanted == 0 then
		return
	end
	if stations == nil then
		local made = Instance.new("Folder")
		made.Name = TownPropRules.FOLDER
		made.Parent = town
		stations = made
	end
	local layout = LiveFlags.isOn(TownPropRules.LAYOUT_FLAG)
	local aside = LiveFlags.isOn(TownPropRules.ASIDE_FLAG)
	local front = LiveFlags.isOn(TownPropRules.FRONT_FLAG)
	local back = LiveFlags.isOn(TownPropRules.BACK_FLAG)
	for _, prop in wanted do
		local name = TownPropRules.NAME_PREFIX .. prop.station
		-- (issue 2415) the swap's asset while its switch is on; the prop's own if the swap's model is missing
		local assetName = TownPropRules.assetOf(prop, LiveFlags.isOn)
		local asset = AssetStashService.find(assetName) -- (stashMore) kept off the phones
		if (asset == nil or not asset:IsA("Model")) and assetName ~= prop.asset then
			if not warned[assetName] then
				warned[assetName] = true
				warn(
					`[TownMapService] {assetName} is missing; {prop.station} stands as {prop.asset}`
				)
			end
			assetName = prop.asset
			asset = AssetStashService.find(assetName)
		end
		local placed = (stations :: Instance):FindFirstChild(name)
		if placed then
			if
				placed:GetAttribute(TownPropRules.ASSET_ATTRIBUTE) == assetName
				and placed:GetAttribute(TownPropRules.LAYOUT_ATTRIBUTE) == layout
				and placed:GetAttribute(TownPropRules.ASIDE_ATTRIBUTE) == aside
				and placed:GetAttribute(TownPropRules.FRONT_ATTRIBUTE) == front
				and placed:GetAttribute(TownPropRules.BACK_ATTRIBUTE) == back
			then
				continue
			end
			placed:Destroy() -- the wanted asset or the layout changed: place it again
		end
		local spot = TownPropRules.spotFrame(
			prop.station,
			findSpot,
			layout,
			aside,
			front,
			back and TownPropRules.stepsBack(prop.station, assetName)
		)
		if asset == nil or not asset:IsA("Model") or spot == nil then
			if not warned[name] then
				warned[name] = true
				warn(
					`[TownMapService] {prop.flag} is on but {assetName} or its spot is missing; no {prop.station} prop`
				)
			end
			continue
		end
		local model = (asset :: Model):Clone()
		model.Name = name
		model:SetAttribute(TownPropRules.ASSET_ATTRIBUTE, assetName)
		model:SetAttribute(TownPropRules.LAYOUT_ATTRIBUTE, layout)
		model:SetAttribute(TownPropRules.ASIDE_ATTRIBUTE, aside)
		model:SetAttribute(TownPropRules.FRONT_ATTRIBUTE, front)
		model:SetAttribute(TownPropRules.BACK_ATTRIBUTE, back)
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then
				(item :: BasePart).Anchored = true
			end
		end
		model:PivotTo(spot)
		local solid = if layout then TownPropRules.bodyOf(assetName) else nil
		if solid and solid.bump then
			-- (issue 2376) one invisible box players bump into, so nobody stands inside the prop
			local blocker = Instance.new("Part")
			blocker.Name = TownPropRules.BLOCK_NAME
			blocker.Anchored = true
			blocker.CanCollide = true
			blocker.CanQuery = false
			blocker.CanTouch = false
			blocker.CastShadow = false
			blocker.Transparency = 1
			blocker.Size = solid.size
			blocker.CFrame = spot * CFrame.new(solid.at)
			blocker.Parent = model
		end
		model.Parent = stations
	end
end

-- (issue 2434) The stalls' winter layers: while the winter town stands, each placed prop whose asset has a layer
-- (WinterLayerRules.stallLayer) gets a copy on its pivot in the town's STALL_FOLDER; the rest are taken away. Looks
-- only: anchored, no collision, touch or query.
local function dressProps()
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	if town == nil then
		return -- the layers went with the town
	end
	local winter = Workspace:GetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE) == true
	local stations = town:FindFirstChild(TownPropRules.FOLDER)
	local function has(name: string): boolean
		local found = AssetStashService.find(name)
		return found ~= nil and found:IsA("Model")
	end
	local want: { [string]: { layer: string, pivot: CFrame } } = {}
	if winter and stations then
		for _, prop in stations:GetChildren() do
			local asset = prop:GetAttribute(TownPropRules.ASSET_ATTRIBUTE)
			if not prop:IsA("Model") or type(asset) ~= "string" then
				continue
			end
			local layer = WinterLayerRules.stallLayer(asset, true, has)
			if layer then
				want[WinterLayerRules.stallName(prop.Name)] =
					{ layer = layer, pivot = (prop :: Model):GetPivot() }
			end
		end
	end
	local layers = town:FindFirstChild(WinterLayerRules.STALL_FOLDER)
	if next(want) == nil then
		if layers then
			layers:Destroy()
		end
		return
	end
	if layers == nil then
		local made = Instance.new("Folder")
		made.Name = WinterLayerRules.STALL_FOLDER
		made.Parent = town
		layers = made
	end
	for _, child in (layers :: Instance):GetChildren() do
		local wanted: { layer: string, pivot: CFrame }? = want[child.Name]
		if
			wanted == nil
			or child:GetAttribute(WinterLayerRules.LAYER_ATTRIBUTE) ~= wanted.layer
		then
			child:Destroy()
		end
	end
	for name, wanted in want do
		local placed = (layers :: Instance):FindFirstChild(name)
		if placed and placed:IsA("Model") then
			(placed :: Model):PivotTo(wanted.pivot)
			continue
		end
		local asset = AssetStashService.find(wanted.layer)
		if asset == nil or not asset:IsA("Model") then
			continue
		end
		local model = (asset :: Model):Clone()
		model.Name = name
		model:SetAttribute(WinterLayerRules.LAYER_ATTRIBUTE, wanted.layer)
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then
				local part = item :: BasePart
				part.Anchored = true
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
			end
		end
		model:PivotTo(wanted.pivot)
		model.Parent = layers
	end
end

-- Where a trip to `spot` ends for `player`: the feet's frame, or nil when there is nowhere to go.
local function arrival(player: Player, spot: string): CFrame?
	local slot = TownMapRules.slotOf(spot, SpaLayout.slotOf(player))
	if spot == TownMapRules.HOME then
		return if slot then SpaLayout.spawnSpot(slot) else nil
	end
	if slot then
		-- the forecourt just outside the plot's street side, facing the spa
		return SpaLayout.slotFrame(slot)
			* CFrame.new(0, 0, -TownMapRules.FRONT_STEP)
			* CFrame.Angles(0, math.pi, 0)
	end
	local frame = TownPropRules.spotFrame(
		spot,
		findSpot,
		LiveFlags.isOn(TownPropRules.LAYOUT_FLAG),
		LiveFlags.isOn(TownPropRules.ASIDE_FLAG),
		LiveFlags.isOn(TownPropRules.FRONT_FLAG),
		LiveFlags.isOn(TownPropRules.BACK_FLAG)
			and TownPropRules.stepsBack(spot, TownPropRules.stationAsset(spot, LiveFlags.isOn))
	)
	if frame == nil then
		return nil
	end
	-- a few studs toward the fountain (the spot's -Z), turned round to face the station
	local at = frame.Position + frame.LookVector * TownMapRules.STATION_GAP
	return CFrame.lookAt(at, Vector3.new(frame.Position.X, at.Y, frame.Position.Z))
end

local function onTravel(player: Player, rawSpot: unknown)
	local spot = TownMapRules.spot(rawSpot, SpaLayout.PLOT_COUNT)
	if spot == nil then
		return
	end
	-- (issue 2403) no trip to a station whose stand is not up
	if table.find(TownMapRules.STATIONS, spot) and not TownMapRules.shown(spot, LiveFlags.isOn) then
		return
	end
	local now = os.clock()
	local carrying = TownMapRules.carried(
		player:GetAttribute(CarryRules.ATTRIBUTE),
		LiveFlags.isOn(TownMapRules.DOOR_FLAG)
	)
	if
		not TownMapRules.allowed(
			LiveFlags.isOn(TownMapRules.FLAG),
			SpaLayout.ring(),
			carrying,
			lastTrip[player],
			now
		)
	then
		return
	end
	local character = player.Character
	local found = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if character == nil or found == nil then
		return
	end
	local humanoid = found :: Humanoid
	if humanoid.Health <= 0 then
		return
	end
	local target = arrival(player, spot)
	if target == nil then
		return
	end
	lastTrip[player] = now
	humanoid.Sit = false
	character:PivotTo(target + LIFT)
	Telemetry.event(
		player,
		"town_travel",
		1,
		{ if TownMapRules.slotOf(spot, nil) then "spa" else spot }
	)
end

function TownMapService.Init(_services: { [string]: any }) end

function TownMapService.Start()
	NetService.on(
		TownMapRules.REMOTE,
		{ perSecond = 1 / TownMapRules.COOLDOWN, burst = 1 },
		onTravel
	)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastTrip[player] = nil
	end)
	-- the town's folder is in Workspace once PlacedAttribute is set; each prop's switch can change any time
	local function redraw()
		task.defer(function()
			drawProps()
			dressProps()
		end)
	end
	-- (issue 2434) the winter layers follow the winter town (PlotService keeps the attribute in step)
	Workspace:GetAttributeChangedSignal(SpaLayout.WINTER_ON_ATTRIBUTE):Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.RING_ATTRIBUTE):Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownPropRules.LAYOUT_FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownPropRules.ASIDE_FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownPropRules.FRONT_FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownPropRules.BACK_FLAG)
		:Connect(redraw)
	for _, flag in { ChristmasRules.GONE_FLAG, ChristmasRules.CRATE_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(redraw) -- (bellsGone, issue 4744) the Event Booth goes
	end
	for _, prop in TownPropRules.PROPS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. prop.flag)
			:Connect(redraw)
		if prop.needs then
			ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. prop.needs)
				:Connect(redraw)
		end
		for _, flag in TownPropRules.swapFlags(prop) do
			ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
				:Connect(redraw)
		end
	end
	redraw()
end

return TownMapService
