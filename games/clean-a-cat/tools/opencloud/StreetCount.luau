-- Street count for Clean a Cat (issue 1426), run by tools/opencloud/run-luau.sh against a Saved version of the place
-- (.github/workflows/publish.yml, after Smoke.luau). It reads the speed budget's parts row
-- (docs/playtests/speed-budget.md: the full street with six customers, up to PASS parts, fails above FAIL) in a real
-- Roblox server, with no Studio and no phone.
--
-- It places the street the way a server does: the experience's own switches (one read of the switch store; every
-- switch on when that fails), with FORCED on top so the worst view is always the one counted. StreetLoadService then
-- fills all six plots with every station and a door line of the heaviest dirty cats. Only PlotService, the stash, the
-- stations, the figures and the street filler are started: none of them opens a DataStore session, there is no
-- player, and a task's changes to the data model are thrown away.
--
-- Two counts come out (Review-QA's ruling of 2026-12-01, docs/playtests/speed-budget.md):
-- - the stress fill, as placed above: 18 customers with the three heaviest dirty cats. Report only.
-- - the budget's own row, "six customers": the same street with one customer at each door, each with a dirty cat of
--   median weight. The door lines are redrawn that way and the street is counted again. PASS and FAIL judge this one.
--
-- It never fails the task for a count over budget (report only; the workflow warns). It fails only when the street
-- could not be placed at all.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local PASS = 8000
local FAIL = 9000
local PLACE_SECONDS = 20 -- the street's own wait for Assets is 10
local SETTLE_SECONDS = 4 -- the six fills run in their own threads after the street is placed
local HEAVIEST = 25 -- how many of plot 1's pieces are listed
local FORCED = { "spaPlot", "bigSpa", "wideStreet", "streetLoadTest" }
local STARTED =
	{ "PlotService", "AssetStashService", "StationService", "FigureService", "StreetLoadService" }

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShadowRules = require(Shared:WaitForChild("ShadowRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")

-- The switches: the experience's own, else every one on, then FORCED.
local readOk, stored = pcall(function()
	return DataStoreService:GetDataStore(LiveFlags.STORE):GetAsync(LiveFlags.ALL_ENTRY)
end)
local fromStore = readOk and type(stored) == "table"
for _, key in LiveFlags.KEYS do
	local on = true
	if fromStore then
		on = LiveFlags.resolve(key, LiveFlags.storedIn(stored, key))
	end
	ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. key, on)
end
local forcedOn = {}
for _, key in FORCED do
	if not LiveFlags.isOnForAll(key) then
		table.insert(forcedOn, key)
	end
	ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. key, true)
end
ReplicatedStorage:SetAttribute(LiveFlags.READ_ATTRIBUTE, true)

local services = {}
for _, name in STARTED do
	services[name] = require(Services:WaitForChild(name))
end
for _, name in STARTED do
	local service = services[name]
	if service.Init then
		service.Init(services)
	end
end
for _, name in STARTED do
	local service = services[name]
	if service.Start then
		task.spawn(service.Start)
	end
end

local deadline = os.clock() + PLACE_SECONDS
while
	ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) ~= true and os.clock() < deadline
do
	task.wait(0.1)
end
assert(
	ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true,
	string.format("the street was not placed within %d s", PLACE_SECONDS)
)
task.wait(SETTLE_SECONDS)

-- (issue 3913) The show pieces a full spa does not have: SpaShowService, which is not started here (it reads saves),
-- moves a piece of an earlier tier alone (..._Show_TierOnly<n>_...) out of a plot at the last tier, so no phone draws
-- it. Taken away here by the same rule, while the tiers are on.
local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))
local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
local earlierParts = 0
if LiveFlags.isOn(SpaTierRules.FLAG) and LiveFlags.isOn(BuildLineRules.FLAG) then
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local gone = {}
		for _, piece in if plot then plot:GetDescendants() else {} do
			local first, last = SpaTierRules.showTiers(piece.Name)
			if
				first
				and last
				and piece:IsA("Model")
				and not SpaTierRules.pieceShown(first, last, SpaTierRules.MAX)
			then
				table.insert(gone, piece)
			end
		end
		for _, piece in gone do
			for _, item in piece:GetDescendants() do
				if item:IsA("BasePart") then
					earlierParts += 1
				end
			end
			piece:Destroy()
		end
	end
end

