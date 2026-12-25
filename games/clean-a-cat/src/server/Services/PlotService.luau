--!strict
-- PlotService: places the street of spa plots (Model-Agent's ReplicatedStorage.Assets.CleanACat_Area_SpaPlot,
-- SpaLayout.PLOT_COUNT copies side by side) in Workspace.SpaPlots and gives every player their own (#88): the
-- lowest free slot, in the Player attribute SpaLayout.SLOT_ATTRIBUTE, freed when they leave. Each plot has its own
-- SpawnLocation on its spawn spot (SpaLayout.spawnSpot: SpotSpawn facing the tub, or with `spawnView` on beside the
-- turned tub facing the street), and each player's Player.RespawnLocation is their plot's, so a character appears
-- in its own plot and is never carried over from plot 1 (#188). Behind the LiveFlags switch `spaPlot`: off, the street is
-- taken away and the spawn goes back to the placeholder room, so the world is exactly as before.
-- Clients and other services read the spots through Shared.SpaLayout; the ReplicatedStorage attribute
-- SpaLayout.PLACED_ATTRIBUTE says whether the street is placed, so they redraw when it changes.
-- With each plot come Model-Agent's fixed props on their spots (SpaLayout.PROPS, in the plot's Props folder):
-- queue mats, the stray box, the window cushions and the spa sign. What changes per player (cats, the chance board)
-- is drawn by the owner's client on top.
-- Under the plots goes Model-Agent's street (SpaLayout.STREET_ASSET, pivot at slot 1's pivot, unrotated). While it
-- is placed the placeholder floor PH_Floor is put away in ServerStorage, so the two grounds never fight; it comes
-- back with the room.
-- (switch townWinter, issue 2232) Inside the winter town's own dates (SpaLayout.WINTER_START to WINTER_FINISH, issue
-- 2331, not the Winter Bells dates) on the town ring, the snowy town circle with its lit tree lies over the town at
-- the ring's pivot and the fountain's bubbles stop (SpaLayout.WINTER_*; refreshWinter).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlotSlotRules = require(Shared:WaitForChild("PlotSlotRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local StandRules = require(Shared:WaitForChild("StandRules"))
local WaitWindowRules = require(Shared:WaitForChild("WaitWindowRules"))

-- (stashMore, issue 4354) the plots, streets and towns are kept in ServerStorage: look them up with its `find`
local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))

