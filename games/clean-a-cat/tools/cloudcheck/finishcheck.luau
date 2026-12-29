--!nocheck
--[[
	finishcheck.luau (issue 4142), run by finishcheck.mjs after the UI gate's setup with dev's switches.
	Derek, 2026-12-23, with a picture of his wash tub and nothing else on screen: "the first build tub upgrade shows
	nothing dropping in or highlighting when landing and no builder hitting animation to finish".

	The scene check (scenecheck) judges only the camera spot of a finish scene, and the builder check only who is
	seen. Nothing played a finish from the server's BuildFinished to the last frame, so a finish that never started
	went unseen: on a new save the scene waited for the tutorial's end mark (2:45 of play) and the first build, the
	Second Tub at 15 seconds, ended with nothing.

	This plays the first build as the server does (the build runs, its time is up and it waits for its tap, the tap:
	BuildFinished, the spa drawn again, the Builds list) with the game's own BuildScene, BuilderRounds, BuilderPuff
	and Effects, the player's own wash tub standing, and watches every frame:
	  first    a new save, no tutorial mark: the camera scene plays, a builder hammers, the tub's copy drops in piece
	           by piece with dust, the landed pieces light up, the pill shows; after it the real tub is seen again
	           as before, its particles run, the camera is the player's and the next scene may play
	  later    the same with the tutorial mark
	  calm     no camera to take (another scene has it): no camera scene, but the tub glows and the pill shows
	  skip     a tap part way: the real tub is seen again at once
	  button   (sceneSkipButton, issue 4737) only the Skip button ends a scene; taps, clicks and A elsewhere play on
	  finale   (questFinale, issue 4761) the Main Quest's final scene waits for a calm moment, plays once and gives the
	           camera, walking and the HUD back however it ends (--only finale)
	With buildInstant on (issue 4733; Derek, 2026-12-27: "just make it show the build finish scene right away after
	buying a build") nothing runs or waits: each build is heard as finished the moment it is bought, no builder and no
	part of a building area may be seen in any frame, the tub looks have their scene too, and
	  row      three builds bought in a row play one after another, each held back until its own scene, and the camera
	           comes back; one bought while its piece is still on its way from the server plays once it is here; more
	           than fit in the row just stand
	  before   a save's build that runs from before the switch draws no builder and no building area
	Fails on any miss, and on an error raised in the scene's code.
]]
local _h, UIShim, log, ONLY = ...
log = log or function() end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local need = function(path: string): any
	return UIShim.require(path)
end
local SpaLayout = need("ReplicatedStorage.Shared.SpaLayout")
local LiveFlags = need("ReplicatedStorage.Shared.LiveFlags")
local Remotes = need("ReplicatedStorage.Shared.Remotes")
local EFFECTS = "StarterPlayer.StarterPlayerScripts.Client.Effects."
local BuilderRounds = need(EFFECTS .. "BuilderRounds")
local BuilderPuff = need(EFFECTS .. "BuilderPuff")

local FRAME = 1 / 20
local GONE = 0.98 -- a part this see-through or more is not seen
local NAME = BuilderRounds.NAME
local STATION_BUILD = "SecondTub" -- a station slot build with a spot of its own (SpaLayout.STATIONS)
local ROOM_BUILD = "CatHotel" -- a room slot build

local lines: { string } = {}
local function out(s: string)
	table.insert(lines, s)
	OUT = table.concat(lines, "\n") -- so a run that stops part way still shows how far it got
end
local function check(key: string, ok: boolean, what: string)
	out(`CHECK {key}`)
	if not ok then
		out(`FAIL {key} {what}`)
	end
end

-- the street and the plots, placed by the server's own code (as scenecheck.luau)
ReplicatedStorage:SetAttribute(LiveFlags.READ_ATTRIBUTE, true)
local SERVICES = "ServerScriptService.Server.Services."
local services: { [string]: any } = {}
for _, name in { "PlotService", "AssetStashService", "StationService" } do
	services[name] = need(SERVICES .. name)
end
for _, name in { "PlotService", "AssetStashService", "StationService" } do
	local service = services[name]
	if service.Init then
		service.Init(services)
	end
end
for _, name in { "PlotService", "AssetStashService", "StationService" } do
	local service = services[name]
	if service.Start then
		task.spawn(function()
			local ok, why = pcall(service.Start)
			if not ok then
				out(`NOTE {name}.Start: {why}`)
			end
		end)
	end
end
UIShim.advance(2)
assert(
	ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true,
	"PlotService placed no street"
)
log("street placed")
local slot = SpaLayout.slotOf(player)
assert(slot, "the player has no plot slot")
local plot = SpaLayout.plotModel(slot)
assert(plot, "the player's plot is not in Workspace")
-- only this plot is kept: every ray of the fake Roblox walks the whole Workspace
do
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	for _, child in folder:GetChildren() do
		if child ~= plot and child:IsA("Model") and string.match(child.Name, "^Plot%d+$") then
			child:Destroy()
		end
	end
end
local StationService = services.StationService
local middle = plot:GetPivot().Position
local camera = Workspace.CurrentCamera
local NEAR = CFrame.new(middle + Vector3.new(0, 12, -20), middle)
local FAR = CFrame.new(middle + Vector3.new(BuilderRounds.RANGE + 300, 12, 0), middle)
camera.CFrame = NEAR

-- every remote, as the server's NetService makes them, so the effects do not wait forever for one
do
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
	end
	for _, list in { Remotes.ClientToServer, Remotes.ServerToClient } do
		for _, name in list do
			if folder:FindFirstChild(name) == nil then
				local remote = Instance.new("RemoteEvent")
				remote.Name = name
				remote.Parent = folder
			end
		end
	end
end

-- the game's own builder effects, started as EffectsController starts them
BuilderPuff.start(function(): boolean
	return LiveFlags.isOn(BuilderPuff.FLAG)
end)
local AT_ONCE = need("ReplicatedStorage.Shared.BuildRules").allNow(LiveFlags.isOn) -- (buildInstant)
BuilderRounds.start(function(): boolean
	return LiveFlags.isOn(BuilderRounds.FLAG) and not AT_ONCE
end)
out(
	`NOTE plot {plot.Name} inside={SpaLayout.inside()} rounds={LiveFlags.isOn(BuilderRounds.FLAG)} away={LiveFlags.isOn(
		BuilderPuff.FLAG
	)} one={LiveFlags.isOn(BuilderRounds.ONE_FLAG)} human={LiveFlags.isOn(SpaLayout.BUILDER_FLAG)}`
)

------------------------------------------------------------------------------------------------------------------
-- playing the server

local buildsRemote = Remotes.event("Builds")
local endsAt = os.time() + 3600
local function buildsOf(ids: { string }): { [string]: any }
	local BuildRules = need("ReplicatedStorage.Shared.BuildRules")
	local builds = {}
	for _, id in ids do
		builds[BuildRules.ITEMS[id].slot] = { item = id, endsAt = endsAt }
	end
	return builds
end
local function send(ids: { string })
	UIShim.fire(buildsRemote.OnClientEvent, buildsOf(ids), {}, os.time(), {}, {})
end
local function stations(): Instance?
	return plot:FindFirstChild(SpaLayout.STATIONS_FOLDER)
end
local function real(): Model?
	local folder = stations()
	local found = folder and folder:FindFirstChild(NAME)
	return if found and found:IsA("Model") then found else nil
end
-- The spa drawn again as the server does on every change: a new stations folder, a new builder while a build runs.
-- Roblox fires DescendantAdded for everything in a folder that is parented in, the fake Roblox only for the folder,
-- so the builder's own is fired here: it is what BuilderRounds listens to.
local function draw(ids: { string })
	StationService.drawSlot(slot, {}, buildsOf(ids))
	local model = real()
	if model then
		UIShim.fire(Workspace.DescendantAdded, model)
	end
end
-- The same, but the builder's Model is here a frame before what is in him, as a redraw can arrive on a device.
local function drawLate(ids: { string })
	StationService.drawSlot(slot, {}, buildsOf(ids))
	local model = real()
	assert(model, "the server drew no builder for a running build")
	local inside = model:GetChildren()
	for _, child in inside do
		child.Parent = nil
	end
	UIShim.fire(Workspace.DescendantAdded, model)
	UIShim.advance(FRAME)
	for _, child in inside do
		child.Parent = model
	end
end

------------------------------------------------------------------------------------------------------------------
-- what a player sees

local function seen(model: Instance): boolean
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < GONE and d.LocalTransparencyModifier < GONE then
			return true
		end
	end
	return false
end
local function partsIn(model: Instance): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end
-- Every builder a player can see now, and where each stands (the plot's own, or a copy in an effect's folder).
local function count(): (number, string)
	local n = 0
	local where: { string } = {}
	for _, d in Workspace:GetDescendants() do
		if d.Name == NAME and d:IsA("Model") and seen(d) then
			n += 1
			table.insert(
				where,
				if d:IsDescendantOf(plot) then "the real one" else `a copy in {d.Parent.Name}`
			)
		end
	end
	table.sort(where)
	return n, table.concat(where, " + ")
end
-- (buildInstant) How many parts of a builder, his toolbox or a building area a player can see now.
local TOOLBOX = "Toolbox"
local function siteSeen(): number
	local n = 0
	local function add(root: Instance)
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < GONE and d.LocalTransparencyModifier < GONE then
				n += 1
			end
		end
	end
	local rounds = Workspace:FindFirstChild(BuilderRounds.FOLDER_NAME)
	if rounds then
		add(rounds)
	end
	for _, d in Workspace:GetDescendants() do
		if (d.Name == NAME or d.Name == TOOLBOX) and d:IsA("Model") and not (rounds and d:IsDescendantOf(rounds)) then
			add(d)
		end
	end
	local folder = plot:FindFirstChild(SpaLayout.STATIONS_FOLDER)
	for _, d in if folder then folder:GetDescendants() else {} do
		if
			d:IsA("BasePart")
			and (string.find(d.Name, "BackDoorLocked_Decor$") or string.find(d.Name, "BackDoorBuilding"))
			and d.Transparency < GONE
		then
			n += 1
		end
	end
	return n
end
local one = { STATION_BUILD }
local BuildScene = need(EFFECTS .. "BuildScene")
local BuildMoment = need(EFFECTS .. "BuildMoment")
local Effects = need(EFFECTS:sub(1, -2))
Effects.start()
BuildScene.start(nil)

-- the player's own wash tub, as scenecheck.luau stands it
do
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = assets and assets:FindFirstChild(BuildScene.TUB_NAME)
	if asset == nil then
		asset = services.AssetStashService.find(BuildScene.TUB_NAME)
	end
	assert(asset and asset:IsA("Model"), "the wash tub's model is not in the assets")
	local visit = Instance.new("Folder")
	visit.Name = BuildScene.VISIT_FOLDER
	local tub = asset:Clone()
	tub.Name = BuildScene.TUB_NAME
	tub:PivotTo(SpaLayout.slotTubSpot(slot))
	for _, d in tub:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("Model") and (string.match(d.Name, "_Water$") or string.match(d.Name, "_Foam$")) then
			for _, part in d:GetDescendants() do
				if part:IsA("BasePart") then
					part.CanQuery = false
				end
			end
		end
	end
	tub.Parent = visit
	visit.Parent = Workspace
end


local finished = Remotes.event("BuildFinished")
local function sendState(running: { string }, built: { string }, ready: { string })
	UIShim.fire(buildsRemote.OnClientEvent, buildsOf(running), built, os.time(), {}, ready)
end
local tubSpot = SpaLayout.slotTubSpot(slot).Position
local ownTub: Model = Workspace:FindFirstChild(BuildScene.VISIT_FOLDER):FindFirstChild(BuildScene.TUB_NAME)
-- a particle emitter and one piece hidden on this device, as ScrubController's tub has (the pieces of looks not worn)
local bubbles = Instance.new("ParticleEmitter")
bubbles.Name = "Bubbles"
bubbles.Enabled = true
local hiddenPiece: BasePart? = nil
local tubParts: { BasePart } = {}
for _, d in ownTub:GetDescendants() do
	if d:IsA("BasePart") then
		table.insert(tubParts, d)
	end
end
assert(#tubParts >= 3, "the wash tub has too few parts to judge")
bubbles.Parent = tubParts[1]
hiddenPiece = tubParts[#tubParts]
hiddenPiece.LocalTransparencyModifier = 1
local function tubAsBefore(): string?
	for _, p in tubParts do
		local want = if p == hiddenPiece then 1 else 0
		if p.LocalTransparencyModifier ~= want then
			return `{p.Name} is left at LocalTransparencyModifier {p.LocalTransparencyModifier}, {want} before`
		end
	end
	if bubbles.Enabled ~= true then
		return "the tub's particles were left off"
	end
	return nil
end
local function emits(): number
	return Workspace:ShimEmits()
end


------------------------------------------------------------------------------------------------------------------
-- every build (issue 4159): the spa as the server and CatalogueService draw it, as scenecheck.luau does

local BuildRules = need("ReplicatedStorage.Shared.BuildRules")
local BuildLineRules = need("ReplicatedStorage.Shared.BuildLineRules")
local CatalogueRules = need("ReplicatedStorage.Shared.CatalogueRules")
local SpaTierRules = need("ReplicatedStorage.Shared.SpaTierRules")
local WaitWindowRules = need("ReplicatedStorage.Shared.WaitWindowRules")
local AssetStashService = services.AssetStashService
local isOn = function(key: string): boolean
	return LiveFlags.isOn(key)
end
local function drawSpa(stations: { [string]: boolean }, running: { string })
	StationService.drawSlot(slot, stations, buildsOf(running))
	local builder = real()
	if builder then
		UIShim.fire(Workspace.DescendantAdded, builder)
	end
	local old = plot:FindFirstChild(CatalogueRules.FOLDER)
	if old then
		old:Destroy()
	end
	if not isOn(CatalogueRules.FLAG) then
		return
	end
	local tidy = isOn(SpaLayout.TIDY_FLAG)
	local park = isOn(BuildLineRules.PARK_FLAG)
	local plain = isOn(CatalogueRules.PLAIN_FLAG) or isOn(CatalogueRules.LOOKS_FLAG)
	local want = CatalogueRules.placements(stations, function(id: string): boolean
		return BuildRules.shown(id, isOn)
	end, function(station: string): boolean
		return not SpaLayout.tidyHides(station, tidy)
	end, function(id: string): boolean
		return BuildLineRules.hidden(id, park) or CatalogueRules.plainHides(id, plain)
	end, SpaLayout.counterWall())
	if
		WaitWindowRules.on(SpaLayout.inside(), isOn)
		and isOn(WaitWindowRules.SEATS_FLAG)
		and BuildRules.shown(`{WaitWindowRules.SEATS_PREFIX}1`, isOn)
	then
		want = WaitWindowRules.withSeats(want, 0)
	end
	local folder = Instance.new("Folder")
	folder.Name = CatalogueRules.FOLDER
	for _, entry in want do
		local spot = plot:FindFirstChild(entry.spot, true)
		local at: CFrame? = nil
		if spot ~= nil and spot:IsA("Attachment") then
			at = if not entry.tub
				then spot.WorldCFrame
				elseif entry.spot == "SpotTub" then SpaLayout.slotTubSpot(slot)
				else SpaLayout.slotSpot(entry.spot, slot)
		elseif SpaLayout.plotSpot(entry.spot) ~= nil then
			at = SpaLayout.slotSpot(entry.spot, slot)
		end
		local asset =
			AssetStashService.find(CatalogueRules.modelFor(entry.model, SpaLayout.inside()))
		if at and asset and asset:IsA("Model") then
			local model = asset:Clone()
			model.Name = entry.key
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = true
					part.CanCollide = false
					part.CanTouch = false
					part.CanQuery = false
				end
			end
			model:PivotTo(at)
			model.Parent = folder
		end
	end
	folder.Parent = plot
	-- Roblox fires DescendantAdded for everything in a folder that is parented in, the fake Roblox only for the
	-- folder: the finish scene's watch for the server's own model of the build listens to it
	for _, name in { SpaLayout.STATIONS_FOLDER, CatalogueRules.FOLDER } do
		local drawn = plot:FindFirstChild(name)
		if drawn then
			for _, child in drawn:GetChildren() do
				UIShim.fire(plot.DescendantAdded, child)
			end
		end
	end
end

local function needsOf(id: string, into: { [string]: boolean })
	local item = BuildRules.item(id, isOn) or BuildRules.ITEMS[id]
	if item == nil then
		return
	end
	local function add(other: string?)
		if other and not into[other] and BuildRules.shown(other, isOn) then
			into[other] = true
			needsOf(other, into)
		end
	end
	add(item.requires)
	for _, other in item.needs or {} do
		add(other)
	end
	if isOn(BuildLineRules.FLAG) then
		for _, line in BuildLineRules.LINES do
			local at = table.find(line.ids, id)
			if at then
				for i = 1, at - 1 do
					add(line.ids[i])
				end
				add(line.opens)
			end
		end
	end
end

-- Why a build with no model plays no finish scene, for the few that need none.
local function noSceneWhy(id: string): string?
	if BuildRules.instant(id, isOn) and not AT_ONCE then
		return "built at once on purchase, the new tub's own reveal is Effects/LaunchFx"
	end
	if
		CatalogueRules.LOOK_ONLY[id]
		and (isOn(CatalogueRules.LOOKS_FLAG) or isOn(CatalogueRules.PLAIN_FLAG))
		and not BuildScene.arrivesLate(id)
	then
		return "a wall look the player picks in Looks, nothing in the spa changes when it finishes"
	end
	return nil
end
-- (buildScene) BuildService brings a running or ready catalogue build's pieces out of the stash (needPiece)
local function needPiece(id: string)
	for _, places in { CatalogueRules.PLACES, CatalogueRules.WALL_PLACES } do
		local place = places[id]
		if place then
			AssetStashService.need(place.model)
			AssetStashService.need(CatalogueRules.modelFor(place.model, true))
		end
	end
end


type Seen = {
	camera: number,
	hammer: number,
	fell: number,
	lit: number,
	glow: number,
	pill: number,
	veiled: number,
	bursts: number,
	hiddenFell: boolean,
	travel: number, -- the shortest way any piece came in from, in studs (0: it popped in on its spot)
	order: number, -- how often a piece came in further back along the build than one of its layer before it
	swap: number, -- studs between the copy's box and the server's own model as the scene ends
	site: number, -- (buildInstant) most parts of a builder or a building area in sight
	ghost: number, -- (issue 4210) most parts of a ready build's blue copy in sight, waiting or in its scene
}
-- Plays the first build up to its tap, taps, and watches `seconds` frame by frame. `skipAt`: seconds in at which the
-- player's camera is taken away from the scene (what a skip or a wash does: the scene must end and tidy up).
local function play(
	key: string,
	mark: boolean,
	seconds: number,
	before: (() -> ())?,
	buildId: string?,
	built: { [string]: boolean }?
): Seen
	local id = buildId or STATION_BUILD
	local stood = built or {}
	local running = { id }
	local builtList: { string } = {}
	for other in stood do
		table.insert(builtList, other)
	end
	player:SetAttribute("TutorialDone", if mark then true else nil)
	camera.CameraType = Enum.CameraType.Custom
	camera.CFrame = CFrame.new(tubSpot + Vector3.new(6, 9, -14), tubSpot)
	if AT_ONCE then
		drawSpa(stood, {})
		sendState({}, builtList, {})
		UIShim.advance(0.5)
	else
		drawSpa(stood, running)
		sendState(running, builtList, {})
		UIShim.advance(if buildId then 1.5 else 3)
		drawSpa(stood, running) -- time up: it waits for its tap, the builder puts the hammer down
		sendState({}, builtList, running)
		UIShim.advance(if buildId then 1.6 else 2)
	end
	if before then
		before()
	end
	local burstsWas = emits()
	-- (issue 4210; Derek: "the finished building blue outline z fights with other models and looks buggy maybe just
	-- leage it out") the blue copy of a ready build: how many of its parts are in sight
	local function ghostSeen(): number
		local count = 0
		local folder = Workspace:FindFirstChild(BuildScene.FOLDER)
		for _, holder in if folder then folder:GetChildren() else {} do
			if string.sub(holder.Name, 1, 6) == "Ghost_" then
				for _, d in holder:GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < GONE then
						count += 1
					end
				end
			end
		end
		return count
	end
	local ghostWas = ghostSeen()
	-- the tap, in the server's order (BuildService.finishFor): the moment, the spa drawn again, the Builds list
	UIShim.fire(finished.OnClientEvent, id)
	local now = table.clone(stood)
	now[id] = true
	drawSpa(now, {})
	table.insert(builtList, id)
	sendState({}, builtList, {})
	local seenNow: Seen = {
		camera = 0,
		hammer = 0,
		fell = 0,
		lit = 0,
		glow = 0,
		pill = 0,
		veiled = 0,
		bursts = 0,
		hiddenFell = false,
		travel = math.huge,
		order = 0,
		swap = 0,
		ghost = ghostWas,
		site = 0,
	}
	-- a tub look: the server's word and ScrubController's new tub arrive a moment after the buy
	local TubLookRules = need("ReplicatedStorage.Shared.TubLookRules")
	local look: number? = if AT_ONCE then table.find(TubLookRules.IDS, id) else nil
	local cameFrom: { [Instance]: Vector3 } = {}
	local endsAt: { [Instance]: Vector3 } = {}
	local sizes: { [Instance]: Vector3 } = {}
	local came: { Instance } = {}
	local cameAt: { [Instance]: number } = {}
	local lastY: { [Instance]: number } = {}
	local t = 0
	while t < seconds do
		UIShim.advance(FRAME)
		t += FRAME
		if camera.CameraType == Enum.CameraType.Scriptable then
			seenNow.camera += 1
		end
		seenNow.ghost = math.max(seenNow.ghost, ghostSeen())
		if AT_ONCE then
			seenNow.site = math.max(seenNow.site, siteSeen())
		end
		if look and t >= 0.4 then
			player:SetAttribute(TubLookRules.ATTRIBUTE, TubLookRules.LOOKS[look])
			ownTub:SetAttribute(
				TubLookRules.MODEL_ATTRIBUTE,
				TubLookRules.asset(TubLookRules.LOOKS[look], function(name: string): boolean
					return ReplicatedStorage.Assets:FindFirstChild(name) ~= nil
				end)
			)
			look = nil
		end
		if tubParts[1].LocalTransparencyModifier >= GONE then
			seenNow.veiled += 1
		end
		local fellNow = false
		for _, d in Workspace:GetDescendants() do
			if d.Name == NAME and d:IsA("Model") then
				if seen(d) and not d:IsDescendantOf(plot) and d:GetAttribute("Building") == true then
					seenNow.hammer += 1
				end
			elseif d:IsA("Highlight") then
				if d.Parent and d.Parent.Name == "Landed" then
					if d.FillTransparency < 0.99 or d.OutlineTransparency < 0.99 then
						seenNow.lit += 1
					end
				else
					seenNow.glow += 1 -- Effects.glow: its fade is a tween, which this world plays to its end at once
				end
			elseif d:IsA("BillboardGui") and string.find(d.Name, "Gain") then
				seenNow.pill += 1
			elseif d:IsA("BasePart") and d:IsDescendantOf(ownTub) == false then
				local scene = d:FindFirstAncestor(`Scene_{id}`)
				if scene and d.LocalTransparencyModifier < GONE and not d:FindFirstAncestor(NAME) then
					local was = lastY[d]
					if was and d.Position.Y < was - 0.01 then
						fellNow = true
						if hiddenPiece and d.Name == hiddenPiece.Name and d.Size == hiddenPiece.Size then
							seenNow.hiddenFell = true
						end
					end
					lastY[d] = d.Position.Y
					if cameFrom[d] == nil then
						cameFrom[d] = d.Position
						cameAt[d] = t
						sizes[d] = d.Size
						table.insert(came, d)
					end
					endsAt[d] = d.Position
				end
			end
		end
		if fellNow then
			seenNow.fell += 1
		end
	end
	seenNow.bursts = emits() - burstsWas
	-- how the pieces came in: from how far, in what order along the build, and onto the server's own model
	if #came > 0 then
		local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, part in came do
			seenNow.travel = math.min(seenNow.travel, (cameFrom[part] - endsAt[part]).Magnitude)
			local half = sizes[part] / 2
			lo = lo:Min(endsAt[part] - half)
			hi = hi:Max(endsAt[part] + half)
		end
		-- the build's long side, by its pieces' middles (as BuildScene.playBuild takes it)
		local mlo, mhi = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, part in came do
			mlo = mlo:Min(endsAt[part])
			mhi = mhi:Max(endsAt[part])
		end
		local alongX = mhi.X - mlo.X >= mhi.Z - mlo.Z
		-- pieces that come in on the same frame are one group; a later group must not start behind an earlier
		-- one of its layer
		local doneMax: { [number]: number } = {}
		local nowMax: { [number]: number } = {}
		local frameAt = -1
		for _, part in came do
			if cameAt[part] ~= frameAt then
				frameAt = cameAt[part]
				for layer, along in nowMax do
					doneMax[layer] = math.max(doneMax[layer] or -math.huge, along)
				end
				table.clear(nowMax)
			end
			local at = endsAt[part]
			local layer = math.floor(at.Y / BuildScene.LAYER + 0.5)
			local along = if alongX then at.X else at.Z
			if doneMax[layer] and along < doneMax[layer] - 0.05 then
				seenNow.order += 1
			end
			nowMax[layer] = math.max(nowMax[layer] or -math.huge, along)
		end
		local rlo, rhi = Vector3.one * math.huge, Vector3.one * -math.huge
		local reals = 0
		for _, name in { SpaLayout.STATIONS_FOLDER, CatalogueRules.FOLDER } do
			local drawn = plot:FindFirstChild(name)
			for _, model in if drawn then drawn:GetChildren() else {} do
				if model.Name == id or string.sub(model.Name, 1, #id + 1) == `{id}_` then
					for _, d in model:GetDescendants() do
						if d:IsA("BasePart") and d.Transparency < GONE then
							reals += 1
							rlo = rlo:Min(d.Position - d.Size / 2)
							rhi = rhi:Max(d.Position + d.Size / 2)
						end
					end
				end
			end
		end
		if reals > 0 then
			seenNow.swap = math.max((rlo - lo).Magnitude, (rhi - hi).Magnitude)
		end
	else
		seenNow.travel = 0
	end
	out(
		`NOTE {key}: camera {seenNow.camera} frames, hammer {seenNow.hammer}, falling {seenNow.fell}, lit {seenNow.lit}, glow {seenNow.glow}, pill {seenNow.pill}, tub hidden {seenNow.veiled}, bursts {seenNow.bursts}, shortest way in {string.format(
			"%.1f",
			seenNow.travel
		)}, out of order {seenNow.order}, swap {string.format("%.2f", seenNow.swap)}, blue copy {seenNow.ghost}`
	)
	log(`{key} played`)
	return seenNow
end
local function after(key: string, buildId: string?)
	local left = tubAsBefore()
	check(`{key}:tub`, left == nil, `after the finish the real tub is not as before: {left}`)
	check(
		`{key}:camera-back`,
		camera.CameraType ~= Enum.CameraType.Scriptable,
		"the camera was not given back after the finish"
	)
	check(`{key}:free`, not BuildMoment.busy(), "the scene is still marked as playing after it ended")
	local folder = Workspace:FindFirstChild(BuildScene.FOLDER)
	local leftover = folder and folder:FindFirstChild(`Scene_{buildId or STATION_BUILD}`)
	check(`{key}:tidy`, leftover == nil, "the scene's copies were left standing")
	-- the spa as before the build, for the next moment
	drawSpa({}, {})
	sendState({}, {}, {})
	UIShim.advance(if buildId then 1.6 else 3)
end
local function whole(key: string, mark: boolean)
	local s = play(key, mark, 7)
	check(`{key}:scene`, s.camera > 0, "no camera scene played: the finish showed nothing")
	if AT_ONCE then
		check(`{key}:no-builder`, s.hammer == 0 and s.site == 0, `{s.site} parts of a builder or a building area were in sight`)
	else
		check(`{key}:builder`, s.hammer > 0, "no builder hammered in the finish scene")
	end
	check(`{key}:drop`, s.fell >= 5, `nothing dropped in at the tub ({s.fell} frames with a falling piece)`)
	check(`{key}:veil`, s.veiled > 0, "the real tub stayed in sight under its dropping copy")
	check(`{key}:lit`, s.lit > 0, "the landed pieces never lit up")
	check(`{key}:dust`, s.bursts >= 3, `{s.bursts} particle bursts played, at least 3 wanted (landings and sparkle)`)
	check(`{key}:pill`, s.pill > 0, "no pill showed what the build gives")
	check(`{key}:way-in`, s.travel >= 2.5, `a piece of the tub popped in on its spot ({s.travel} studs)`)
	check(`{key}:order`, s.order == 0, `{s.order} pieces of the tub came in out of order`)
	check(`{key}:no-ghost`, s.ghost == 0, `{s.ghost} parts of a blue copy of the ready build were in sight`)
	check(`{key}:worn`, not s.hiddenFell, "a piece of the tub that is hidden on this device dropped in")
	after(key)
end

-- finale (questFinale, issue 4761; Derek, 2026-12-27: "if they manage to complete all 10 quests then can show them a
-- final cutscene"): the Main Quest's final scene, asked for as MainQuestPayController's own loop does. It waits while a
-- cat is in the arms, a window is open, a build's scene plays or the player is away; then it plays its two swings with
-- the words and the rest of the HUD away, tells the server once and never plays again. However it ends (to its end, by
-- Skip on its first moment and part way, by a respawn, in Reduced Motion) the camera, walking and the HUD come back.
local function finale()
	local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
	local Finale = need("ReplicatedStorage.Shared.QuestFinaleRules")
	local CarryRules = need("ReplicatedStorage.Shared.CarryRules")
	local QuestFinale = need(EFFECTS .. "QuestFinale")
	local Card = need(CLIENT .. "UI.QuestFinaleCard")
	local Comfort = need(CLIENT .. "UI.Comfort")
	local ControlHold = need(CLIENT .. "Spa.ControlHold")
	local Controller = need(CLIENT .. "Controllers.MainQuestPayController")
	local UI = need(CLIENT .. "UI")
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local HOME = CFrame.new(tubSpot + Vector3.new(6, 9, -14), tubSpot)
	Controller.Init({}) -- it tells UI when a reward popup waits for the scene

	local told = 0
	local realEvent = Remotes.event
	rawset(Remotes, "event", function(name)
		if name == Finale.REMOTE then
			return {
				FireServer = function(_, ...)
					told += if select("#", ...) == 0 then 1 else 100
				end,
			}
		end
		return realEvent(name)
	end)
	local toasts: { string } = {}
	local realToast = UI.toast
	rawset(UI, "toast", function(text, ...)
		table.insert(toasts, text)
		return realToast(text, ...)
	end)

	local was = player.Character
	local body = Instance.new("Model")
	body.Name = "Body"
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = body
	body.Parent = Workspace
	player.Character = body
	local function stand(away: number)
		root.CFrame = CFrame.new(tubSpot + Vector3.new(away, 3, 0))
	end

	-- the screens on now, by name: what must be back afterwards
	local function screens(): string
		local names: { string } = {}
		for _, child in gui:GetChildren() do
			if child:IsA("ScreenGui") and child.Enabled then
				table.insert(names, child.Name)
			end
		end
		table.sort(names)
		return table.concat(names, " ")
	end
	local function layer(name: string): Instance?
		for _, child in gui:GetChildren() do
			if child.Name == name and child:FindFirstChild("Words") then
				return child
			end
		end
		return nil
	end
	local function skipButton(): Instance?
		local found = gui:FindFirstChild("SceneSkip")
		return if found then found:FindFirstChild("Skip") else nil
	end
	-- the controller's loop for `seconds`; `eachFrame` sees every frame
	local function run(seconds: number, eachFrame: ((number) -> ())?)
		for i = 1, math.ceil(seconds / FRAME) do
			UIShim.advance(FRAME)
			if i % 10 == 0 then
				Controller.finale()
			end
			if eachFrame then
				eachFrame(i * FRAME)
			end
		end
	end
	local STAYS = { [Card.NAME] = true, SceneSkip = true, TouchGui = true, PreloadWarm = true }
	-- the first screen in `want` that is off now
	local function missing(want: string): string?
		local now = ` {screens()} `
		for name in string.gmatch(want, "%S+") do
			if not string.find(now, ` {name} `, 1, true) then
				return name
			end
		end
		return nil
	end
	local function begin(due: boolean)
		drawSpa({ CatHotel = true }, {})
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = HOME
		UI.closeAll()
		UI.closePop() -- a skip's notice of the crate is a reward popup
		stand(0)
		UIShim.advance(1)
		told = 0
		table.clear(toasts)
		player:SetAttribute(Finale.ATTRIBUTE, if due then true else nil)
	end
	local function runTo(seconds: number): boolean -- until the scene plays
		for _ = 1, math.ceil(seconds / 0.5) do
			run(0.5)
			if QuestFinale.isPlaying() then
				return true
			end
		end
		return false
	end
	local before = ""
	local function ended(key: string)
		check(`{key}:over`, not QuestFinale.isPlaying(), "the final scene still plays")
		check(`{key}:camera-back`, camera.CameraType == Enum.CameraType.Custom, `the camera is left {camera.CameraType}`)
		check(`{key}:controls-back`, not ControlHold.holds(QuestFinale.HOLD), "walking is still held")
		check(`{key}:free`, not BuildMoment.busy(), "the scene is still marked as playing after it ended")
		check(`{key}:hud-back`, missing(before) == nil, `{missing(before)} did not come back after it`)
		check(`{key}:tidy`, gui:FindFirstChild(Card.NAME) == nil and skipButton() == nil, "words or Skip are left standing")
		check(`{key}:told`, told == 1, `the server was told {told} times that it began`)
		run(2.5)
		check(`{key}:once`, not QuestFinale.isPlaying() and told == 1, "it played a second time")
	end

	-- the cases down to "the dream spa" play the player's own spa: what shows with finaleShow off, or when it never came
	local Show = need("ReplicatedStorage.Shared.FinaleShowRules")
	local SHOW = `LiveFlag_{Show.FLAG}`
	local showWas = ReplicatedStorage:GetAttribute(SHOW)
	ReplicatedStorage:SetAttribute(SHOW, false)

	-- nothing due, or something else going on: it waits
	begin(false)
	before = screens()
	check("finale-none", not runTo(2.5), "it plays for a player it is not due for")
	begin(true)
	player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
	check("finale-carry", not runTo(2.5), "it plays with a cat in the arms")
	player:SetAttribute(CarryRules.ATTRIBUTE, nil)
	UI.open("Shop")
	check("finale-window", not runTo(2.5), "it plays over an open window")
	UI.closeAll()
	stand(400)
	check("finale-away", not runTo(2.5), "it plays away from the player's own spa")
	stand(0)
	UIShim.fire(finished.OnClientEvent, STATION_BUILD)
	UIShim.advance(FRAME)
	check("finale-build:busy", BuildScene.busy(), "BuildScene.busy does not say a finish scene plays")
	local together = false
	run(9, function()
		together = together or (BuildScene.busy() and QuestFinale.isPlaying())
	end)
	check("finale-build:apart", not together, "it plays during a build's finish scene")
	check("finale-build:after", told == 1, "it does not play once the build's scene is over")
	UIShim.advance(7)

	-- to its end
	begin(true)
	before = screens()
	local cameraWas = camera.CFrame
	check("finale-whole:plays", runTo(4), "it never plays")
	UIShim.advance(FRAME) -- its first frame: the camera is on the street
	local cuts, still, wordsAt, prizeAt, lasted, hud, last = 0, 0, nil, nil, 0, "", camera.CFrame.Position
	for i = 1, 200 do
		UIShim.advance(FRAME)
		if not QuestFinale.isPlaying() then
			break
		end
		lasted = i * FRAME
		local moved = (camera.CFrame.Position - last).Magnitude
		last = camera.CFrame.Position
		if moved > 4 then
			cuts += 1
		elseif moved < 0.001 then
			still += 1
		end
		if camera.CameraType ~= Enum.CameraType.Scriptable or not ControlHold.holds(QuestFinale.HOLD) then
			hud = "the camera or walking is the player's"
		end
		local card = layer(Card.NAME)
		local words = card and card:FindFirstChild("Words")
		if words and words.Title.Visible and not wordsAt then
			wordsAt = lasted
			if words.Title.Text ~= Finale.WORDS then
				hud = `the words are {words.Title.Text}`
			end
		end
		if words and words.Prize.Visible and not prizeAt then
			prizeAt = lasted
		end
		for name in string.gmatch(screens(), "%S+") do
			if not STAYS[name] then
				hud = `{name} shows over it`
			end
		end
	end
	check("finale-whole:long", lasted > 5 and lasted < 7, `it lasts {lasted} seconds`)
	check("finale-whole:shots", cuts <= 1 and still <= 2, `{cuts} jumps inside it and {still} frames standing still`)
	check("finale-whole:inside", cuts == 1, "it never cuts to the inside of the spa")
	check("finale-whole:words", wordsAt ~= nil and prizeAt ~= nil and prizeAt > wordsAt, "the words or the crate never show")
	check("finale-whole:screen", hud == "", hud)
	check("finale-whole:quiet", #toasts == 0, "a notice repeats the crate the scene showed")
	check(
		"finale-whole:place",
		(camera.CFrame.Position - cameraWas.Position).Magnitude < 1,
		"the camera does not come back to where it was"
	)
	ended("finale-whole")

	-- Skip as soon as it works, before the crate was seen, and late, after it
	for _, at in { 1, 4.5 } do
		local key = `finale-skip{at}`
		begin(true)
		before = screens()
		runTo(4)
		UIShim.advance(at)
		local skip = skipButton()
		check(`{key}:there`, QuestFinale.isPlaying() and skip ~= nil, "no Skip button")
		if skip then
			UIShim.fire(UIShim.eventOf(skip, "Activated"))
		end
		check(`{key}:ends`, not QuestFinale.isPlaying(), "a press on Skip does not end it at once")
		local want = if at < 3 then 1 else 0
		check(`{key}:notice`, #toasts == want and (want == 0 or toasts[1] == Finale.prize()), `{#toasts} notices of the crate, not {want}`)
		UIShim.advance(FRAME * 2)
		ended(key)
	end

	-- (issue 4990) reward popups that come with the last quest's pay and in the middle of the scene: they wait out the
	-- hotel's own scene and the final one, then show one after the other. crateNotes (issue 5137) is off here: with it
	-- a crate is a small note at the side and no popup at all
	local NOTES = "LiveFlag_crateNotes"
	local notesWas = ReplicatedStorage:GetAttribute(NOTES)
	ReplicatedStorage:SetAttribute(NOTES, false)
	begin(true)
	before = screens()
	UIShim.fire(finished.OnClientEvent, STATION_BUILD)
	UIShim.advance(FRAME)
	UI.toast("Main Quest: +1 Cosmetic Crate!", "info", "CosmeticCrate")
	local over: string? = nil
	local seen, mid = false, false
	local function watch()
		if UI.popShown() and not over and (BuildScene.busy() or not seen or QuestFinale.isPlaying()) then
			over = if seen then "the final scene" else "the hotel's scene"
		end
		seen = seen or QuestFinale.isPlaying()
		if seen and not mid then
			mid = true
			UI.toast("You got a crate! Open it in Pets", "info")
		end
	end
	run(16, watch)
	check("finale-pop:plays", seen and told == 1, "the final scene does not play while a reward popup waits")
	check("finale-pop:after", over == nil, `a reward popup lies over {over}`)
	check("finale-pop:shows", UI.popShown(), "the reward popup never shows after the final scene")
	UI.closePop()
	UIShim.advance(2)
	check("finale-pop:next", UI.popShown(), "the second reward popup never shows")
	UI.closePop()
	UIShim.advance(1)
	ended("finale-pop")
	ReplicatedStorage:SetAttribute(NOTES, notesWas)

	-- a respawn part way
	begin(true)
	before = screens()
	runTo(4)
	UIShim.advance(2)
	UIShim.fire(player.CharacterAdded, player.Character)
	UIShim.advance(FRAME * 2)
	ended("finale-respawn")

	-- the camera's spots cannot be found (an error): the words still come, over the player's own view, and it is over once
	begin(true)
	before = screens()
	local realShots = QuestFinale.shots
	rawset(QuestFinale, "shots", function()
		error("finishcheck: no shots", 0)
	end)
	local ran, why = pcall(runTo, 4)
	rawset(QuestFinale, "shots", realShots)
	for _, list in { UIShim.errors, UIShim.warnings } do -- the warning it is meant to give is no fault
		for i = #list, 1, -1 do
			if string.find(tostring(list[i]), "finishcheck: no shots", 1, true) then
				table.remove(list, i)
			end
		end
	end
	check("finale-noshot:plays", ran and QuestFinale.isPlaying(), `an error in finding the camera's spots stops it: {why}`)
	UIShim.advance(3.5)
	local shown = layer(Card.NAME)
	check("finale-noshot:words", shown ~= nil and shown.Words.Title.Visible, "the words do not come")
	check("finale-noshot:view", camera.CameraType == Enum.CameraType.Custom, "the camera is taken with nowhere to go")
	UIShim.advance(4)
	ended("finale-noshot")

	-- Reduced Motion: one still picture, the words at once
	begin(true)
	before = screens()
	local realReduced = Comfort.reducedMotion
	rawset(Comfort, "reducedMotion", function()
		return true
	end)
	runTo(4)
	UIShim.advance(FRAME)
	local eye = camera.CFrame.Position
	local card = layer(Card.NAME)
	check("finale-still:words", card ~= nil and card.Words.Title.Visible and card.Words.Prize.Visible, "the words do not stand at once")
	local swung = 0
	for _ = 1, 40 do
		UIShim.advance(FRAME)
		swung = math.max(swung, (camera.CFrame.Position - eye).Magnitude)
	end
	check("finale-still:still", QuestFinale.isPlaying() and swung < 0.001, `the picture moves {swung} studs in Reduced Motion`)
	UIShim.advance(4)
	rawset(Comfort, "reducedMotion", realReduced)
	ended("finale-still")

	-- the dream spa (finaleShow, issue 5136; Derek, 2026-12-29: "a quick scene of the spa upgrading and going to tier 3
	-- ... their actual spa doesn't change to that stage" and "make them wait at least 3 seconds"): the server's own copy,
	-- handed over as FinaleShowService does. It goes up in waves, cuts inside to the words, Skip is deaf for 3 seconds,
	-- and the player's own plot has the same parts in the same colours before, during and after.
	ReplicatedStorage:SetAttribute(SHOW, true)
	local Service = need(SERVICES .. "FinaleShowService")
	local FinaleStage = need(EFFECTS .. "FinaleStage")
	local function plotLook(): string
		local parts, sum = 0, 0
		for _, item in plot:GetDescendants() do
			if item:IsA("BasePart") then
				local c, at = item.Color, item.Position
				parts += 1
				sum += (c.R * 3 + c.G * 5 + c.B * 7) * parts % 97 + (at.X + at.Y * 2 + at.Z * 3) % 89
					+ item.Transparency + item.LocalTransparencyModifier
			end
		end
		return string.format("%d %.3f", parts, sum)
	end
	local function hand(missing: boolean?): Instance?
		local spa, parts = Service.make(slot)
		if spa == nil then
			return nil
		end
		local holder = Instance.new("ScreenGui")
		holder.Name = Show.GUI
		holder.Enabled = false
		holder:SetAttribute(Show.PARTS, if missing then parts + 1 else parts)
		spa.Parent = holder
		holder.Parent = gui
		return holder
	end
	local function onStage(): Model?
		return Workspace:FindFirstChild(Show.MODEL)
	end

	begin(true)
	local look = plotLook()
	local holder = hand()
	check("finale-show:made", holder ~= nil, "the server makes no dream spa")
	local spa = holder and holder:FindFirstChild(Show.MODEL)
	if spa then
		local waves: { [number]: number } = {}
		local names: { [string]: boolean } = {}
		local parts = 0
		for _, item in spa:GetDescendants() do
			names[item.Name] = true
			parts += if item:IsA("BasePart") then 1 else 0
			local wave = item:GetAttribute(Show.WAVE)
			if wave then
				waves[wave] = (waves[wave] or 0) + 1
			end
			if item:IsA("LuaSourceContainer") or item:IsA("ProximityPrompt") or #item:GetTags() > 0 then
				check("finale-show:plain", false, `{item.Name} still works in the copy`)
			end
		end
		for wave = 1, Show.WAVES do
			check(`finale-show:wave{wave}`, (waves[wave] or 0) > 0, `nothing comes with wave {wave} of the upgrade`)
		end
		check("finale-show:light", parts < 2800, `{parts} parts: too many for a weak phone`)
		for _, want in {
			"CleanACat_Station_Tub_Gold", "CleanACat_NPC_Staff_Jo", "CleanACat_NPC_Staff_Sam", "CleanACat_NPC_Staff_Lou",
			"CleanACat_NPC_Customer_Pearl", "CleanACat_Pet_King", "CleanACat_Cat_Cotton_Sit", "Chandelier_SpotChandelier",
			"SpaSign3_SpotDoorSign", "CleanACat_Theme_Royal_Decor", "FinaleGround",
		} do
			check(`finale-show:{want}`, names[want] == true, `no {want} in the dream spa`)
		end
		-- a camera in a part, or with one right before it
		for shot in Show.WAYS do
			for u = 0, 1, 0.125 do
				local eye = Show.pose(shot, u).Position
				for _, item in spa:GetDescendants() do
					if item:IsA("BasePart") and item.Transparency < 1 then
						local at = item.CFrame:PointToObjectSpace(eye)
						local half = item.Size / 2
						local gap = Vector3.new(math.max(math.abs(at.X) - half.X, 0), math.max(math.abs(at.Y) - half.Y, 0), math.max(math.abs(at.Z) - half.Z, 0)).Magnitude
						if gap <= 1.5 then
							check("finale-show:clear", false, `the {shot} camera is {gap} studs from {item.Name}`)
						end
					end
				end
			end
		end
	end
	before = screens()
	-- (issue 5189) it goes up a few pieces a frame before the scene, never all of it at once
	local most, stood = 0, 0
	for _ = 1, 40 do
		run(FRAME * 10, function()
			local stage, now = onStage(), 0
			for _, item in if stage then stage:GetDescendants() else {} do
				now += if item:IsA("BasePart") then 1 else 0
			end
			most = math.max(most, now - stood)
			stood = now
		end)
		if QuestFinale.isPlaying() then
			break
		end
	end
	check("finale-show:plays", QuestFinale.isPlaying(), "it never plays")
	check("finale-show:spread", stood > 1500 and most <= 220, `{most} of {stood} parts came in one frame`)
	UIShim.advance(FRAME) -- its first frame: the camera is on the stage
	local shown, cutAt, showWords, deaf, live, lowest, highest = 0, nil, nil, true, false, math.huge, 0
	local lastAt = camera.CFrame.Position
	local jumps, plain = 0, 0
	for i = 1, 200 do
		UIShim.advance(FRAME)
		if not QuestFinale.isPlaying() then
			break
		end
		shown = i * FRAME
		if (camera.CFrame.Position - lastAt).Magnitude > 4 then
			jumps += 1
			cutAt = shown
		end
		lastAt = camera.CFrame.Position
		local stage = onStage()
		if stage then
			local pieces = 0
			for _, child in stage:GetChildren() do
				pieces += if child:GetAttribute(Show.WAVE) then 1 else 0
			end
			lowest = math.min(lowest, pieces)
			highest = math.max(highest, pieces)
		end
		local card = layer(Card.NAME)
		if card and card.Words.Title.Visible and not showWords then
			showWords = shown
		end
		local button = skipButton()
		if button and i % 8 == 0 and shown < 2.8 then
			UIShim.fire(UIShim.eventOf(button, "Activated"))
			UIShim.advance(0)
			deaf = deaf and QuestFinale.isPlaying()
			plain += if button:FindFirstChild("Fill") then 0 else 1
		elseif button and shown > 3.1 then
			live = live or button:FindFirstChild("Fill") == nil
		end
		if i == 60 then
			check("finale-show:theirs", plotLook() == look, "the player's own spa changes during the scene")
		end
	end
	check("finale-show:long", shown > 4 and shown < 5.6, `it lasts {shown} seconds`)
	check("finale-show:upgrade", lowest == 0 and highest > 5, `{lowest} to {highest} pieces of the upgrade on the stage`)
	check("finale-show:cut", jumps == 1 and cutAt ~= nil and showWords ~= nil and math.abs(cutAt - showWords) < 0.15, `{jumps} cuts, words at {showWords}`)
	check("finale-show:deaf", deaf, "Skip works before its 3 seconds")
	check("finale-show:fills", plain == 0 and live, "Skip does not show itself filling up, or never gets full")
	UIShim.advance(2) -- thrown away a few pieces a frame too
	check("finale-show:gone", onStage() == nil, "the dream spa is left standing")
	check("finale-show:own", plotLook() == look, "the player's own spa is not as it was")
	ended("finale-show")
	if holder then
		holder:Destroy()
	end

	-- Skip once it is full; a respawn; Reduced Motion
	for _, case in { "skip", "respawn", "still" } do
		local key = `finale-show-{case}`
		begin(true)
		hand()
		before = screens()
		if case == "still" then
			rawset(Comfort, "reducedMotion", function()
				return true
			end)
		end
		check(`{key}:plays`, runTo(4), "it never plays")
		UIShim.advance(3.2)
		check(`{key}:stage`, onStage() ~= nil, "the dream spa does not stand")
		if case == "skip" then
			UIShim.fire(UIShim.eventOf(skipButton(), "Activated"))
			check(`{key}:ends`, not QuestFinale.isPlaying(), "a press on a full Skip does not end it")
		elseif case == "respawn" then
			UIShim.fire(player.CharacterAdded, player.Character)
		else
			local eye = camera.CFrame.Position
			UIShim.advance(0.5)
			check(`{key}:still`, (camera.CFrame.Position - eye).Magnitude < 0.001, "the picture moves in Reduced Motion")
			UIShim.advance(2)
			rawset(Comfort, "reducedMotion", realReduced)
		end
		UIShim.advance(FRAME * 2)
		UIShim.advance(2)
		check(`{key}:gone`, onStage() == nil, "the dream spa is left standing")
		ended(key)
		local left = gui:FindFirstChild(Show.GUI)
		if left then
			left:Destroy()
		end
	end

	-- a part of it never arrives: the player's own spa plays instead, after a short wait
	begin(true)
	local late = hand(true)
	before = screens()
	check("finale-show-late:waits", not runTo(3), "it plays before the dream spa is whole")
	check("finale-show-late:plays", runTo(8), "it never plays when the dream spa does not arrive")
	check("finale-show-late:own", onStage() == nil and camera.CFrame.Position.Y < 200, "half a dream spa shows")
	UIShim.advance(7)
	ended("finale-show-late")
	if late then
		late:Destroy()
	end
	ReplicatedStorage:SetAttribute(SHOW, showWas)

	rawset(Remotes, "event", realEvent)
	rawset(UI, "toast", realToast)
	player:SetAttribute(Finale.ATTRIBUTE, nil)
	player.Character = was
	body:Destroy()
	drawSpa({}, {})
	UIShim.advance(1)
end
if ONLY == "finale" then
	finale()
	return table.concat(lines, "\n")
end

whole("first", false)
whole("later", true)

-- calm: the camera is not the player's to take (another scene holds it)
do
	local s = play("calm", false, 4, function()
		camera.CameraType = Enum.CameraType.Scriptable
	end)
	check("calm:still", s.fell == 0 and s.veiled == 0, "pieces dropped or the tub was hidden with no camera scene")
	check("calm:glow", s.glow > 0, "with no camera scene the tub did not glow: the finish showed nothing")
	check("calm:pill", s.pill > 0, "with no camera scene no pill showed")
	camera.CameraType = Enum.CameraType.Custom
	after("calm")
end

-- skip: the scene is cut short (the wash view takes the camera's place: BuildMoment.inWash ends a scene the same way
-- a tap does, through the scene's own `finish`)
do
	player:SetAttribute("TutorialDone", true)
	camera.CameraType = Enum.CameraType.Custom
	camera.CFrame = CFrame.new(tubSpot + Vector3.new(6, 9, -14), tubSpot)
	if AT_ONCE then
		draw({})
		sendState({}, {}, {})
		UIShim.advance(1)
	else
		draw(one)
		sendState(one, {}, {})
		UIShim.advance(3)
		draw(one)
		sendState({}, {}, one)
		UIShim.advance(2)
	end
	UIShim.fire(finished.OnClientEvent, STATION_BUILD)
	sendState({}, { STATION_BUILD }, {})
	UIShim.advance(1.6) -- part way through the drop
	check("skip:playing", tubParts[1].LocalTransparencyModifier >= GONE, "the scene was not part way through its drop")
	UIShim.fire(player.CharacterAdded, player.Character) -- a respawn ends the scene at once, as a skip tap does
	UIShim.advance(FRAME * 2)
	after("skip")
end

-- button (sceneSkipButton, issue 4737; Derek, 2026-12-27: "make the build animation a skip button in bottom right not tap
-- to skip because people will accidentally tap and ksip it"): with the scene part way, a tap, a click, a held jump and A
-- anywhere play on; a press on Skip ends it at once with the camera back and nothing left. With the switch off the
-- same tap ends it (the old way out), so this shows the taps reach the scene's own listener.
do
	local UserInputService = game:GetService("UserInputService")
	local FLAG = "sceneSkipButton"
	local wasOn = isOn(FLAG)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local function begin()
		player:SetAttribute("TutorialDone", true)
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = CFrame.new(tubSpot + Vector3.new(6, 9, -14), tubSpot)
		drawSpa({}, {})
		sendState({}, {}, {})
		UIShim.advance(1)
		if not AT_ONCE then
			drawSpa({}, { STATION_BUILD })
			sendState({ STATION_BUILD }, {}, {})
			UIShim.advance(3)
			sendState({}, {}, { STATION_BUILD })
			UIShim.advance(2)
		end
		UIShim.fire(finished.OnClientEvent, STATION_BUILD)
		sendState({}, { STATION_BUILD }, {})
		UIShim.advance(FRAME)
	end
	local function plays(): boolean
		return BuildMoment.busy() and camera.CameraType == Enum.CameraType.Scriptable
	end
	local function skipButton(): Instance?
		local layer = gui:FindFirstChild("SceneSkip")
		return if layer then layer:FindFirstChild("Skip") else nil
	end
	local function press(kind: any, key: any)
		UIShim.fire(UserInputService.InputBegan, {
			UserInputType = kind,
			KeyCode = key or Enum.KeyCode.Unknown,
			UserInputState = Enum.UserInputState.Begin,
			Position = Vector3.new(300, 200, 0),
		}, false)
	end
	local function setFlag(on: boolean)
		ReplicatedStorage:SetAttribute(`LiveFlag_{FLAG}`, on)
		ReplicatedStorage:SetAttribute(`UIGatePin_{FLAG}`, on)
	end
	setFlag(true)
	for _, way in { "press", "pad" } do
		local key = `button-{way}`
		begin()
		check(`{key}:there`, plays() and skipButton() ~= nil, "no Skip button on the scene's first frame")
		-- a quick second tap on Build, where Skip now stands (seen in Studio, issue 4733)
		UIShim.advance(0.3)
		local early = skipButton()
		if early then
			UIShim.fire(UIShim.eventOf(early, "Activated"))
		end
		UIShim.padPress(Enum.KeyCode.ButtonB)
		check(`{key}:double-tap`, plays(), "the second tap of a double tap on Build skipped the scene")
		UIShim.advance(1.2)
		press(Enum.UserInputType.Touch)
		press(Enum.UserInputType.MouseButton1)
		press(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
		press(Enum.UserInputType.Keyboard, Enum.KeyCode.Space)
		UIShim.padPress(Enum.KeyCode.ButtonA)
		UIShim.advance(FRAME * 2)
		check(`{key}:plays-on`, plays(), "a tap, click or jump press away from the button ended the scene")
		local skip = skipButton()
		if skip and way == "press" then
			UIShim.fire(UIShim.eventOf(skip, "Activated"))
		else
			UIShim.padPress(Enum.KeyCode.ButtonB)
		end
		check(`{key}:ends`, not BuildMoment.busy(), "a press on Skip did not end the scene at once")
		check(`{key}:gone`, skipButton() == nil, "Skip is left standing after the scene")
		UIShim.advance(FRAME * 2)
		after(key)
	end
	begin()
	UIShim.advance(8)
	check("button-whole:gone", skipButton() == nil, "Skip is left standing after a scene that played to its end")
	after("button-whole")
	setFlag(false)
	begin()
	check("button-off:none", plays() and skipButton() == nil, "with the switch off a Skip button shows")
	UIShim.advance(1.5)
	press(Enum.UserInputType.Touch)
	check("button-off:tap", not BuildMoment.busy(), "with the switch off a tap no longer ends the scene")
	UIShim.advance(FRAME * 2)
	after("button-off")
	setFlag(wasOn)
end

if ONLY == nil or ONLY == "" then
	finale()
end


------------------------------------------------------------------------------------------------------------------
-- every other build the game offers (issue 4159; Derek, 2026-12-23: "also make sure the tub issues are not on other
-- builds"): its finish from the tap to the last frame on a new save, in a spa with only what the build needs.

-- (issue 4299; Derek, 2026-12-24: "the building animation for cat hotel shows the construction wall being put up for
-- this case it should be taken down and open up door") The Cat Hotel opens a closed off doorway: nothing may come in,
-- the site's pieces come off, the door swings open, and however the scene ends the open doorway stands in plain sight
-- with nothing of the site left.
local function opensDoor(id: string, before: { [string]: boolean })
	local ExpansionRules = need("ReplicatedStorage.Shared.ExpansionRules")
	local builtList: { string } = {}
	for other in before do
		table.insert(builtList, other)
	end
	local done = table.clone(before)
	done[id] = true
	local doneList = table.clone(builtList)
	table.insert(doneList, id)
	-- what stands at the back door now: is it the open doorway, and are its parts in sight
	local function openStands(): string?
		local door = stations():FindFirstChild(ExpansionRules.MODEL_NAME)
		if door == nil then
			return "no back door stands"
		end
		if door:GetAttribute(ExpansionRules.ATTRIBUTE) ~= true then
			return "the back door is still the closed one"
		end
		for _, d in door:GetDescendants() do
			if d:IsA("BasePart") then
				if string.find(d.Name, "Building") or string.find(d.Name, "Locked") then
					return `a piece of the site is left: {d.Name}`
				end
				if d.LocalTransparencyModifier >= GONE then
					return "the open doorway is hidden"
				end
			end
		end
		return nil
	end
	-- `cutAt`: seconds in at which a respawn ends the scene, as a skip tap does; `late`: seconds the server's own open
	-- doorway takes to arrive after the finish; `early`: it is there before the finish is heard
	local function run(key: string, seconds: number, cutAt: number?, late: number?, early: boolean?)
		player:SetAttribute("TutorialDone", nil)
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = CFrame.new(tubSpot + Vector3.new(6, 9, -14), tubSpot)
		if AT_ONCE then
			drawSpa(before, {})
			sendState({}, builtList, {})
			UIShim.advance(0.5)
			check(`{key}:plain-door`, siteSeen() == 0, `{siteSeen()} parts of a building site stand at the locked back door`)
		else
			drawSpa(before, { id })
			sendState({ id }, builtList, {})
			UIShim.advance(1.5)
			drawSpa(before, { id })
			sendState({}, builtList, { id })
			UIShim.advance(1.6)
		end
		if early then
			drawSpa(done, {})
		end
		UIShim.fire(finished.OnClientEvent, id)
		if not late and not early then
			drawSpa(done, {})
		end
		sendState({}, doneList, {})
		local first: { [Instance]: CFrame } = {}
		local t, arrived, off, turned, cameraOn, hammer, pill, glow = 0, 0, 0, 0, 0, 0, 0, 0
		local gap = 0 -- frames with no doorway in sight at all, neither the copy's nor the real one
		local offWhenOpen = -1 -- pieces of the site still in sight when the door starts to turn
		local burstsWas = emits()
		while t < seconds do
			UIShim.advance(FRAME)
			t += FRAME
			if late and t >= late then
				late = nil
				drawSpa(done, {})
			end
			if cutAt and t >= cutAt then
				cutAt = nil
				UIShim.fire(player.CharacterAdded, player.Character)
			end
			if camera.CameraType == Enum.CameraType.Scriptable then
				cameraOn += 1
			end
			local siteSeen, doorSeen = 0, false
			for _, d in Workspace:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < GONE and d.LocalTransparencyModifier < GONE then
					local scene = d:FindFirstAncestor(`Scene_{id}`)
					if scene and not d:FindFirstAncestor(NAME) then
						doorSeen = true
						if first[d] == nil then
							first[d] = d.CFrame
							if t > 0.3 then
								arrived += 1 -- a piece that was not there as the scene began is coming in
							end
						elseif string.find(d.Name, "_Decor$") then
							siteSeen += 1
						elseif (d.CFrame.LookVector - first[d].LookVector).Magnitude > 1.2 then
							turned += 1
						elseif offWhenOpen < 0 and (d.CFrame.LookVector - first[d].LookVector).Magnitude > 0.02 then
							offWhenOpen = siteSeen
						end
					elseif d:FindFirstAncestor(ExpansionRules.MODEL_NAME) then
						doorSeen = true
					end
				elseif d.Name == NAME and d:IsA("Model") and not d:IsDescendantOf(plot) then
					if d:GetAttribute("Building") == true then
						hammer += 1
					end
				elseif d:IsA("BillboardGui") and string.find(d.Name, "Gain") then
					pill += 1
				elseif d:IsA("Highlight") then
					glow += 1
				end
			end
			for d, at in first do
				if d.Parent and string.find(d.Name, "_Decor$") and (d.Position - at.Position).Magnitude > 0.5 then
					off += 1
				end
			end
			if not doorSeen then
				gap += 1
			end
		end
		local bursts = emits() - burstsWas
		out(
			`NOTE {key}: camera {cameraOn} frames, hammer {hammer}, pieces coming in {arrived}, piece frames coming off {off}, door frames open {turned}, site pieces up as the door turns {offWhenOpen}, no doorway {gap}, pill {pill}, glow {glow}, bursts {bursts}`
		)
		log(`{key} played`)
		check(`{key}:none-in`, arrived == 0, `{arrived} pieces of the building site came in: the wall is being put up`)
		check(`{key}:doorway`, gap == 0, `{gap} frames with no doorway in sight`)
		local left = openStands()
		check(`{key}:open`, left == nil, `at the end the way is not open: {left}`)
		return {
			camera = cameraOn,
			hammer = hammer,
			off = off,
			turned = turned,
			site = offWhenOpen,
			pill = pill,
			glow = glow,
			bursts = bursts,
		}
	end
	local function shows(key: string, s: any)
		if AT_ONCE then
			check(`{key}:scene`, s.camera > 0, "no camera scene")
			check(`{key}:no-builder`, s.hammer == 0 and s.off == 0, "a builder or a piece of a building site was in the scene")
		else
			check(`{key}:scene`, s.camera > 0 and s.hammer > 0, "no camera scene, or no builder hammering")
			check(`{key}:down`, s.off > 0, "the building site was not taken down")
		end
		check(`{key}:swing`, s.turned > 0, "the door did not swing open")
		check(`{key}:clear`, s.site == 0, `{s.site} pieces of the site were still up as the door began to open`)
		check(`{key}:pill`, s.pill > 0 and s.glow > 0 and s.bursts >= 3, "no pill, glow or dust")
	end
	shows(id, run(id, 6))
	after(`{id}-whole`, id)
	shows(`{id}-late`, run(`{id}-late`, 6, nil, 1)) -- a slow connection
	after(`{id}-late`, id)
	shows(`{id}-early`, run(`{id}-early`, 6, nil, nil, true))
	after(`{id}-early`, id)
	run(`{id}-cut-down`, 2.4, 1.6) -- cut short while the site comes down
	after(`{id}-cut-down`, id)
	run(`{id}-cut-swing`, 4, 3.1) -- and while the door swings
	after(`{id}-cut-swing`, id)
	-- a player who left while it built or waited comes back after the finish, or comes in on it: only the server's
	-- draw, with no finish heard
	drawSpa(done, {})
	sendState({}, doneList, {})
	UIShim.advance(1)
	local left = openStands()
	check(`{id}:rejoin`, left == nil, `on a rejoin the way is not open: {left}`)
end

-- (buildInstant, issue 4733) Builds bought one right after another: `ids` `gap` seconds apart. Watches that their
-- scenes play one after another in the order bought, never two at once, that no build is seen before its own scene and
-- every build is after the last, and that the camera comes back. `late`: seconds the first one's piece takes to
-- arrive. `cutAt`: a respawn cuts the scene that plays then. `scenes`: how many of them play one.
local function row(key: string, ids: { string }, gap: number, seconds: number, scenes: number, late: number?, cutAt: number?)
	local stood: { [string]: boolean } = {}
	for _, id in ids do
		needsOf(id, stood)
	end
	for _, id in ids do
		stood[id] = nil
		needPiece(id)
	end
	player:SetAttribute("TutorialDone", nil)
	camera.CameraType = Enum.CameraType.Custom
	camera.CFrame = CFrame.new(tubSpot + Vector3.new(6, 9, -14), tubSpot)
	local builtList: { string } = {}
	for other in stood do
		table.insert(builtList, other)
	end
	drawSpa(stood, {})
	sendState({}, builtList, {})
	UIShim.advance(0.5)
	-- the pieces of a build in the catalogue: gone from the assets until `late`
	local held: { Instance } = {}
	local place = CatalogueRules.PLACES[ids[1]]
	if late and place then
		for _, name in { place.model, CatalogueRules.modelFor(place.model, true) } do
			local asset = ReplicatedStorage.Assets:FindFirstChild(name)
			if asset then
				table.insert(held, asset)
				asset.Parent = nil
			end
		end
		assert(#held > 0, `no piece of {ids[1]} to hold back`)
	end
	local function realSeen(id: string): boolean?
		local folder = plot:FindFirstChild(CatalogueRules.FOLDER)
		local any: boolean? = nil
		for _, model in if folder then folder:GetChildren() else {} do
			if string.sub(model.Name, 1, #id + 1) == `{id}_` then
				any = any or seen(model)
			end
		end
		return any
	end
	local order: { string } = {}
	local ended: { [string]: boolean } = {}
	local both, early, site, back = 0, 0, 0, 0
	local wasOn = false
	local bought = 0
	local t = 0
	while t < seconds do
		if bought < #ids and t >= bought * gap then
			bought += 1
			local id = ids[bought]
			-- the server's order (BuildService.finishedEarly): the word, the spa drawn again, the Builds list
			UIShim.fire(finished.OnClientEvent, id)
			stood[id] = true
			table.insert(builtList, id)
			drawSpa(stood, {})
			sendState({}, builtList, {})
		end
		if late and t >= late then
			late = nil
			for _, asset in held do
				asset.Parent = ReplicatedStorage.Assets
			end
		end
		if cutAt and t >= cutAt then
			cutAt = nil
			UIShim.fire(player.CharacterAdded, player.Character)
		end
		UIShim.advance(FRAME)
		t += FRAME
		local folder = Workspace:FindFirstChild(BuildScene.FOLDER)
		local playingNow: { string } = {}
		for _, child in if folder then folder:GetChildren() else {} do
			local id = string.match(child.Name, "^Scene_(.+)$")
			if id then
				table.insert(playingNow, id)
				if not table.find(order, id) then
					table.insert(order, id)
				end
			end
		end
		local on = camera.CameraType == Enum.CameraType.Scriptable
		if wasOn and not on then
			back += 1
		end
		wasOn = on
		for i, id in ids do
			if table.find(playingNow, id) then
				ended[id] = true
				if realSeen(id) then
					both += 1 -- the real one under its own copy
				end
			elseif i <= bought and i <= scenes and not ended[id] and realSeen(id) then
				early += 1
			end
		end
		if on and #playingNow > 1 then
			local copies = 0
			for _, id in playingNow do
				if folder:FindFirstChild(`Scene_{id}`):FindFirstChild(id) then
					copies += 1
				end
			end
			if copies > 1 then
				both += 1
			end
		end
		site = math.max(site, siteSeen())
	end
	out(
		`NOTE {key}: scenes {table.concat(order, " then ")}, camera given back {back} times, two at once {both}, seen before its scene {early}, building area {site}`
	)
	log(`{key} played`)
	local want = table.concat(ids, ",", 1, scenes)
	check(`{key}:order`, table.concat(order, ",") == want, `the scenes played were {table.concat(order, ", ")}, wanted {want}`)
	check(`{key}:one-at-a-time`, both == 0, `{both} frames with a build seen twice or two scenes at once`)
	check(`{key}:held`, early == 0, `{early} frames with a build in sight before its own scene`)
	check(`{key}:no-site`, site == 0, `{site} parts of a builder or a building area were in sight`)
	check(`{key}:back`, back >= 1 and camera.CameraType == Enum.CameraType.Custom, "the camera did not come back")
	for _, id in ids do
		check(`{key}:{id}-stands`, realSeen(id) == true, `{id} does not stand in sight after the scenes`)
	end
	after(key, ids[#ids])
end

if AT_ONCE and (ONLY == nil or ONLY == "" or string.find(ONLY, "row")) then
	-- a save whose build still runs from before the switch: nobody works on it
	drawSpa({}, { STATION_BUILD })
	sendState({ STATION_BUILD }, {}, {})
	UIShim.advance(3)
	check("before:no-builder", count() == 0 and siteSeen() == 0, `{siteSeen()} parts of a builder or a building area stand round a build from before the switch`)
	drawSpa({}, {})
	sendState({}, {}, {})
	UIShim.advance(1)
	local rowIds: { string } = {}
	for _, id in BuildRules.offered(isOn) do
		local place = CatalogueRules.PLACES[id]
		if
			place
			and #rowIds < 5
			and not BuildLineRules.hidden(id, isOn(BuildLineRules.PARK_FLAG))
			and noSceneWhy(id) == nil
			and BuildScene.subjectOf(id) == nil
			and not BuildScene.arrivesLate(id)
		then
			needPiece(id)
			local solid = BuildScene.solidOf(id, {})
			-- one build of each line: a later step of a line takes the earlier one's place
			local line = string.match(id, "^(%a+)")
			local taken = false
			for _, other in rowIds do
				taken = taken or string.match(other, "^(%a+)") == line
			end
			if solid and #solid:GetChildren() > 0 and not taken then
				table.insert(rowIds, id)
			end
			if solid then
				solid:Destroy()
			end
		end
	end
	assert(#rowIds == 5, `only {#rowIds} builds to buy in a row`)
	local three = { rowIds[1], rowIds[2], rowIds[3] }
	row("row", three, 0.3, 15, 3)
	row("row-same-moment", three, 0, 15, 3)
	row("row-late", three, 0.3, 15, 3, 0.8)
	row("row-cut", three, 0.3, 14, 3, nil, 2)
	row("row-long", rowIds, 0.1, 20, 1 + BuildScene.QUEUE)
end

local offered = BuildRules.offered(isOn)
local only: { [string]: boolean }? = nil
if ONLY and ONLY ~= "" then
	only = {}
	for id in string.gmatch(ONLY, "[^,]+") do
		only[id] = true
	end
end
for _, id in offered do
	if id == STATION_BUILD or (only and not only[id]) then
		continue
	end
	if SpaTierRules.up(id) ~= nil then
		out(`NOTE {id}: a Spa Level, its own scene from the street (judged by the scene check)`)
		continue
	end
	local why = noSceneWhy(id)
	if why then
		out(`NOTE {id}: no finish scene by design ({why})`)
		continue
	end
	if BuildScene.arrivesLate(id) then
		out(`NOTE {id}: a wall look the server puts on as it finishes (judged by the scene check)`)
		continue
	end
	needPiece(id)
	local before: { [string]: boolean } = {}
	needsOf(id, before)
	if id == ROOM_BUILD then
		opensDoor(id, before)
		after(id, id)
		continue
	end
	local place = false -- finished at a place with no model of its own: nothing can drop in, it glows and says so
	local s = play(id, false, 7, function()
		local subject = BuildScene.subjectOf(id)
		place = subject ~= nil and subject.model == nil
	end, id, before)
	local faults: { string } = {}
	if place then
		out(`NOTE {id}: finished at a place with no model of its own: builder, dust, sparkles and the pill, nothing to drop in`)
		if s.glow == 0 and s.pill == 0 then
			table.insert(faults, "no glow and no pill at its place")
		end
		s.fell, s.lit = 3, 1
	end
	if s.camera == 0 then
		table.insert(faults, "no camera scene")
	end
	if AT_ONCE then
		if s.hammer > 0 or s.site > 0 then
			table.insert(faults, `a builder or a building area in sight ({s.site} parts)`)
		end
	elseif s.hammer == 0 then
		table.insert(faults, "no builder hammering")
	end
	if s.fell < 3 then
		table.insert(faults, `nothing dropping in ({s.fell} frames with a falling piece)`)
	end
	if s.lit == 0 then
		table.insert(faults, "no light on landing")
	end
	if s.bursts < 3 then
		table.insert(faults, `{s.bursts} dust or sparkle bursts`)
	end
	if not place then
		-- (issue 4177; Derek: "certain build animations like the counter doesn't drop into place properly and looks a
		-- little janky") every piece comes in from a distance, in order along the build, onto the server's own model
		if s.travel < 2.5 then
			table.insert(
				faults,
				`pieces popping in on their spot (the shortest way in is {string.format("%.1f", s.travel)} studs)`
			)
		end
		if s.order > 0 then
			table.insert(faults, `{s.order} pieces coming in out of order along the build`)
		end
		if s.swap > 0.1 then
			table.insert(
				faults,
				`the copy {string.format("%.2f", s.swap)} studs off the real build at the end`
			)
		end
	end
	if s.ghost > 0 then
		table.insert(faults, `a blue copy of the ready build in sight ({s.ghost} parts)`)
	end
	check(`{id}:finish`, #faults == 0, `the finish shows {table.concat(faults, ", ")}`)
	after(id, id)
end

return table.concat(lines, "\n")