-- (switch localCustomers, issue 3653) With it on, the server builds no customer: it keeps one record per customer in
-- each plot's CustomerLine folder, and each device builds the figures from them (Controllers/CustomerLineController
-- with Spa/LineFigure) into the plot's Customers folder, which only that device has. The count builds them here the
-- same way, with the device's own LineFigure, into a Customers folder of its own, so every count below has them, as
-- a phone does. Before this the six-customer line read "0 at the doors" (issue 3644).
local LineRecord = require(Shared:WaitForChild("LineRecord"))
local BUILT_ATTRIBUTE = "StreetCountBuilt" -- on the count's own Customers folders, so only those are replaced
local LineFigure = nil
local lineFigureProblem = nil
do
	local playerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	local client = if playerScripts then playerScripts:FindFirstChild("Client") else nil
	local spa = if client then client:FindFirstChild("Spa") else nil
	local module = if spa then spa:FindFirstChild("LineFigure") else nil
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok then
			LineFigure = result
		else
			lineFigureProblem = "Spa/LineFigure did not load: " .. tostring(result)
		end
	else
		lineFigureProblem = "Spa/LineFigure was not found"
	end
end
-- Builds every plot's records into figures as a device does. Returns how many records there were and how many were
-- built (a record whose model is missing is not).
local function buildLines()
	local records, built = 0, 0
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local line = if plot then plot:FindFirstChild(LineRecord.FOLDER) else nil
		local old = if plot then plot:FindFirstChild(LineRecord.FIGURES) else nil
		if old and old:GetAttribute(BUILT_ATTRIBUTE) == true then
			old:Destroy()
			old = nil
		end
		-- a Customers folder the server made itself (the switch off) already holds its figures
		if plot and line and old == nil then
			local made = Instance.new("Folder")
			made.Name = LineRecord.FIGURES
			made:SetAttribute(BUILT_ATTRIBUTE, true)
			for _, record in line:GetChildren() do
				if record:IsA("Configuration") then
					records += 1
					local figure = if LineFigure and assets then LineFigure.build(record, assets) else nil
					if figure then
						figure.Parent = made
						built += 1
					end
				end
			end
			made.Parent = plot
		end
	end
	return records, built
end
local stressRecords, stressBuilt = buildLines()

-- What a phone has to draw and keep in memory, for one part of the tree.
local function count(root)
	local c =
		{ parts = 0, loose = 0, shadows = 0, trimmed = 0, lights = 0, emitters = 0, highlights = 0 }
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			c.parts += 1
			if not item.Anchored then
				c.loose += 1
			end
			if item.CastShadow and item.Transparency < 1 then
				c.shadows += 1
				-- (issue 1432) what the switch shadowTrim takes off; ShadowTrimService is not started here, so the
				-- count is the same whether the switch is on or off
				local size = item.Size
				if ShadowRules.trims(item.Name, size.X, size.Y, size.Z) then
					c.trimmed += 1
				end
			end
		elseif item:IsA("Light") then
			c.lights += 1
		elseif item:IsA("ParticleEmitter") then
			c.emitters += 1
		elseif item:IsA("Highlight") then
			c.highlights += 1
		end
	end
	return c
end

local meshes, textures = {}, {}
local meshCount, textureCount = 0, 0
local function note(set, id)
	if type(id) == "string" and id ~= "" and not set[id] then
		set[id] = true
		return 1
	end
	return 0
end
for _, item in Workspace:GetDescendants() do
	if item:IsA("MeshPart") then
		meshCount += note(meshes, item.MeshId)
		textureCount += note(textures, item.TextureID)
	elseif item:IsA("Decal") then -- a Texture is a Decal
		textureCount += note(textures, item.Texture)
	elseif item:IsA("SurfaceAppearance") then
		textureCount += note(textures, item.ColorMap)
	end
end

local total = count(Workspace)
local lines = {}
local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
if folder then
	local rows = {}
	for _, child in folder:GetChildren() do
		table.insert(rows, { name = child.Name, parts = count(child).parts })
	end
	table.sort(rows, function(a, b)
		return a.name < b.name
	end)
	for _, row in rows do
		table.insert(lines, string.format("  %s: %d parts", row.name, row.parts))
	end
end

-- Where one plot's parts are: its heaviest pieces, looking inside folders (a folder is only a drawer for models).
local heavy = {}
local function weigh(root, path)
	for _, child in root:GetChildren() do
		local name = if path == "" then child.Name else path .. "/" .. child.Name
		if child:IsA("Folder") then
			weigh(child, name)
		else
			local parts = count(child).parts + (if child:IsA("BasePart") then 1 else 0)
			if parts > 0 then
				table.insert(heavy, { name = name, parts = parts })
			end
		end
	end