local SPAWN_NAME = "PH_Spawn" -- the spawn in default.project.json
local FLOOR_NAME = "PH_Floor" -- the placeholder floor in default.project.json
local ASSET_WAIT_SECONDS = 10
local WINTER_CHECK_SECONDS = 60 -- (issue 2331) how often the winter town looks at its dates
-- (issue 2629, Derek 2026-12-09: "random blank box in the side of the spa") the props of a feature, placed only while
-- its switch is on: the strays' box and their window cushions belong to `strays`, which pets replaced.
local PROP_FLAGS: { [string]: string } = {
	StrayBox = "strays",
	Cushion1 = "strays",
	Cushion2 = "strays",
	Cushion3 = "strays",
	Cushion4 = "strays",
}
local VIEW_FLAG = SpaLayout.VIEW_FLAG -- moves the spawn beside the turned tub (SpaLayout.spawnSpot, #169)

local PlotService = {}

local street: Folder? = nil
local roomSpawn: CFrame? = nil -- where PH_Spawn stood before the plot, to put it back
local plotSpawns: { [number]: SpawnLocation } = {} -- copies of PH_Spawn for slot 2 and up, in the street folder
local storedFloor: Instance? = nil -- PH_Floor while the street is placed
local owners: { [number]: Player? } = {}

local function spawnLocation(): BasePart?
	local spawn = Workspace:FindFirstChild(SPAWN_NAME)
	return if spawn and spawn:IsA("SpawnLocation") then spawn :: BasePart else nil
end

local function anchorAll(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			(descendant :: BasePart).Anchored = true
		end
	end
end

-- A spot on a plot not yet in Workspace: its Attachment, or the table's spot for that slot.
local function spotOn(plot: Model, name: string, slot: number): CFrame
	local attachment = plot:FindFirstChild(name, true)
	if attachment and attachment:IsA("Attachment") then
		return (attachment :: Attachment).WorldCFrame
	end
	local position, yaw = SpaLayout.place(name, true, slot)
	return CFrame.new(position or Vector3.zero) * CFrame.Angles(0, yaw, 0)
end

-- (switch waitWindow, issue 2535) A walk-in plot not yet in Workspace, made over for the waiting area under the
-- left front window: the window seat out, the wainscot strip in, the seats' and Suds's bed's Attachments moved.
local function waitWindow(plot: Model)
	for _, name in WaitWindowRules.REMOVE do
		for _, descendant in plot:GetDescendants() do
			if descendant.Name == name and descendant.Parent ~= nil then
				descendant:Destroy()
			end
		end
	end
	local pivot = plot:GetPivot()
	local fill = Instance.new("Model")
	fill.Name = WaitWindowRules.FILL_NAME
	for _, piece in WaitWindowRules.FILL do
		local part = Instance.new("Part")
		part.Name = `{WaitWindowRules.FILL_NAME}_{piece.name}`
		part.Size = piece.size
		part.CFrame = pivot * CFrame.new(piece.position)
		part.Color = piece.color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanTouch = false
		part.Parent = fill
	end
	fill.Parent = plot
	for name, spot in WaitWindowRules.SPOTS do
		local attachment = plot:FindFirstChild(name, true)
		if attachment and attachment:IsA("Attachment") then
			(attachment :: Attachment).WorldCFrame = WaitWindowRules.frame(pivot, spot)
		end
	end
end

-- One plot in slot `slot`, with its props, parented to `folder`.
local function placePlot(
	asset: Model,
	assets: Instance,
	slot: number,
	folder: Folder,
	wallCounter: Model?
)
	local plot = asset:Clone() :: Model
	plot.Name = `Plot{slot}`
	plot:SetAttribute("Slot", slot)
	-- With streaming on, every plot stays on every client, so the spots are always there to read.
	plot.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	plot:PivotTo(SpaLayout.slotFrame(slot))
	if wallCounter then
		-- (switch counterWall, issue 2579) the plot's own counter and its spots go, and the wall counter, built in
		-- the plot's frame with spots of its own, stands at the plot's pivot
		local own: { Instance } = {}
		for _, descendant in plot:GetDescendants() do
			if descendant:IsA("Attachment") then
				if CounterRules.plotOwnSpot(descendant.Name) then
					table.insert(own, descendant)
				end
			elseif descendant.Parent == plot and CounterRules.plotOwn(descendant.Name) then
				table.insert(own, descendant)
			end
		end
		for _, piece in own do
			piece:Destroy()
		end
		local counter = wallCounter:Clone() :: Model
		counter:PivotTo(plot:GetPivot())
		counter.Parent = plot
	end
	anchorAll(plot)
	local window = WaitWindowRules.on(SpaLayout.inside(), LiveFlags.isOn)
	if window then
		waitWindow(plot)
	end
	plot.Parent = folder
	-- The props, each on its spot. A missing prop asset is skipped; the spot stays empty.
	local props = Instance.new("Folder")
	props.Name = SpaLayout.PROPS_FOLDER
	for _, entry in SpaLayout.PROPS do
		if SpaLayout.big() and SpaLayout.BIG_SKIPS_PROPS[entry.name] then
			continue
		end
		if window and WaitWindowRules.SKIP_PROPS[entry.name] then
			continue -- (waitWindow) the window seat's cushions go with the seat
		end
		if SpaLayout.ring() and SpaLayout.RING_SKIPS_PROPS[entry.name] then
			continue
		end
		local flag = PROP_FLAGS[entry.name]
		if flag and not LiveFlags.isOn(flag) then
			continue -- (issue 2629) its feature is off: no empty box or cushions
		end
		local propAsset = assets:FindFirstChild(entry.asset)
		if propAsset and propAsset:IsA("Model") then
			local prop = (propAsset :: Model):Clone() :: Model
			prop.Name = entry.name
			prop:PivotTo(spotOn(plot, entry.spot, slot))
			anchorAll(prop)
			prop.Parent = props
		elseif slot == 1 then
			warn(`[PlotService] {entry.asset} is missing from ReplicatedStorage.Assets`)
		end
	end
	props.Parent = plot
end

local spawnSpot = SpaLayout.spawnSpot

-- Sets where the player respawns; nil goes back to Roblox's pick. The engine's type has no nil, though it takes one.
local function setRespawn(player: Player, spawn: SpawnLocation?)
	(player :: any).RespawnLocation = spawn
end

-- Slot `slot`'s spawn: PH_Spawn itself for slot 1, its copy for the others.
local function spawnFor(slot: number): SpawnLocation?
	if slot == 1 then
		local spawn = spawnLocation()
		return if spawn then spawn :: any else nil
	end
	return plotSpawns[slot]
end

-- Every plot gets a spawn whose top sits on the floor at its spawn spot, facing the same way, so the character and
-- the camera start there already turned right. Before #188 there was one spawn, in plot 1, and players in slot 2
-- and up were moved about 44 studs after spawning: the camera swung along the move and started sideways.
-- Then every player's RespawnLocation is set to their own plot's spawn (a Neutral spawn in Workspace).
local function placeSpawnLocation()
	local spawn = spawnLocation()
	local folder = street
	if spawn == nil or folder == nil then
		return
	end
	roomSpawn = roomSpawn or spawn.CFrame
	for slot = 1, SpaLayout.PLOT_COUNT do
		local target: BasePart? = spawnFor(slot)
		if target == nil then
			local copy = spawn:Clone() :: SpawnLocation
			copy.Name = `{SPAWN_NAME}{slot}`
			copy.Parent = folder
			plotSpawns[slot] = copy
			target = copy
		end
		local part = target :: BasePart
		part.CFrame = spawnSpot(slot) * CFrame.new(0, -spawn.Size.Y / 2, 0)
	end
	for _, player in Players:GetPlayers() do
		local slot = SpaLayout.slotOf(player)
		setRespawn(player, if slot then spawnFor(slot) else nil)
	end
end

-- Stands a character on `spot` (the base of its feet), facing the way the spot faces, R6 or R15 (StandRules).
-- Nothing when it already stands there, so the camera is left alone; one that sank or fell below the spot is moved.
-- False for a character with no humanoid or root yet.
local function standAt(character: Model, spot: CFrame): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or root == nil or not root:IsA("BasePart") then
		return false
	end
	local rootPart = root :: BasePart
	local body = humanoid :: Humanoid
	local height = StandRules.rootHeight(
		body.RigType == Enum.HumanoidRigType.R15,
		body.HipHeight,
		rootPart.Size.Y
	)
	local target = spot * CFrame.new(0, height, 0)
	local offset = rootPart.Position - target.Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude < 1 and math.abs(offset.Y) < 1 then
		return true
	end
	character:PivotTo(target)
	-- Drop any speed from the first spawn, so the move never carries a fall into the new spot.
	rootPart.AssemblyLinearVelocity = Vector3.zero
	return true
end

-- A plot spot a player stands on instead of the spawn until released (the opening's SpotOpening, #285).
local standSpot: { [Player]: string } = {}

-- Puts a character on its owner's spawn spot (or the spot it was told to stand on), standing, facing the way the
-- spot faces. A fallback, for a character that spawned before its plot's spawn existed; one already there is left
-- alone.
local function moveToPlot(player: Player, character: Model)
	local slot = SpaLayout.slotOf(player)
	if slot == nil or street == nil then
		return
	end
	local name = standSpot[player]
	standAt(character, if name then SpaLayout.slotSpot(name, slot) else spawnSpot(slot))
end

-- Stands the player on plot spot `name` of their own plot (the opening's SpotOpening, #285), now if the character
-- is there and on every spawn until release(). False when the street, the plot or the spot is missing.
function PlotService.standOn(player: Player, name: string): boolean
	if SpaLayout.plotSpot(name) == nil then
		return false
	end
	standSpot[player] = name
	local slot = SpaLayout.slotOf(player)
	local character = player.Character
	if slot == nil or street == nil or character == nil then
		return false
	end
	return standAt(character, SpaLayout.slotSpot(name, slot))
end

-- The player spawns on their plot's spawn again (the box was opened).
function PlotService.release(player: Player)
	standSpot[player] = nil
end

-- The fountain's bubble effects off (`off`) or back: every effect under the town's Fountain Attachment that was on.
local function setBubbles(town: Instance, off: boolean)
	local fountain = town:FindFirstChild(SpaLayout.FOUNTAIN_SPOT, true)
	if fountain == nil or not fountain:IsA("Attachment") then
		return
	end
	fountain:SetAttribute(SpaLayout.BUBBLES_OFF_ATTRIBUTE, off)
	for _, effect in fountain:GetDescendants() do
		if effect:IsA("ParticleEmitter") or effect:IsA("Beam") or effect:IsA("Trail") then
			local item: any = effect
			if off and item.Enabled then
				item:SetAttribute(SpaLayout.BUBBLES_OFF_ATTRIBUTE, true)
				item.Enabled = false
			elseif not off and item:GetAttribute(SpaLayout.BUBBLES_OFF_ATTRIBUTE) == true then
				item:SetAttribute(SpaLayout.BUBBLES_OFF_ATTRIBUTE, nil)
				item.Enabled = true
			end
		end
	end
end

-- (issue 3913) The town's pieces under the winter tree (SpaLayout.WINTER_COVERED), kept in ServerStorage while it stands.
local covered: Folder? = nil

local function dropCovered()
	if covered then
		covered:Destroy()
		covered = nil
	end
end

-- Takes the covered pieces out of `town` (`off`) or puts them back.
local function setCovered(town: Instance, off: boolean)
	if off then
		dropCovered()
		local holder = Instance.new("Folder")
		holder.Name = "TownUnderWinter"
		for _, ending in SpaLayout.WINTER_COVERED do
			local piece = town:FindFirstChild(SpaLayout.RING_ASSET .. ending)
			if piece then
				piece.Parent = holder
			end
		end
		holder.Parent = ServerStorage
		covered = holder
	elseif covered then
		for _, piece in covered:GetChildren() do
			piece.Parent = town
		end
		dropCovered()
	end
end

-- (switch townWinter, issue 2232) Lays the winter town over the ring or takes it away, as its dates (issue 2331) and
-- the switches say, and keeps Workspace's SpaLayout.WINTER_ON_ATTRIBUTE in step for client effects.
local function refreshWinter()
	local folder = street
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	if folder == nil or town == nil then
		Workspace:SetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE, false)
		return -- no ring placed: nothing to dress (a new street places nothing old)
	end
	local want = SpaLayout.winterOn(
		ReplicatedStorage:GetAttribute(SpaLayout.RING_ATTRIBUTE) == true,
		LiveFlags.isOn,
		ChristmasRules.now()
	)
	local layer: Instance? = folder:FindFirstChild(SpaLayout.WINTER_NAME)
	if want and layer == nil then
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		local asset = if assets then AssetStashService.find(SpaLayout.WINTER_ASSET) else nil
		if asset == nil or not asset:IsA("Model") then
			warn(
				`[PlotService] townWinter is on but {SpaLayout.WINTER_ASSET} is missing; the plain town stays`
			)
			Workspace:SetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE, false)
			return
		end
		local winter = (asset :: Model):Clone() :: Model
		winter.Name = SpaLayout.WINTER_NAME
		winter.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		winter:PivotTo(CFrame.new(SpaLayout.RING_CENTRE))
		anchorAll(winter)
		winter.Parent = folder
		setBubbles(town, true)
		setCovered(town, true)
	elseif not want and layer then
		layer:Destroy()
		setCovered(town, false)
		setBubbles(town, false)
	end
	Workspace:SetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE, want)
end

local function place()
	if street then
		return
	end
	local assets = ReplicatedStorage:WaitForChild("Assets", ASSET_WAIT_SECONDS)
	-- (switch bigSpa) the big spa when it is on and both its plot and street are in the game, else the small one
	local bigPlot = if assets then AssetStashService.find(SpaLayout.BIG_ASSET) else nil
	local bigStreet = if assets then AssetStashService.find(SpaLayout.BIG_STREET_ASSET) else nil
	local useBig = LiveFlags.isOn(SpaLayout.BIG_FLAG)
		and bigPlot ~= nil
		and bigPlot:IsA("Model")
		and bigStreet ~= nil
		and bigStreet:IsA("Model")
	if LiveFlags.isOn(SpaLayout.BIG_FLAG) and not useBig then
		warn(
			`[PlotService] bigSpa is on but {SpaLayout.BIG_ASSET} or {SpaLayout.BIG_STREET_ASSET} is missing; placing the small spa`
		)
	end
	-- (switch wideStreet, issue 887) the big spa's plots further apart, on the longer street, when it is in the game
	local wideStreet = if assets and useBig
		then AssetStashService.find(SpaLayout.WIDE_STREET_ASSET)
		else nil
	local useWide = useBig
		and LiveFlags.isOn(SpaLayout.WIDE_FLAG)
		and wideStreet ~= nil
		and wideStreet:IsA("Model")
	if useBig and LiveFlags.isOn(SpaLayout.WIDE_FLAG) and not useWide then
		warn(
			`[PlotService] wideStreet is on but {SpaLayout.WIDE_STREET_ASSET} is missing; placing the big street`
		)
	end
	-- (switch spaInside, issue 1890) the walk-in room on the deeper street, when it is on, the big spa is placed and
	-- both its models are in the game. It is a big plot in every other way, so BIG_ATTRIBUTE stays true with it.
	local insidePlot = if assets and useBig
		then AssetStashService.find(SpaLayout.INSIDE_ASSET)
		else nil
	local insideStreet = if assets and useBig
		then AssetStashService.find(SpaLayout.INSIDE_STREET_ASSET)
		else nil
	local useInside = useBig
		and LiveFlags.isOn(SpaLayout.INSIDE_FLAG)
		and insidePlot ~= nil
		and insidePlot:IsA("Model")
		and insideStreet ~= nil
		and insideStreet:IsA("Model")
	if useBig and LiveFlags.isOn(SpaLayout.INSIDE_FLAG) and not useInside then
		warn(
			`[PlotService] spaInside is on but {SpaLayout.INSIDE_ASSET} or {SpaLayout.INSIDE_STREET_ASSET} is missing; placing the big spa`
		)
	end
	local asset = if assets
		then AssetStashService.find(
			if useInside
				then SpaLayout.INSIDE_ASSET
				elseif useBig then SpaLayout.BIG_ASSET
				else SpaLayout.ASSET
		)
		else nil
	if asset == nil or not asset:IsA("Model") or street or not LiveFlags.isOn(SpaLayout.FLAG) then
		if asset == nil then
			warn(
				`[PlotService] {SpaLayout.ASSET} is missing from ReplicatedStorage.Assets; staying in the room`
			)
		end
		return
	end
	-- (switch townRing, issue 2047) the town ring instead of the street, when it is on and its town is in the game
	local town = if assets then AssetStashService.find(SpaLayout.RING_ASSET) else nil
	local useRing = LiveFlags.isOn(SpaLayout.RING_FLAG) and town ~= nil and town:IsA("Model")
	if LiveFlags.isOn(SpaLayout.RING_FLAG) and not useRing then
		warn(
			`[PlotService] townRing is on but {SpaLayout.RING_ASSET} is missing; placing the street`
		)
	end
	if not useRing then
		-- (stashMore) every client stands the street's far backdrop: in Assets before PLACED_ATTRIBUTE says so
		AssetStashService.need(SpaLayout.INSIDE_BACKDROP_ASSET)
	end
	-- said before anything is placed, so every spot and pivot below (and on every client) follows the same street
	ReplicatedStorage:SetAttribute(SpaLayout.RING_ATTRIBUTE, useRing)
	ReplicatedStorage:SetAttribute(SpaLayout.BIG_ATTRIBUTE, useBig)
	ReplicatedStorage:SetAttribute(SpaLayout.WIDE_ATTRIBUTE, useWide or useInside)
	ReplicatedStorage:SetAttribute(SpaLayout.INSIDE_ATTRIBUTE, useInside)
	-- (switch counterWall, issue 2579) the walk-in room's counter against the side wall, when its model is in the game
	local wallAsset = if useInside and LiveFlags.isOn(SpaLayout.COUNTER_WALL_FLAG)
		then AssetStashService.find(SpaLayout.COUNTER_WALL_ASSET)
		else nil
	local wallCounter: Model? = if wallAsset and wallAsset:IsA("Model")
		then wallAsset :: Model
		else nil
	if useInside and LiveFlags.isOn(SpaLayout.COUNTER_WALL_FLAG) and wallCounter == nil then
		warn(
			`[PlotService] counterWall is on but {SpaLayout.COUNTER_WALL_ASSET} is missing; keeping the plot's counter`
		)
	end
	ReplicatedStorage:SetAttribute(SpaLayout.COUNTER_WALL_ATTRIBUTE, wallCounter ~= nil)
	local folder = Instance.new("Folder")
	folder.Name = SpaLayout.PLOTS_FOLDER
	local streetAsset = if useRing
		then town
		else AssetStashService.find(
			if useInside
				then SpaLayout.INSIDE_STREET_ASSET
				elseif useWide then SpaLayout.WIDE_STREET_ASSET
				elseif useBig then SpaLayout.BIG_STREET_ASSET
				else SpaLayout.STREET_ASSET
		)
	if streetAsset and streetAsset:IsA("Model") then
		local streetModel = (streetAsset :: Model):Clone() :: Model
		streetModel.Name = if useRing then SpaLayout.RING_NAME else "Street"
		streetModel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		streetModel:PivotTo(
			if useRing
				then CFrame.new(SpaLayout.RING_CENTRE)
				else CFrame.new(SpaLayout.slotPivot(1))
		)
		anchorAll(streetModel)
		streetModel.Parent = folder
		local floor = Workspace:FindFirstChild(FLOOR_NAME)
		if floor then
			storedFloor = floor
			floor.Parent = ServerStorage
		end
	else
		warn(`[PlotService] {SpaLayout.STREET_ASSET} is missing from ReplicatedStorage.Assets`)
	end
	for slot = 1, SpaLayout.PLOT_COUNT do
		placePlot(asset :: Model, assets :: Instance, slot, folder, wallCounter)
	end
	folder.Parent = Workspace
	street = folder
	ReplicatedStorage:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, true)
	placeSpawnLocation()
	refreshWinter()
