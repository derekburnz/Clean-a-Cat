--!nocheck
--[[
	buildercheck.luau (issue 4016), run by buildercheck.mjs after the UI gate's setup with dev's switches.
	Derek, 2026-12-22, with a picture of two builders at one build: "only 1 build going but i have 2 builders 1 is just
	bugged in corner".

	The server draws one builder (StationService); on the owner's device a copy of him works round the build
	(Effects/BuilderRounds) while the real one is hidden, and walks home when the build ends (Effects/BuilderPuff).
	Here the street and the player's plot are placed by the server's own PlotService and StationService, the game's
	own BuilderRounds and BuilderPuff run, and this file plays the server: it draws the spa again and sends the Builds
	remote. After each step it counts, frame by frame, the builders a player can see: every figure named Builder
	under Workspace with a part that is not see-through.

	  start    a build starts: one builder, and it is the working copy
	  redraw   the spa is drawn again mid-build (a new real builder): still one
	  late     drawn again with the builder's Model here a frame before his parts (as a redraw can arrive): still one
	  scene    a finish scene takes the copy (BuilderRounds.take) and gives it back: one all the way
	  kept     a scene takes the copy and never gives it back: the round is back before long, one builder
	  second   two builds, the one he works at ends and the spa is drawn again: one builder, at the build left
	  stray    a builder copy nobody owns in the effect's folder: gone, one builder
	  ends     the last build ends: never two, and nobody left standing after he has walked home
	  walk     a finish scene takes him while he walks home and gives him back: one, then nobody
	  own      a finish scene makes a builder of its own (BuildMoment.borrow, none being out): the real one is hidden
	  far      a build starts while the player is far away, then the player comes back: the builder works
	  empty    a build starts with the builder's Model here before his parts: the working copy is whole

	Two builders (issue 4050, switch builderTwo). The player gets the Second Builder pass, and with the switch on a
	builder is wanted at each of two running builds (with it off: one, as before):
	  two:both   a second build starts: two builders, each at its own build, the real one hidden, two sites
	  two:redraw the spa is drawn again mid-build, the builder's Model before his parts: still two
	  two:scene  one build ends and its finish scene takes that build's builder (he was walking home) and gives him
	             back: never more than two, and one is left, at the build that still runs
	  two:busy   both work and a scene for a third build needs one: the nearest comes over and goes back, two all along
	  two:own    one build runs and a scene makes a builder of its own for another: two, then one
	  two:any    two builds of one kind (anyTwoBuilds: the second in the extra slot): a builder at each
	  two:nopass the pass goes while two builds run: one builder is left
	  two:ends   everything ends: nobody is left

	Prints "CHECK <key>" for every check and "FAIL <key> <what>".
]]
local _h, UIShim, log = ...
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
BuilderRounds.start(function(): boolean
	return LiveFlags.isOn(BuilderRounds.FLAG)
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
local function working(): Model?
	local fx = Workspace:FindFirstChild(BuilderRounds.FOLDER_NAME)
	local found = fx and fx:FindFirstChild(NAME)
	return if found and found:IsA("Model") and seen(found) then found else nil
end
-- Lets `settle` seconds pass, then watches `seconds` frame by frame: `want` builders must be seen in every frame.
local function watch(key: string, settle: number, seconds: number, want: number)
	UIShim.advance(settle)
	local bad: string? = nil
	local frames = 0
	local t = 0
	while t < seconds do
		UIShim.advance(FRAME)
		t += FRAME
		local n, where = count()
		if n ~= want then
			frames += 1
			bad = bad
				or `{n} builders seen ({if where == "" then "nobody" else where}) {string.format(
					"%.2f",
					settle + t
				)} s in, {want} wanted`
		end
	end
	check(key, bad == nil, `{bad} ({frames} frames)`)
	log(`{key}: {if bad then "FAIL " .. bad else "ok"}`)
end
-- Never more than one builder (or `most`) in any frame of `seconds`.
local function never2(key: string, seconds: number, most: number?)
	local bad: string? = nil
	local t = 0
	while t < seconds do
		UIShim.advance(FRAME)
		t += FRAME
		local n, where = count()
		if n > (most or 1) then
			bad = bad or `{n} builders seen ({where}) {string.format("%.2f", t)} s in`
		end
	end
	check(key, bad == nil, tostring(bad))
	log(`{key}: {if bad then "FAIL " .. bad else "ok"}`)
end

------------------------------------------------------------------------------------------------------------------
-- the moments

local one = { STATION_BUILD }
log("effects started")

-- start: a build starts
draw(one)
send(one)
watch("start:one", 1.5, 3, 1)
check("start:copy", working() ~= nil, "no working copy of the builder is seen at the build")
local model = real()
check(
	"start:real",
	model ~= nil and not seen(model),
	"the real builder is seen while his copy works"
)

-- redraw: the spa is drawn again mid-build
draw(one)
watch("redraw:one", 0.2, 3, 1)

-- late: drawn again, the builder's Model a frame before his parts
drawLate(one)
watch("late:one", 0.2, 3, 1)
drawLate(one)
drawLate(one)
watch("late:twice", 0.2, 2, 1)

-- scene: a finish scene borrows the copy and gives it back
do
	local copy = BuilderRounds.take()
	check(
		"scene:lent",
		copy ~= nil,
		"a finish scene gets no builder to borrow from a running round"
	)
	watch("scene:held", 0.1, 2, 1)
	drawLate(one) -- the finish draws the spa again while the scene plays
	watch("scene:redraw", 0.2, 1.5, 1)
	if copy then
		BuilderRounds.giveBack(copy)
	end
	watch("scene:back", 0.2, 4, 1)
	check("scene:round", working() ~= nil, "no working copy after the scene gave the builder back")
end

-- kept: a scene takes the copy and never gives it back
do
	local copy = BuilderRounds.take()
	check("kept:lent", copy ~= nil, "a finish scene gets no builder to borrow from a running round")
	never2("kept:wait", BuilderRounds.LENT_MAX + 4)
	watch("kept:one", 6, 3, 1)
	local folder = Workspace:FindFirstChild(BuilderRounds.FOLDER_NAME)
	check(
		"kept:round",
		not LiveFlags.isOn(BuilderRounds.SITE_FLAG)
			or (folder ~= nil and folder:FindFirstChild("Site") ~= nil),
		"no round is running again after a scene kept the builder"
	)
end

-- stray: a copy nobody owns stands in the effect's folder
do
	local source = working()
	if source then
		local stray = source:Clone()
		stray:PivotTo(source:GetPivot() * CFrame.new(3, 0, 0))
		stray.Parent = source.Parent
	end
	watch("stray:one", 0.5, 2, 1)
end

-- second: two builds, the one he works at ends
do
	local both = { STATION_BUILD, ROOM_BUILD }
	draw(both)
	send(both)
	watch("second:both", 0.5, 3, 1)
	local left = { ROOM_BUILD }
	drawLate(left)
	send(left)
	never2("second:move", 8)
	local n, where = count()
	check("second:after", n <= 1, `{n} builders seen ({where}) after the first of two builds ended`)
	log(`second: {n} seen ({where}) with the room build left`)
end

-- ends: the last build ends; he walks home and goes
draw({})
send({})
never2("ends:walk", 10)
do
	local n, where = count()
	check("ends:none", n == 0, `{n} builders seen ({where}) with nothing building`)
end

-- walk: the build ends, and a finish scene takes him while he walks home
draw(one)
send(one)
UIShim.advance(2.5)
draw({})
send({})
UIShim.advance(0.4)
do
	local copy = BuilderRounds.take()
	check(
		"walk:lent",
		copy ~= nil,
		"a finish scene gets no builder to borrow from the one walking home"
	)
	watch("walk:held", 0.1, 2, if copy then 1 else 0)
	if copy then
		BuilderRounds.giveBack(copy)
	end
	never2("walk:home", 10)
	local n, where = count()
	check("walk:none", n == 0, `{n} builders seen ({where}) with nothing building`)
end

-- far: a build starts while the player is far away, then the player comes back
camera.CFrame = FAR
draw(one)
send(one)
never2("far:away", 3)
-- own: no copy is out (the build is out of range), and a finish scene makes a builder of its own
do
	local BuildMoment = need(EFFECTS .. "BuildMoment")
	local scene = Instance.new("Folder")
	scene.Name = "BuilderCheckScene"
	scene.Parent = Workspace
	local builder, start = BuildMoment.borrow(plot, CFrame.new(middle + Vector3.new(0, 3, 6)))
	check("own:made", builder ~= nil, "BuildMoment.borrow made no builder for the scene")
	if builder then
		builder.Name = NAME
		if start == nil then
			builder.Parent = scene
		end
	end
	watch("own:scene", 0.3, 2, 1)
	local model = real()
	check(
		"own:real",
		model ~= nil and not seen(model),
		"the real builder is seen while a finish scene plays a builder of its own"
	)
	BuildMoment.giveBack(builder, start ~= nil)
	never2("own:after", 10)
	scene:Destroy()
end
camera.CFrame = NEAR
watch("far:back", 2.5, 3, 1)
check("far:round", working() ~= nil, "the builder has no round after the player came back in range")

-- empty: the last build ends, then a build starts with the builder's Model here before his parts
draw({})
send({})
UIShim.advance(10)
do
	StationService.drawSlot(slot, {}, buildsOf(one))
	local fresh = real()
	assert(fresh, "the server drew no builder for a running build")
	local inside = fresh:GetChildren()
	for _, child in inside do
		child.Parent = nil
	end
	UIShim.fire(Workspace.DescendantAdded, fresh)
	send(one)
	UIShim.advance(FRAME * 2)
	for _, child in inside do
		child.Parent = fresh
	end
	watch("empty:one", 2.5, 3, 1)
	local copy = working()
	check(
		"empty:whole",
		copy ~= nil and partsIn(copy) >= partsIn(fresh),
		`the working copy has {if copy then partsIn(copy) else 0} parts, the builder {partsIn(fresh)}`
	)
end

------------------------------------------------------------------------------------------------------------------
-- two builders: the Second Builder pass (switch builderTwo, issue 4050)

do
	local Passes = need("ReplicatedStorage.Shared.Passes")
	local ExpansionRules = need("ReplicatedStorage.Shared.ExpansionRules")
	local BuildRules = need("ReplicatedStorage.Shared.BuildRules")
	local PASS = Passes.ATTRIBUTE_PREFIX .. BuilderRounds.PASS
	-- with the switch off the pass shows one builder, as before
	local TWO = if LiveFlags.isOn(BuilderRounds.TWO_FLAG) then 2 else 1
	local REACH = 9 -- studs (flat) a builder may stand from the middle of the build he works at
	local SECOND_STATION = "ThirdTub"

	local function flat(a: Vector3, b: Vector3): number
		return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
	end
	local function copies(): { Model }
		local list: { Model } = {}
		local fx = Workspace:FindFirstChild(BuilderRounds.FOLDER_NAME)
		if fx then
			for _, child in fx:GetChildren() do
				if child.Name == NAME and child:IsA("Model") and seen(child) then
					table.insert(list, child)
				end
			end
		end
		return list
	end
	local function sites(): number
		local n = 0
		local fx = Workspace:FindFirstChild(BuilderRounds.FOLDER_NAME)
		if fx then
			for _, child in fx:GetChildren() do
				if child.Name == "Site" then
					n += 1
				end
			end
		end
		return n
	end
	-- the middle of where build `id` is worked at
	local function siteAt(id: string): Vector3?
		for _, entry in SpaLayout.STATIONS do
			if entry.id == id then
				return SpaLayout.slotSpot(entry.spot, slot).Position
			end
		end
		local folder = stations()
		local door = folder and folder:FindFirstChild(ExpansionRules.MODEL_NAME)
		if id == ROOM_BUILD and door and door:IsA("Model") then
			return (door:GetBoundingBox()).Position
		end
		return nil
	end
	-- A builder stands at each of `ids`, and no builder is counted for two builds.
	local function atEach(key: string, ids: { string })
		local used: { [Model]: boolean } = {}
		local bad: string? = nil
		for _, id in ids do
			local at = siteAt(id)
			local best: Model? = nil
			local gap = math.huge
			if at then
				for _, copy in copies() do
					local d = flat(copy:GetPivot().Position, at)
					if not used[copy] and d < gap then
						best, gap = copy, d
					end
				end
			end
			log(`{key}: {id} nearest builder {string.format("%.1f", gap)} studs`)
			if best == nil or gap > REACH then
				bad = bad
					or `no builder at {id}: the nearest free one is {string.format("%.1f", gap)} studs from it`
			else
				used[best] = true
			end
		end
		check(key, bad == nil, tostring(bad))
	end
	-- builds by slot, a second build of a kind in the Second Builder's slot (anyTwoBuilds)
	local function slotted(ids: { string }): { [string]: any }
		local builds = {}
		for i, id in ids do
			local own = BuildRules.ITEMS[id].slot
			-- each its own end, as two builds started one after the other have
			builds[if builds[own] == nil then own else BuildRules.EXTRA] =
				{ item = id, endsAt = endsAt + i }
		end
		return builds
	end
	local function drawTwo(ids: { string }, late: boolean?)
		StationService.drawSlot(slot, {}, slotted(ids))
		local model = real()
		if model == nil then
			return
		end
		if late then
			local inside = model:GetChildren()
			for _, child in inside do
				child.Parent = nil
			end
			UIShim.fire(Workspace.DescendantAdded, model)
			UIShim.advance(FRAME)
			for _, child in inside do
				child.Parent = model
			end
		else
			UIShim.fire(Workspace.DescendantAdded, model)
		end
	end
	local function sendTwo(ids: { string })
		UIShim.fire(buildsRemote.OnClientEvent, slotted(ids), {}, os.time(), {}, {})
	end

	local both = { STATION_BUILD, ROOM_BUILD }
	local left = { ROOM_BUILD }
	player:SetAttribute(PASS, true)
	out(`NOTE two={LiveFlags.isOn(BuilderRounds.TWO_FLAG)} wants {TWO} with the pass`)

	-- two:both: a second build starts beside the one that runs
	drawTwo(both)
	sendTwo(both)
	never2("two:start", 0.5, TWO)
	watch("two:both", 6, 3, TWO)
	do
		local model = real()
		check(
			"two:real",
			model ~= nil and not seen(model),
			"the real builder is seen while his copies work"
		)
	end
	if TWO == 2 then
		atEach("two:each", both)
		check(
			"two:sites",
			not LiveFlags.isOn(BuilderRounds.SITE_FLAG) or sites() == 2,
			`{sites()} build sites are out with two builds running`
		)
	end

	-- two:redraw: the spa drawn again mid-build, the builder's Model a frame before his parts
	drawTwo(both, true)
	watch("two:redraw", 0.2, 3, TWO)

	-- two:scene: the station build ends; its finish scene takes that build's builder, who was walking home
	do
		local at = siteAt(STATION_BUILD) or middle
		drawTwo(left, true)
		sendTwo(left)
		UIShim.advance(0.4)
		local copy = BuilderRounds.take(at, STATION_BUILD)
		check(
			"two:lent",
			copy ~= nil,
			"a finish scene gets no builder for the build that just ended"
		)
		if copy and TWO == 2 then
			local gap = flat(copy:GetPivot().Position, at)
			check(
				"two:whose",
				gap <= REACH + 3,
				`the scene got a builder {string.format("%.1f", gap)} studs from its build: not the one who built it`
			)
		end
		watch("two:held", 0.1, 2, if copy then TWO else 1)
		if copy then
			BuilderRounds.giveBack(copy)
		end
		never2("two:home", 10, TWO)
		local n, where = count()
		check("two:left", n == 1, `{n} builders seen ({where}) with one build left`)
		if TWO == 2 then
			atEach("two:stays", left)
		end
	end

	-- two:busy: both builders work, and a scene for a third build (one that waited for its tap) needs one
	do
		drawTwo(both)
		sendTwo(both)
		watch("two:again", 6, 2, TWO)
		local at = siteAt(STATION_BUILD) or middle
		local copy = BuilderRounds.take(at, SECOND_STATION)
		if TWO == 2 then
			check("two:busy", copy ~= nil, "with both builders at work a finish scene got none")
		end
		watch("two:busyheld", 0.1, 2, TWO)
		if copy then
			BuilderRounds.giveBack(copy)
		end
		watch("two:busyback", 0.2, 6, TWO)
		if TWO == 2 then
			atEach("two:busyeach", both)
		end
	end

	-- two:own: one build runs, and a scene for another makes a builder of its own (none is walking home)
	do
		drawTwo(left)
		sendTwo(left)
		UIShim.advance(12) -- the station's builder walks home and goes
		local n0, where0 = count()
		check("two:one", n0 == 1, `{n0} builders seen ({where0}) with one build running`)
		local BuildMoment = need(EFFECTS .. "BuildMoment")
		local scene = Instance.new("Folder")
		scene.Name = "BuilderCheckScene"
		scene.Parent = Workspace
		local at = siteAt(STATION_BUILD) or middle
		local builder, start =
			BuildMoment.borrow(plot, CFrame.new(at + Vector3.new(0, 3, 4)), STATION_BUILD)
		check("two:ownmade", builder ~= nil, "BuildMoment.borrow made no builder for the scene")
		if builder then
			builder.Name = NAME
			if start == nil then
				builder.Parent = scene
			end
		end
		-- with one builder the scene borrows the only one; with two it has its own and the other works on
		watch("two:ownscene", 0.3, 2, TWO)
		BuildMoment.giveBack(builder, start ~= nil)
		never2("two:ownafter", 10, TWO)
		scene:Destroy()
		UIShim.advance(2)
		local n, where = count()
		check(
			"two:ownleft",
			n == 1,
			`{n} builders seen ({where}) after the scene, one build running`
		)
	end

	-- two:any: two builds of one kind, the second in the Second Builder's slot (anyTwoBuilds, issue 4049)
	do
		local pair = { STATION_BUILD, SECOND_STATION }
		drawTwo(pair)
		sendTwo(pair)
		never2("two:anystart", 0.5, TWO)
		watch("two:any", 8, 3, TWO)
		if TWO == 2 then
			atEach("two:anyeach", pair)
		end
	end

	-- two:nopass: the pass goes while two builds run
	do
		drawTwo(both)
		sendTwo(both)
		watch("two:before", 8, 2, TWO)
		player:SetAttribute(PASS, nil)
		never2("two:going", 12, TWO)
		local n, where = count()
		check("two:nopass", n == 1, `{n} builders seen ({where}) with two builds and no pass`)
		player:SetAttribute(PASS, true)
		watch("two:passback", 4, 2, TWO)
	end

	-- two:ends: everything ends
	drawTwo({})
	sendTwo({})
	never2("two:walk", 12, TWO)
	do
		local n, where = count()
		check("two:none", n == 0, `{n} builders seen ({where}) with nothing building`)
	end
	player:SetAttribute(PASS, nil)
end

return table.concat(lines, "\n")