end
local firstPlot = SpaLayout.plotModel(1)
if firstPlot then
	weigh(firstPlot, "")
	table.sort(heavy, function(a, b)
		return a.parts > b.parts
	end)
end

-- The door lines' share (FigureService's Customers folder in each plot): StreetLoadService gives every plot three
-- customers holding the heaviest dirty cats, far more than a usual street, so the rest is shown beside it.
local customerParts, customerCount = 0, 0
for slot = 1, SpaLayout.PLOT_COUNT do
	local plot = SpaLayout.plotModel(slot)
	local customers = if plot then plot:FindFirstChild("Customers") else nil
	if customers then
		customerParts += count(customers).parts
		customerCount += #customers:GetChildren()
	end
end

-- The budget's row: one customer at each door with a dirty cat of median weight. The median is taken over every cat
-- on the roster whose dirty model the server has, by parts; the door lines are redrawn and the street counted again.
local CatRules = require(Shared:WaitForChild("CatRules"))
local weights = {}
for _, names in CatRules.roster() do
	for _, kind in names do
		local model = services.AssetStashService.find("CleanACat_Cat_" .. kind .. "_Dirty")
		if model then
			table.insert(weights, { kind = kind, parts = count(model).parts })
		end
	end
end
table.sort(weights, function(a, b)
	if a.parts == b.parts then
		return a.kind < b.kind
	end
	return a.parts < b.parts
end)
local median = weights[math.ceil(#weights / 2)]
local sixParts, sixCustomers, sixCustomerParts = nil, 0, 0
local sixRecords, sixBuilt = 0, 0
if median then
	for slot = 1, SpaLayout.PLOT_COUNT do
		task.spawn(services.FigureService.drawSlot, slot, { median.kind })
	end
	task.wait(SETTLE_SECONDS)
	sixRecords, sixBuilt = buildLines()
	sixParts = count(Workspace).parts
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local customers = if plot then plot:FindFirstChild("Customers") else nil
		if customers then
			sixCustomerParts += count(customers).parts
			sixCustomers += #customers:GetChildren()
		end
	end
end

-- What one door customer is made of in the six-customer view (issue 1432: is a second cat drawn that nobody sees?):
-- the figure's own parts, the carrier's, and each cat model with where it sits.
local doorLine = nil
if sixParts then
	local plot = SpaLayout.plotModel(1)
	local customers = if plot then plot:FindFirstChild("Customers") else nil
	local figure = if customers then customers:FindFirstChildWhichIsA("Model") else nil
	if figure then
		local own, carrier, all = 0, 0, 0
		local cats, order = {}, {}
		for _, item in figure:GetDescendants() do
			if item:IsA("BasePart") then
				all += 1
				-- the outermost cat model above this part (a cat's head, legs and dirt are models of their own
				-- inside it, named after it), and whether a carrier is above it
				local cat, inCarrier = nil, false
				local up = item.Parent
				while up and up ~= figure do
					local isCat = up:IsA("Model")
						and (
							up.Name == "CounterCat"
							or up.Name == "PackedCat"
							or string.sub(up.Name, 1, 14) == "CleanACat_Cat_"
						)
					if isCat then
						cat = up
					end
					if up.Name == "Carrier" then
						inCarrier = true
					end
					up = up.Parent
				end
				if cat then
					local key = string.format(
						"%s %s",
						cat.Name,
						if inCarrier then "in the carrier" else "on the counter"
					)
					if cats[key] == nil then
						cats[key] = 0
						table.insert(order, key)
					end
					cats[key] += 1
				elseif inCarrier then
					carrier += 1
				else
					own += 1
				end
			end
		end
		table.sort(order)
		local listed = {}
		for _, key in order do
			table.insert(listed, string.format("%s %d", key, cats[key]))
		end
		doorLine = string.format(
			"  one door customer (%s, plot 1): %d parts: the figure %d, the carrier %d, cats: %s",
			figure.Name,
			all,
			own,
			carrier,
			if #listed > 0 then table.concat(listed, "; ") else "none"
		)
	end
end

-- What a phone draws and holds (issue 1443), read in the six-customer view when there is one: the drawn parts by
-- shape with a triangle count, the see-through and hidden parts, the materials, the labels in the world, and how
-- many instances reach every phone. A block, a wedge and a corner wedge have a fixed triangle count. A cylinder's and
-- a ball's are OUR ESTIMATE of the shape at full detail (the engine draws fewer far away and at low graphics
-- quality), so the total is a ceiling to compare between builds. Studio's scene analysis on the worst view stays the
-- judge of the budget's triangle row (docs/playtests/speed-budget.md).
local TRIANGLES = { Block = 12, Wedge = 8, CornerWedge = 6, Cylinder = 92, Ball = 432 }
local function draws(root)
	local d = {
		shapes = { Block = 0, Wedge = 0, CornerWedge = 0, Cylinder = 0, Ball = 0, Other = 0 },
		drawn = 0,
		hidden = 0,
		seeThrough = 0,
		materials = 0,
		labels = 0,
		decals = 0,
		instances = 0,
	}
	local materials = {}
	for _, item in root:GetDescendants() do
		d.instances += 1
		if item:IsA("BasePart") then
			if item.Transparency >= 1 then
				d.hidden += 1 -- held in memory, never drawn
				continue
			end
			d.drawn += 1
			if item.Transparency > 0 then
				d.seeThrough += 1
			end
			local shape = "Other" -- a mesh, a union or a truss: no fixed count
			if item:IsA("WedgePart") then
				shape = "Wedge"
			elseif item:IsA("CornerWedgePart") then
				shape = "CornerWedge"
			elseif item:IsA("Part") and d.shapes[item.Shape.Name] ~= nil then
				shape = item.Shape.Name
			end
			d.shapes[shape] += 1
			if not materials[item.Material] then
				materials[item.Material] = true
				d.materials += 1
			end
		elseif item:IsA("SurfaceGui") or item:IsA("BillboardGui") then
			d.labels += 1
		elseif item:IsA("Decal") then -- a Texture is a Decal
			d.decals += 1
		end
	end
	return d
end
local function drawLines(title, d)
	local flat = d.shapes.Block * TRIANGLES.Block
		+ d.shapes.Wedge * TRIANGLES.Wedge
		+ d.shapes.CornerWedge * TRIANGLES.CornerWedge
	local round = d.shapes.Cylinder * TRIANGLES.Cylinder + d.shapes.Ball * TRIANGLES.Ball
	return {
		string.format(
			"  what a phone draws, %s: %d parts drawn (%d of them see-through) and %d hidden; %d materials, %d labels, %d decals",
			title,
			d.drawn,
			d.seeThrough,
			d.hidden,
			d.materials,
			d.labels,
			d.decals
		),
		string.format(
			"    shapes: %d blocks, %d wedges, %d corner wedges, %d cylinders, %d balls, %d other",
			d.shapes.Block,
			d.shapes.Wedge,
			d.shapes.CornerWedge,
			d.shapes.Cylinder,
			d.shapes.Ball,
			d.shapes.Other
		),
		string.format(
			"    triangles at full detail: about %d (%d in flat shapes; %d in cylinders and balls at our estimate of %d and %d each)",
			flat + round,
			flat,
			round,
			TRIANGLES.Cylinder,
			TRIANGLES.Ball
		),
	}
end
local view = if sixParts then "six customers" else "the stress fill"
local phoneLines = drawLines(view, draws(Workspace))
if firstPlot then
	for _, line in drawLines("plot 1 alone, " .. view, draws(firstPlot)) do
		table.insert(phoneLines, line)
	end
end
-- Where the cylinders and balls are, since they carry most of the triangles: the street's own, and plot 1's pieces
-- with the most (folders are looked inside, as for the heaviest pieces).
local ROUNDEST = 8
local roundRows = {}
local function weighRound(root, path)
	for _, child in root:GetChildren() do
		local name = if path == "" then child.Name else path .. "/" .. child.Name
		if child:IsA("Folder") then
			weighRound(child, name)
		else
			local shapes = draws(child).shapes
			if shapes.Cylinder + shapes.Ball > 0 then
				table.insert(
					roundRows,
					{ name = name, cylinders = shapes.Cylinder, balls = shapes.Ball }
				)
			end
		end
	end
end
if firstPlot then
	weighRound(firstPlot, "")
	table.sort(roundRows, function(x, y)
		local xTriangles = x.cylinders * TRIANGLES.Cylinder + x.balls * TRIANGLES.Ball
		local yTriangles = y.cylinders * TRIANGLES.Cylinder + y.balls * TRIANGLES.Ball
		if xTriangles == yTriangles then
			return x.name < y.name
		end
		return xTriangles > yTriangles
	end)
	local listed = {}
	for index = 1, math.min(ROUNDEST, #roundRows) do
		local row = roundRows[index]
		table.insert(
			listed,
			string.format("%s %d cylinders and %d balls", row.name, row.cylinders, row.balls)
		)
	end
	table.insert(
		phoneLines,
		string.format(
			"  plot 1's %d roundest pieces of %d: %s",
			#listed,
			#roundRows,
			table.concat(listed, "; ")
		)
	)
end
local streetModel = if folder then folder:FindFirstChild("Street") else nil
if streetModel then
	local shapes = draws(streetModel).shapes
	table.insert(
		phoneLines,
		string.format(
			"  the street itself: %d cylinders and %d balls",
			shapes.Cylinder,
			shapes.Ball
		)
	)
end

-- The backdrop (switch worldBackdrop) is cloned into the Workspace by each client (BackdropController), so nothing
-- above has it. It is picked here as the client picks it, counted where it lies in Assets, and shown beside the
-- server's count: together they are what a phone draws (Model-Agent, issue 1490). The judged parts row stays the
-- server's count; whether the backdrop belongs in it is the budget page's call.
local BACKDROP_FLAG = "worldBackdrop"
local BACKDROP_ASSET = "CleanACat_Area_Backdrop"
local streetDraw = draws(Workspace)
local backdropAssets = ReplicatedStorage:FindFirstChild("Assets")
local backdropModel = nil
if backdropAssets then
	if SpaLayout.wide() then
		backdropModel = backdropAssets:FindFirstChild(SpaLayout.WIDE_BACKDROP_ASSET)
	end
	if backdropModel == nil and SpaLayout.big() then
		backdropModel = backdropAssets:FindFirstChild(SpaLayout.BIG_BACKDROP_ASSET)
	end
	if backdropModel == nil then
		backdropModel = backdropAssets:FindFirstChild(BACKDROP_ASSET)
	end
end
if backdropModel then
	local b = draws(backdropModel)
	local function triangles(d)
		return d.shapes.Block * TRIANGLES.Block
			+ d.shapes.Wedge * TRIANGLES.Wedge
			+ d.shapes.CornerWedge * TRIANGLES.CornerWedge
			+ d.shapes.Cylinder * TRIANGLES.Cylinder
			+ d.shapes.Ball * TRIANGLES.Ball
	end
	table.insert(
		phoneLines,
		string.format(
			"  the backdrop each phone places itself (%s, %s %s here): %d parts drawn, %d cylinders and %d balls, about %d triangles",
			backdropModel.Name,
			BACKDROP_FLAG,
			if LiveFlags.isOnForAll(BACKDROP_FLAG) then "on" else "off",
			b.drawn,
			b.shapes.Cylinder,
			b.shapes.Ball,
			triangles(b)
		)
	)
	table.insert(
		phoneLines,
		string.format(
			"    with it a phone draws %d parts and about %d triangles at full detail on this street",
			streetDraw.drawn + b.drawn,
			triangles(streetDraw) + triangles(b)
		)
	)
end

-- What every phone holds without drawing it: ReplicatedStorage, and in it the Assets by kind (the second word of a
-- model's name: CleanACat_<Kind>_<Name>). The stash (AssetStashService, switch catStash) is what the server keeps
-- back in ServerStorage instead.
local function partsIn(root)
	local parts = if root:IsA("BasePart") then 1 else 0
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			parts += 1
		end
	end
	return parts
end
local held = #ReplicatedStorage:GetDescendants()
local heldParts = partsIn(ReplicatedStorage)
table.insert(
	phoneLines,
	string.format(
		"  instances every phone holds: %d in the Workspace, %d in ReplicatedStorage (%d of them parts); kept back in ServerStorage: %d parts",
		#Workspace:GetDescendants(),
		held,
		heldParts,
		partsIn(game:GetService("ServerStorage"))
	)
)
local assets = ReplicatedStorage:FindFirstChild("Assets")
if assets then
	local kinds, kindRows = {}, {}
	for _, child in assets:GetChildren() do
		local kind = string.match(child.Name, "^CleanACat_(%a+)_") or "other"
		local row = kinds[kind]
		if row == nil then
			row = { kind = kind, models = 0, parts = 0 }
			kinds[kind] = row
			table.insert(kindRows, row)
		end
		row.models += 1
		row.parts += partsIn(child)
	end
	table.sort(kindRows, function(x, y)
		if x.parts == y.parts then
			return x.kind < y.kind
		end
		return x.parts > y.parts
	end)
	local listed = {}
	for _, row in kindRows do
		table.insert(listed, string.format("%s %d in %d", row.kind, row.parts, row.models))
	end
	table.insert(
		phoneLines,
		"    ReplicatedStorage.Assets by kind (parts in models): " .. table.concat(listed, "; ")
	)
end

-- Where the door customers came from: built by each device from the server's records (localCustomers), or by the
-- server itself.
local function deviceLine(records, built)
	if records == 0 then
		return string.format(
			"  door customers built by the server (%s off here): counted as they stand",
			LineRecord.FLAG
		)
	end
	return string.format(
		"  door customers drawn on each device (%s on): %d of %d records built here with the device's Spa/LineFigure and counted%s",
		LineRecord.FLAG,
		built,
		records,
		if lineFigureProblem then " (" .. lineFigureProblem .. ")" else ""
	)
end

local function judge(parts)
	return if parts > FAIL
		then string.format("OVER the fail line of %d", FAIL)
		elseif parts > PASS then string.format("over %d: needs a note", PASS)
		else string.format("inside the budget of %d", PASS)
end

if sixParts then
	print(
		string.format(
			"[CleanACat] street count: %d parts with six customers, %s",
			sixParts,
			judge(sixParts)
		)
	)
	print(
		string.format(
			"  six customers: %d at the doors, each with %s (the median dirty cat, %d parts): %d parts; everything else: %d parts",
			sixCustomers,
			median.kind,
			median.parts,
			sixCustomerParts,
			sixParts - sixCustomerParts
		)
	)
	if doorLine then
		print(doorLine)
	end
	print(deviceLine(sixRecords, sixBuilt))
	for _, line in phoneLines do
		print(line)
	end
	print(
		string.format(
			"  pieces of earlier tiers alone, not on a full spa and not counted: %d parts",
			earlierParts
		)
	)
	print(
		string.format(
			"  stress fill (report only): %d parts. The lines below are the stress fill.",
			total.parts
		)
	)
else
	print(
		string.format(
			"[CleanACat] street count: %d parts in the stress fill, %s (no dirty cat model was found for the six-customer count)",
			total.parts,
			judge(total.parts)
		)
	)
	for _, line in phoneLines do
		print(line)
	end
end
print(
	string.format(
		"  switches: %s%s",
		if fromStore
			then "the experience's own"
			else "every switch on (the store could not be read)",
		if #forcedOn > 0 then ", forced on for the count: " .. table.concat(forcedOn, ", ") else ""
	)
)
print(
	string.format(
		"  street: big %s, wide %s",
		tostring(ReplicatedStorage:GetAttribute(SpaLayout.BIG_ATTRIBUTE)),
		tostring(ReplicatedStorage:GetAttribute(SpaLayout.WIDE_ATTRIBUTE))
	)
)
print(
	string.format(
		"  %d customers with their cats: %d parts; everything else: %d parts",
		customerCount,
		customerParts,
		total.parts - customerParts
	)
)
print(deviceLine(stressRecords, stressBuilt))
print(string.format("  Workspace.StreamingEnabled: %s", tostring(Workspace.StreamingEnabled)))
for _, line in lines do
	print(line)
end
print(
	string.format(
		"  not anchored %d, shadow casters %d, lights %d, particle emitters %d, highlights %d",
		total.loose,
		total.shadows,
		total.lights,
		total.emitters,
		total.highlights
	)
)
print(
	string.format(
		"  shadowTrim (%s here) takes %d of those shadow casters, leaving %d",
		if LiveFlags.isOnForAll(ShadowRules.FLAG) then "on" else "off",
		total.trimmed,
		total.shadows - total.trimmed
	)
)
print(string.format("  distinct meshes %d, distinct textures %d", meshCount, textureCount))
print(string.format("  plot 1's %d heaviest pieces of %d:", math.min(HEAVIEST, #heavy), #heavy))
for index = 1, math.min(HEAVIEST, #heavy) do
	print(string.format("    %s: %d", heavy[index].name, heavy[index].parts))
end
print(string.format("STREET_PARTS=%d", sixParts or total.parts))
print(string.format("STREET_PARTS_STRESS=%d", total.parts))
return sixParts or total.parts