end

local function remove()
	ReplicatedStorage:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, false)
	ReplicatedStorage:SetAttribute(SpaLayout.RING_ATTRIBUTE, false)
	ReplicatedStorage:SetAttribute(SpaLayout.BIG_ATTRIBUTE, false)
	ReplicatedStorage:SetAttribute(SpaLayout.WIDE_ATTRIBUTE, false)
	ReplicatedStorage:SetAttribute(SpaLayout.INSIDE_ATTRIBUTE, false)
	ReplicatedStorage:SetAttribute(SpaLayout.COUNTER_WALL_ATTRIBUTE, false)
	local folder = street
	street = nil
	if folder then
		folder:Destroy()
	end
	dropCovered()
	Workspace:SetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE, false) -- the winter town went with the street
	local floor = storedFloor
	storedFloor = nil
	if floor then
		floor.Parent = Workspace
	end
	table.clear(plotSpawns) -- destroyed with the street folder
	for _, player in Players:GetPlayers() do
		setRespawn(player, nil)
	end
	local spawn = spawnLocation()
	if spawn and roomSpawn then
		spawn.CFrame = roomSpawn :: CFrame
	end
end

local function refresh()
	-- the first read sets each switch's attribute one by one: placing on the spa switch's own change could read
	-- bigSpa before it is set and place the small spa for good (#871); Start places once the read is done
	if not LiveFlags.read() then
		return
	end
	if LiveFlags.isOn(SpaLayout.FLAG) then
		place()
	else
		remove()
	end
end

local function isHere(player: Player): boolean
	return player.Parent == Players
end

-- Gives the player their own plot: the lowest free slot (PlotSlotRules.claim, issue 2300), never one another player
-- holds. The server size is PLOT_COUNT, so a full street should not happen; if it does (a leaver not yet released),
-- the joiner waits a moment for a free plot and is then sent off with a plain message, never given a shared spa.
local function assign(player: Player)
	local deadline = os.clock() + PlotSlotRules.FULL_WAIT_SECONDS
	while isHere(player) do
		-- claim and the write below never yield, so no release or other claim can come between them
		local slot = PlotSlotRules.claim(owners, player, SpaLayout.PLOT_COUNT, isHere)
		if slot ~= nil then
			player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, slot)
			if street then
				setRespawn(player, spawnFor(slot))
			end
			local character = player.Character
			if character then -- spawned before the slot was given (it waited for a free plot): bring them over
				task.defer(moveToPlot, player, character)
			end
			return
		end
		if os.clock() >= deadline then
			warn(
				`[PlotService] all {SpaLayout.PLOT_COUNT} plots are taken; sent a joiner off (server size is above the plot count)`
			)
			player:Kick(PlotSlotRules.FULL_TEXT)
			return
		end
		task.wait(1)
	end
end

local function release(player: Player)
	standSpot[player] = nil
	PlotSlotRules.release(owners, player)
end

local function onPlayer(player: Player)
	-- Whatever sets the slot (assign, or a test that changes it by hand), the next spawn is in that plot.
	player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(function()
		local slot = SpaLayout.slotOf(player)
		if street then
			setRespawn(player, if slot then spawnFor(slot) else nil)
		end
	end)
	player.CharacterAdded:Connect(function(character: Model)
		character:WaitForChild("HumanoidRootPart", 5)
		task.defer(moveToPlot, player, character)
	end)
	-- after the hooks above; it may wait on a full street, so it runs on its own (a free plot is given at once)
	task.spawn(assign, player)
	local character = player.Character
	if character then
		task.defer(moveToPlot, player, character)
	end
end

function PlotService.Init(_services: { [string]: any })
	ReplicatedStorage:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, false)
end

function PlotService.Start()
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.FLAG)
		:Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. VIEW_FLAG)
		:Connect(placeSpawnLocation)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.SIDE_FLAG)
		:Connect(placeSpawnLocation)
	-- (townWinter, issue 2232) the winter town follows its switches and (issue 2331) its own dates on the event clock:
	-- a look once a minute catches the start and the end, and the dev test clock's shift redraws it at once
	Workspace:GetAttributeChangedSignal(ChristmasRules.SHIFT_ATTRIBUTE):Connect(refreshWinter)
	for _, flag in { SpaLayout.WINTER_FLAG, SpaLayout.RING_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshWinter)
	end
	task.spawn(function()
		while true do
			task.wait(WINTER_CHECK_SECONDS)
			refreshWinter()
		end
	end)
	-- the street's size (bigSpa) is chosen once, when it is placed: wait for the switches' first read, or a server
	-- that placed before it would keep the small spa all its life while the counter line is on (#871)
	task.spawn(function()
		LiveFlags.waitForRead()
		refresh()
	end)
	-- a first read that ends after that wait places it then (place does nothing a second time; Review-QA on #898)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.READ_ATTRIBUTE):Connect(refresh)
end

return PlotService
