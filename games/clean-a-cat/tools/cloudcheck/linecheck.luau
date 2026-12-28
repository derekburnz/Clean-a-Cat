--!nocheck
--[[
	linecheck: the customers each device builds for itself (switch localCustomers, issue 1579), run in the fake game.
	Called with (UIShim) from linecheck.mjs; returns { run = function, report = function }.

	Derek's customers came apart on dev because a customer reached a device piece by piece and the walk moved only the
	pieces that were there. This builds every customer look from a record with the game's own code (Spa/LineFigure and
	Controllers/CustomerLineController), walks them with the game's own CustomerWalkController, and fails if
	  - a customer is built before all of its model has arrived (the late leg),
	  - a built customer is short of a single piece, or has a part that is not anchored,
	  - any part moves against its customer at any moment of a walk in, a step up, a pack for a leave or a hand-over,
	  - the figure does not follow its record, or stays when the record goes.
	The fake game has no replication, so a late piece is played by taking it out of ReplicatedStorage.Assets and
	putting it back.

	With `motion` (linecheck.mjs --motion) the game's own EffectsController runs too, so Motion-FX's walk and idle
	poses, the crate's set-down and the cats' idles play on the customers this device built. Limbs then swing, so a
	part may move up to MOTION_SLACK against its customer; the split count below is the judge.

	With `flat` (switch flatCustomers on, as dev has it; linecheck.mjs --jointed turns it off) the records name the flat
	townsfolk models and Spa/FlatFigures draws them with Motion-FX's CustomerFigure, which swings the limbs itself, so
	the same slack applies with or without `motion`. Then a leave is also walked off (the figure itself, whole, gone at
	the end) and the owner who waits by the door for their clean cat is checked as it steps aside.

	Both ways, the dev game's own counter (Controllers/FigureWatchController, switch figureWatch) looks at every
	customer at every sample: it must find no customer built here split, and must find the one split the old way.
]]

local UIShim, motion, flat = ...

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CounterRules = UIShim.require("ReplicatedStorage.Shared.CounterRules")
local DirtRules = UIShim.require("ReplicatedStorage.Shared.DirtRules")
local LineRecord = UIShim.require("ReplicatedStorage.Shared.LineRecord")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local WalkRules = UIShim.require("ReplicatedStorage.Shared.WalkRules")

local CONTROLLERS = "StarterPlayer.StarterPlayerScripts.Client.Controllers."
local SPA = "StarterPlayer.StarterPlayerScripts.Client.Spa."
local MODEL = if flat then "CleanACat_NPC_Townsfolk_" else "CleanACat_NPC_Customer_" -- the model a record names

local CUSTOMERS = { "Bea", "Juno", "Kit", "Mo", "Pearl", "Pip", "Rae", "Rex", "Sunny", "Theo", "Vivi" }
local CARRIERS = {
	"CleanACat_Prop_Carrier",
	"CleanACat_Prop_CarrierButter",
	"CleanACat_Prop_CarrierRoyal",
	"CleanACat_Prop_CarrierSky",
}
local CATS = { "Muffin", "Cotton", "Inky", "Tux" }

local SPACING = 3.2 -- studs between places at the counter, as the spa's SpotCounter1 to 6
local STREET = CFrame.new(0, 0, 24) -- where a new customer is put
local MOTION_SLACK = 2 -- with the poses on: a leg swings about a stud, the carrier sways with the arm
local SLACK = if motion or flat then MOTION_SLACK else 0.02 -- studs a part may differ from where it was built against its customer

local failures = {}
local checks = 0

local function ok(condition, text)
	checks += 1
	if not condition then
		table.insert(failures, text)
	end
end

local function matOf(place)
	return CFrame.new((place - 3) * SPACING, 0, 0)
end
local function catSpotOf(place)
	return matOf(place) * CFrame.new(0, 3, -3.2)
end

local function pieces(model)
	return #model:GetDescendants()
end

-- A customer's record, as FigureService's recordFor writes it.
local function recordFor(assets, index, place, walkAt)
	local base = assets:FindFirstChild(MODEL .. CUSTOMERS[(index - 1) % #CUSTOMERS + 1])
	local carrier = assets:FindFirstChild(CARRIERS[(index - 1) % #CARRIERS + 1])
	local kind = CATS[(index - 1) % #CATS + 1]
	local cat = assets:FindFirstChild(`CleanACat_Cat_{kind}_Dirty`)
	assert(base and carrier and cat, "linecheck: a model is missing from Assets")
	local record = Instance.new("Configuration")
	record.Name = base.Name
	record:SetAttribute(LineRecord.ASSET, base.Name)
	record:SetAttribute(LineRecord.PARTS, pieces(base))
	record:SetAttribute(LineRecord.SPOT, STREET)
	record:SetAttribute(LineRecord.CARRIER, carrier.Name)
	record:SetAttribute(LineRecord.CARRIER_PARTS, pieces(carrier))
	record:SetAttribute(LineRecord.CARRIER_CAT, cat.Name)
	record:SetAttribute(LineRecord.CARRIER_CAT_PARTS, pieces(cat))
	local config = Instance.new("Configuration")
	config.Name = CounterRules.CAT_NAME
	config:SetAttribute(LineRecord.CAT_ASSET, cat.Name)
	config:SetAttribute(LineRecord.CAT_PARTS, pieces(cat))
	config:SetAttribute(LineRecord.CAT_AT, STREET * matOf(place):ToObjectSpace(catSpotOf(place)))
	config:SetAttribute(CounterRules.PLACE_ATTRIBUTE, place)
	config:SetAttribute(CounterRules.SPOT_AT_ATTRIBUTE, catSpotOf(place))
	config:SetAttribute(CounterRules.LOOK_ATTRIBUTE, index)
	config:SetAttribute(CounterRules.KIND_ATTRIBUTE, kind)
	config.Parent = record
	record:SetAttribute(LineRecord.HAS_CAT, true)
	record:SetAttribute("CatKind", kind)
	record:SetAttribute("LinePlace", place)
	record:SetAttribute("LineLook", index)
	record:SetAttribute(WalkRules.TO_ATTRIBUTE, matOf(place))
	record:SetAttribute(WalkRules.AT_ATTRIBUTE, walkAt)
	record:SetAttribute(WalkRules.FILE_ATTRIBUTE, true)
	return record, config, pieces(base) + (pieces(carrier) + 1) + 2 * (pieces(cat) + 1)
end

-- The record reaches this device: in the plot's folder, then tagged, as a replicated one is when its tag signal fires.
local function arrive(record, folder)
	record.Parent = folder
	CollectionService:AddTag(record, LineRecord.TAG)
end

-- Where every part of `figure` is against the figure's pivot. `body` leaves out the cat on the counter, which is
-- seated on its own spot each time its customer reaches a place.
-- With counterSeat on (issue 1595) a settled counter cat slides straight to its spot while its customer walks, so
-- it is never measured against its customer: `serverLine` measures it against the counter line instead.
local function offsets(figure, body)
	local pivot = figure:GetPivot()
	local cat = if body or LiveFlags.isOn("counterSeat") then figure:FindFirstChild(CounterRules.CAT_NAME) else nil
	local out = {}
	for _, part in figure:GetDescendants() do
		if part:IsA("BasePart") and not (cat and part:IsDescendantOf(cat)) then
			out[part] = pivot:ToObjectSpace(part.CFrame)
		end
	end
	return out
end

-- A flat customer has one writer, so more can be asked of it than a slack: whatever the pose, every part must stay
-- exactly where it is in its piece (body, head, an arm, a leg), every piece must stay on its joint, and the carrier
-- must stay on the hand. TIGHT is rounding only. Measured at every sample `drift` takes.
local TIGHT = 0.01
local JOINTED = { "Head", "ArmL", "ArmR", "LegL", "LegR" }
local rigs = {}
local worstLoose, looseName = 0, ""
local function rigOf(figure)
	local rig = rigs[figure]
	if rig then
		return rig
	end
	local pivot = figure:GetPivot()
	rig = { anchors = {}, parts = {}, hinges = {} }
	for _, part in figure:GetChildren() do
		if part:IsA("BasePart") then
			local piece = part:GetAttribute("Piece") or "Body"
			local anchor = rig.anchors[piece]
			if anchor == nil then
				anchor = part
				rig.anchors[piece] = part
			end
			rig.parts[part] = { anchor = anchor, at = anchor.CFrame:ToObjectSpace(part.CFrame).Position }
		end
	end
	for _, piece in JOINTED do
		local joint = figure:GetAttribute("Joint" .. piece)
		local anchor = rig.anchors[piece]
		if joint and anchor then
			rig.hinges[piece] = { anchor = anchor, at = anchor.CFrame:PointToObjectSpace(pivot * joint), joint = joint }
		end
	end
	rigs[figure] = rig
	return rig
end
local function loose(figure)
	if figure:GetAttribute("Flat") ~= true or figure.Parent == nil then
		return
	end
	local rig = rigOf(figure)
	local function note(distance, name)
		if distance > worstLoose then
			worstLoose, looseName = distance, name
		end
	end
	for part, was in rig.parts do
		if part.Parent ~= nil then
			note((was.anchor.CFrame:ToObjectSpace(part.CFrame).Position - was.at).Magnitude, part:GetFullName())
		end
	end
	local pivot = figure:GetPivot()
	for piece, hinge in rig.hinges do
		note((pivot:PointToObjectSpace(hinge.anchor.CFrame * hinge.at) - hinge.joint).Magnitude, `{figure.Name}'s {piece} joint`)
	end
	local carrier = figure:FindFirstChild("Carrier")
	local hand = figure:FindFirstChild("Grip", true)
	local handle = carrier and carrier:FindFirstChild("Grip", true)
	if hand and handle and not hand:IsDescendantOf(carrier) then
		note((hand.WorldPosition - handle.WorldPosition).Magnitude, `{figure.Name}'s carrier on the hand`)
	end
end

-- The furthest any part of `figure` now is from where `built` has it, with that part's name.
local function drift(figure, built)
	loose(figure)
	local pivot = figure:GetPivot()
	local worst, name = 0, ""
	for part, was in built do
		if part.Parent ~= nil then
			local now = pivot:ToObjectSpace(part.CFrame)
			local moved = (now.Position - was.Position).Magnitude
			if moved > worst then
				worst, name = moved, part:GetFullName()
			end
		end
	end
	return worst, name
end

-- the dev game's counter, looked at by hand at every sample
local Watch = nil
local samples = 0
local function look()
	samples += 1
	if Watch and samples % 5 == 0 then -- every half second of the game's clock; the game itself looks every two
		Watch.look()
	end
end

local function near(a, b)
	return (a.Position - b.Position).Magnitude < 0.05
end

-- A leg of customer model `model`: a joint Model of a jointed one, a part of a flat one.
local function legOf(model)
	for _, child in model:GetChildren() do
		if child:IsA("Model") and string.find(child.Name, "Leg") then
			return child
		end
	end
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= model.PrimaryPart and string.find(tostring(child:GetAttribute("Piece")), "Leg") then
			return child
		end
	end
	return model:FindFirstChildWhichIsA("Model") or model:FindFirstChildWhichIsA("BasePart")
end

local function run()
	local Line = UIShim.require(CONTROLLERS .. "CustomerLineController")
	local Walk = UIShim.require(CONTROLLERS .. "CustomerWalkController")
	local Flat = UIShim.require(SPA .. "FlatFigures")
	local assets = ReplicatedStorage:WaitForChild("Assets")

	local plot = Instance.new("Model")
	plot.Name = "Plot1"
	plot.Parent = Workspace
	local folder = Instance.new("Folder")
	folder.Name = LineRecord.FOLDER
	folder.Parent = plot
	-- the game's own controllers, started as Main.client does: records and figures reach them by their tags
	Line.Start()
	Walk.Start()
	Watch = UIShim.require(CONTROLLERS .. "FigureWatchController")
	if motion then
		local Effects = UIShim.require(CONTROLLERS .. "EffectsController")
		if Effects.Init then
			Effects.Init({})
		end
		task.spawn(Effects.Start)
	end

	-- 1. Every look, built whole in one go --------------------------------------------------------------------------
	local now = Workspace:GetServerTimeNow()
	local line = {}
	for index = 1, #CUSTOMERS do
		local place = (index - 1) % 6 + 1
		local record, config, expected = recordFor(assets, index, place, now + 0.5 + index * WalkRules.FILE_GAP)
		arrive(record, folder)
		local figure = Line.figureOf(record)
		local name = record.Name
		ok(figure ~= nil, `{name}: not built though all of its models are in Assets`)
		if figure == nil then
			continue
		end
		ok(pieces(figure) == expected, `{name}: built with {pieces(figure)} pieces, its models have {expected}`)
		ok(
			figure.Parent ~= nil and figure.Parent.Name == LineRecord.FIGURES and figure.Parent.Parent == plot,
			`{name}: not in the plot's {LineRecord.FIGURES} folder`
		)
		ok(CollectionService:HasTag(figure, WalkRules.TAG), `{name}: not tagged for the walk`)
		local loose = 0
		for _, part in figure:GetDescendants() do
			if part:IsA("BasePart") and (not part.Anchored or part.CanCollide) then
				loose += 1
			end
		end
		ok(loose == 0, `{name}: {loose} parts are not anchored or still collide`)
		ok(figure:GetAttribute("LinePlace") == place, `{name}: LinePlace was not copied`)
		ok(figure:GetAttribute("CatKind") == record:GetAttribute("CatKind"), `{name}: CatKind was not copied`)
		ok(figure:GetAttribute(LineRecord.ASSET) == nil, `{name}: a build attribute was copied onto the figure`)
		ok(near(figure:GetPivot(), STREET), `{name}: not built on its record's spot`)
		local carrier = figure:FindFirstChild("Carrier", true)
		ok(carrier ~= nil, `{name}: no carrier`)
		local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
		ok(cat ~= nil and cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE) == place, `{name}: no cat for the counter`)
		ok(cat == nil or cat:GetAttribute(LineRecord.CAT_ASSET) == nil, `{name}: a build attribute is on the cat`)
		ok(Flat.has(figure) == (flat == true), `{name}: {if flat then "not drawn as a flat customer" else "drawn as a flat customer with the switch off"}`)
		if flat then
			ok(carrier == nil or carrier.Parent == figure, `{name}: the carrier is not straight under the flat figure`)
			local grip = figure:FindFirstChild("Grip", true)
			local own = carrier and carrier:FindFirstChild("Grip", true)
			ok(
				grip ~= nil and own ~= nil and (grip.WorldPosition - own.WorldPosition).Magnitude < 0.05,
				`{name}: the carrier does not hang from the hand held out`
			)
			local up = carrier and figure:GetPivot():VectorToObjectSpace(carrier:GetPivot().UpVector)
			ok(up ~= nil and up.Y > 0.999, `{name}: the carrier does not hang upright`)
		elseif figure:GetAttribute("ArmsStraight") == true and figure:GetAttribute("CarryArmDegrees") then
			ok(
				figure:GetAttribute("CarryArmOut") == figure:GetAttribute("CarryArmDegrees"),
				`{name}: the carrying arm was not turned out`
			)
		end
		table.insert(line, {
			name = name,
			record = record,
			config = config,
			figure = figure,
			place = place,
			built = offsets(figure),
		})
	end

	-- 2. The walk in: no part moves against its customer at any moment ------------------------------------------------
	local worstWalk, worstName = 0, ""
	for _ = 1, 160 do
		task.wait(0.1)
		look()
		for _, entry in line do
			local moved, name = drift(entry.figure, entry.built)
			if moved > worstWalk then
				worstWalk, worstName = moved, name
			end
		end
	end
	ok(worstWalk <= SLACK, `walk in: {worstName} moved {string.format("%.2f", worstWalk)} studs against its customer`)
	for _, entry in line do
		ok(near(entry.figure:GetPivot(), matOf(entry.place)), `{entry.name}: did not reach its place`)
	end

	-- 3. The figure follows its record ----------------------------------------------------------------------------
	local first = line[1]
	first.record:SetAttribute("HeartFill", 0.5)
	ok(first.figure:GetAttribute("HeartFill") == 0.5, "a change to the record did not reach the figure")
	first.record:SetAttribute(LineRecord.DIRT, 2)
	local firstCat = first.figure:FindFirstChild(CounterRules.CAT_NAME)
	ok(firstCat ~= nil and firstCat:GetAttribute(DirtRules.ATTRIBUTE) == 2, "the cat on the counter was not trimmed to its dirt")
	ok(first.figure:GetAttribute(LineRecord.DIRT) == nil, "LineDirt was copied onto the figure")
	first.record:SetAttribute(LineRecord.SPARE_GONE, true)
	local spare = 0
	for _, child in first.figure:FindFirstChild("Carrier", true):GetChildren() do
		if child:IsA("Model") and CounterRules.isCarrierCat(child.Name) then
			spare += 1
		end
	end
	ok(spare == 0, "the carrier's own cat stayed after LineSpareGone")

	-- a step up to another place: a new walk from where the customer stands
	local second = line[2]
	second.built = offsets(second.figure) -- as it stands at its place, cat seated
	second.config:SetAttribute(CounterRules.PLACE_ATTRIBUTE, 1)
	second.config:SetAttribute(CounterRules.SPOT_AT_ATTRIBUTE, catSpotOf(1))
	second.record:SetAttribute("LinePlace", 1)
	second.record:SetAttribute(WalkRules.FILE_ATTRIBUTE, nil)
	second.record:SetAttribute(WalkRules.TO_ATTRIBUTE, matOf(1))
	second.record:SetAttribute(WalkRules.AT_ATTRIBUTE, Workspace:GetServerTimeNow())
	local worstStep, stepName = 0, ""
	for _ = 1, 50 do
		task.wait(0.1)
		look()
		local moved, name = drift(second.figure, second.built)
		if moved > worstStep then
			worstStep, stepName = moved, name
		end
	end
	ok(worstStep <= SLACK, `step up: {stepName} moved {string.format("%.2f", worstStep)} studs against its customer`)
	ok(near(second.figure:GetPivot(), matOf(1)), "step up: the customer did not reach the new place")
	local secondCat = second.figure:FindFirstChild(CounterRules.CAT_NAME)
	ok(secondCat ~= nil and secondCat:GetAttribute(CounterRules.PLACE_ATTRIBUTE) == 1, "step up: the cat kept its old place")

	-- a leave: the cat goes back into the carrier, in one piece
	second.record:SetAttribute("LineLeaving", true)
	second.config:SetAttribute(CounterRules.PLACE_ATTRIBUTE, nil)
	second.config.Name = CounterRules.PACKED_NAME
	second.config:SetAttribute(LineRecord.CAT_PACKED, true)
	second.record:SetAttribute(LineRecord.CALM, true)
	local carrier = second.figure:FindFirstChild("Carrier", true)
	local packed = carrier and carrier:FindFirstChild(CounterRules.PACKED_NAME)
	local seat = carrier and carrier:FindFirstChild("CatSeat", true)
	ok(second.figure:FindFirstChild(CounterRules.CAT_NAME) == nil, "leave: a cat stayed on the counter")
	ok(packed ~= nil, "leave: the cat is not in the carrier")
	ok(packed == nil or seat == nil or near(packed:GetPivot(), seat.WorldCFrame), "leave: the packed cat is not on the carrier's seat")
	ok(second.figure:GetAttribute("LineLeaving") == true, "leave: LineLeaving was not copied")
	second.record:Destroy()
	ok(second.figure.Parent == nil, "the figure stayed after its record went")

	-- a helper takes the cat: this device's cat is let go
	local third = line[3]
	third.config:Destroy()
	ok(third.figure:FindFirstChild(CounterRules.CAT_NAME) == nil, "hand-over: the cat can still be found on the counter")
	task.wait(LineRecord.HANDOVER_SECONDS + 0.2)
	ok(third.figure:FindFirstChild(LineRecord.GONE_NAME) == nil, "hand-over: the cat was never taken away")
	local moved, name = drift(third.figure, third.built)
	ok(moved <= SLACK, `hand-over: {name} moved {string.format("%.2f", moved)} studs against its customer`)

	-- (flatCustomers) a leave: the customer itself turns and walks off, whole, out of the line, and is gone at the end
	if flat then
		local fourth = line[4]
		local stood = fourth.figure:GetPivot()
		fourth.record:SetAttribute("LineLeaving", true)
		fourth.config:SetAttribute(CounterRules.PLACE_ATTRIBUTE, nil)
		fourth.config.Name = CounterRules.PACKED_NAME
		fourth.config:SetAttribute(LineRecord.CAT_PACKED, true)
		local built = offsets(fourth.figure)
		ok(Flat.walkOff(fourth.figure) == true, "walk off: the flat customer was not handed to its walk off")
		ok(not CollectionService:HasTag(fourth.figure, WalkRules.TAG), "walk off: the leaver is still tagged as a customer at a door")
		ok(not fourth.figure:IsDescendantOf(plot), "walk off: the leaver is still in the plot")
		fourth.record:Destroy()
		ok(fourth.figure.Parent ~= nil, "walk off: the leaver went with its record instead of walking off")
		local worst, worstPart = 0, ""
		for _ = 1, 15 do
			task.wait(0.1)
			if fourth.figure.Parent == nil then
				break
			end
			local d, n = drift(fourth.figure, built)
			if d > worst then
				worst, worstPart = d, n
			end
		end
		ok(worst <= SLACK, `walk off: {worstPart} moved {string.format("%.2f", worst)} studs against its customer`)
		ok(
			fourth.figure.Parent ~= nil and (fourth.figure:GetPivot().Position - stood.Position).Magnitude > 1,
			"walk off: the leaver did not walk away from its place"
		)
		task.wait(2)
		ok(fourth.figure.Parent == nil, "walk off: the leaver was never taken away")
	end

	-- The check itself: a customer put together the old way, its leg coming after the walk began, must show as split,
	-- or the checks above could pass on a broken customer too.
	do
		local sunnyAsset = assets:FindFirstChild("CleanACat_NPC_Customer_Sunny")
		local old = sunnyAsset:Clone()
		old:PivotTo(STREET)
		for _, part in old:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
			end
		end
		local built = offsets(old)
		local lateLeg = legOf(old)
		lateLeg.Parent = nil
		old:SetAttribute(WalkRules.TO_ATTRIBUTE, matOf(6))
		old:SetAttribute(WalkRules.AT_ATTRIBUTE, Workspace:GetServerTimeNow())
		-- in a plot with no records, as a customer the server built: the counter keeps those apart
		local oldPlot = Instance.new("Model")
		oldPlot.Name = "PlotOld"
		oldPlot.Parent = Workspace
		local oldHome = Instance.new("Folder")
		oldHome.Name = LineRecord.FIGURES
		oldHome.Parent = oldPlot
		old.Parent = oldHome
		CollectionService:AddTag(old, WalkRules.TAG)
		task.wait(1)
		lateLeg.Parent = old
		task.wait(0.5)
		local split = drift(old, built)
		ok(split > 1, `the check does not see a customer split the old way (its late leg is {string.format("%.2f", split)} studs off)`)
		Watch.take(false)
		Watch.look()
		local looks, splits, worst = Watch.take(false)
		ok(looks ~= nil and looks >= 1 and splits == 1, `the dev counter found {tostring(splits)} split customers where one was split the old way`)
		ok(worst ~= nil and worst >= 1, "the dev counter gave no distance for the split customer")
		oldPlot:Destroy()
	end

	-- 4. The late piece: a customer is not built until all of it is here ------------------------------------------------
	local sunny = assets:FindFirstChild(MODEL .. "Sunny")
	local leg = legOf(sunny)
	local late, _, lateExpected = recordFor(assets, 9, 4, Workspace:GetServerTimeNow())
	leg.Parent = nil -- still on its way to this device
	arrive(late, folder)
	ok(Line.figureOf(late) == nil, "late leg: the customer was built without its leg")
	task.wait(1)
	ok(Line.figureOf(late) == nil, "late leg: the customer was built without its leg after a second")
	leg.Parent = sunny -- it arrives
	task.wait(0.3)
	local lateFigure = Line.figureOf(late)
	ok(lateFigure ~= nil, "late leg: the customer was not built once the leg arrived")
	ok(lateFigure == nil or pieces(lateFigure) == lateExpected, "late leg: the customer is short of pieces")
	if lateFigure then
		local built = offsets(lateFigure)
		local worst, worstPart = 0, ""
		for _ = 1, 60 do
			task.wait(0.1)
			look()
			local d, n = drift(lateFigure, built)
			if d > worst then
				worst, worstPart = d, n
			end
		end
		ok(worst <= SLACK, `late leg: {worstPart} moved {string.format("%.2f", worst)} studs against its customer`)
		ok(near(lateFigure:GetPivot(), matOf(4)), "late leg: the customer did not reach its place")
	end

	-- the record of the cat that comes after its customer's record
	local waiting, waitingCat = recordFor(assets, 5, 5, Workspace:GetServerTimeNow())
	waitingCat.Parent = nil
	arrive(waiting, folder)
	ok(Line.figureOf(waiting) == nil, "late cat: the customer was built before its cat's record came")
	waitingCat.Parent = waiting
	task.wait(0.3)
	local waitingFigure = Line.figureOf(waiting)
	ok(
		waitingFigure ~= nil and waitingFigure:FindFirstChild(CounterRules.CAT_NAME) ~= nil,
		"late cat: the customer was not built with its cat once the record came"
	)

	-- a piece that never comes: built with what there is after the wait, never left invisible for good
	local short = recordFor(assets, 1, 6, Workspace:GetServerTimeNow())
	short:SetAttribute(LineRecord.PARTS, short:GetAttribute(LineRecord.PARTS) + 3)
	arrive(short, folder)
	ok(Line.figureOf(short) == nil, "short model: built at once though the record counts more pieces")
	task.wait(LineRecord.WAIT_SECONDS + 1)
	ok(Line.figureOf(short) ~= nil, "short model: never built, the customer would stay invisible")

	-- 5. The line is taken away ------------------------------------------------------------------------------------
	folder:Destroy()
	local left = 0
	for _, entry in line do
		if entry.figure.Parent ~= nil then
			left += 1
		end
	end
	ok(left == 0, `{left} figures stayed after the plot's records were taken away`)
	ok(plot:FindFirstChild(LineRecord.FIGURES) == nil, "the empty figures folder stayed in the plot")
	ok(#CollectionService:GetTagged(WalkRules.TAG) == 0, "a customer is still tagged after the line went")
end

-- The same with the server's own code writing the records (FigureService with localCustomers on): a line is shown,
-- served, left and handed to a helper through the calls SpaService makes, and this device's figures must follow.
local function serverLine()
	local Line = UIShim.require(CONTROLLERS .. "CustomerLineController")
	local FigureService = UIShim.require("ServerScriptService.Server.Services.FigureService")
	local SpaLayout = UIShim.require("ReplicatedStorage.Shared.SpaLayout")
	ReplicatedStorage:SetAttribute(SpaLayout.BIG_ATTRIBUTE, true)
	ReplicatedStorage:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, true)
	local plots = Instance.new("Folder")
	plots.Name = SpaLayout.PLOTS_FOLDER
	plots.Parent = Workspace
	local plot = Instance.new("Model")
	plot.Name = "Plot1"
	plot.Parent = plots
	local player = UIShim.player
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 1)

	-- every figure of the plot's line now, by its place
	local function shown()
		local out, count = {}, 0
		local records = plot:FindFirstChild(LineRecord.FOLDER)
		for _, record in (if records then records:GetChildren() else {}) do
			local place = record:GetAttribute("LinePlace")
			if record:GetAttribute("LineLeaving") ~= true and type(place) == "number" then
				out[place] = { record = record, figure = Line.figureOf(record) }
				count += 1
			end
		end
		return out, count
	end
	-- runs the clock `seconds` and returns the furthest any part of any figure moved against its customer
	local function watch(seconds, label)
		local built = {}
		for _, entry in shown() do
			if entry.figure then
				built[entry.figure] = offsets(entry.figure, true)
			end
		end
		-- (counterSeat, issue 1595) a cat that sits on the counter stays on the straight line from where it sat to
		-- its spot through its customer's walk: it never swings out round the customer's pivot
		local seatOn = LiveFlags.isOn("counterSeat")
		local hopOn = LiveFlags.isOn("counterHop")
		local sat = {}
		local function offLine(figure)
			local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
			local at = cat and cat:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE)
			local ready = cat and cat:GetAttribute(CounterRules.READY_ATTRIBUTE)
			if not cat or typeof(at) ~= "CFrame" or not CounterRules.settled(ready, Workspace:GetServerTimeNow()) then
				sat[figure] = nil
				return 0
			end
			local here = cat:GetPivot().Position
			local was = sat[figure]
			if was == nil or was.cat ~= cat or (was.at.Position - at.Position).Magnitude > 1e-3 then
				sat[figure] = { cat = cat, at = at, from = here }
				return 0
			end
			local line = at.Position - was.from
			local along = if line.Magnitude < 1e-6 then 0 else math.clamp((here - was.from):Dot(line) / line:Dot(line), 0, 1)
			local off = here - (was.from + line * along)
			-- (switch counterHop, issue 1725) Motion-FX's hop lifts the cat straight up, at most CounterHop.HOP: only
			-- a sideways swing, or a lift past the hop, leaves the line
			if hopOn and off.Y >= 0 and off.Y <= 0.7 + 1e-3 then
				off = Vector3.new(off.X, 0, off.Z)
			end
			return off.Magnitude
		end
		for figure in built do
			offLine(figure)
		end
		local worst, name = 0, ""
		local swung = 0
		for _ = 1, math.ceil(seconds / 0.1) do
			task.wait(0.1)
			look()
			for figure, was in built do
				if figure.Parent ~= nil then
					local moved, part = drift(figure, was)
					if moved > worst then
						worst, name = moved, part
					end
					swung = math.max(swung, offLine(figure))
				end
			end
		end
		ok(worst <= SLACK, `{label}: {name} moved {string.format("%.2f", worst)} studs against its customer`)
		if seatOn then
			ok(swung <= 0.1, `{label}: a counter cat left the counter line by {string.format("%.2f", swung)} studs as its customer walked`)
		end
	end
	-- every customer stands where its record says, with its cat on its spot of the counter
	local function settled(label)
		for place, entry in shown() do
			local figure = entry.figure
			local to = entry.record:GetAttribute(WalkRules.TO_ATTRIBUTE) or entry.record:GetAttribute(LineRecord.SPOT)
			ok(figure ~= nil and near(figure:GetPivot(), to), `{label}: the customer at place {place} is not at its place`)
			local cat = figure and figure:FindFirstChild(CounterRules.CAT_NAME)
			local at = cat and cat:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE)
			if cat and at then
				ok(near(cat:GetPivot(), at), `{label}: the cat at place {place} is not on its spot of the counter`)
			end
		end
	end

	local kinds = { "Muffin", "Cotton", "Inky", "Tux", "Muffin", "Cotton" }
	FigureService.setDirt(player, { 1, 2, 3, 4, 1, 2 })

	-- A new server (issue 1579, the whole line blinked): its switches arrive one after another before its first read
	-- is marked done. Nothing may be drawn until then, the read draws the line once, and switches that change
	-- together afterwards build it again once, not once each.
	FigureService.Start()
	-- how many times the server put a whole line in the plot
	local lines = 0
	plot.ChildAdded:Connect(function(child)
		if child.Name == LineRecord.FOLDER then
			lines += 1
		end
	end)
	-- how many customers of the plot's line are new since the last count
	local known = {}
	local function fresh()
		local new = 0
		local folder = plot:FindFirstChild(LineRecord.FOLDER)
		for _, record in (if folder then folder:GetChildren() else {}) do
			if not known[record] then
				known[record] = true
				new += 1
			end
		end
		return new
	end
	-- a stand-in line in an empty plot (StreetLoadService's street check): a fresh redraw must put it back
	local plot2 = Instance.new("Model")
	plot2.Name = "Plot2"
	plot2.Parent = plots
	local function standIn()
		return plot2:FindFirstChild(LineRecord.FOLDER) or plot2:FindFirstChild("Customers")
	end
	local arriving = {}
	for _, flag in { LineRecord.FLAG, LineRecord.FLAT_FLAG, CounterRules.FLAG, CounterRules.CRATE_FLAG } do
		if LiveFlags.isOn(flag) then
			table.insert(arriving, flag)
			ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. flag, false)
		end
	end
	ReplicatedStorage:SetAttribute(LiveFlags.READ_ATTRIBUTE, nil)
	FigureService.showQueue(player, kinds)
	for _, flag in arriving do
		task.wait(0.1)
		ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. flag, true)
	end
	task.wait(0.2)
	ok(
		plot:FindFirstChild(LineRecord.FOLDER) == nil and plot:FindFirstChild("Customers") == nil,
		"new server: a line was in the plot before the switches were read"
	)
	ReplicatedStorage:SetAttribute(LiveFlags.READ_ATTRIBUTE, true)
	task.wait(0.2)
	local _, lineCount = shown()
	local made = fresh()
	ok(lineCount >= 3 and made == lineCount, `new server: {made} customers were drawn for a line of {lineCount} at the read`)
	ok(lines == 1, `new server: the line was put in the plot {lines} times by the time the switches were read`)
	for _, flag in arriving do
		ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. flag, false)
	end
	for _, flag in arriving do
		ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. flag, true)
	end
	task.wait(0.2)
	made = fresh()
	local _, after = shown()
	ok(
		made == lineCount and after == lineCount,
		`switch burst: {made} customers were drawn and {after} stand in a line of {lineCount} after {#arriving} switches changed together`
	)
	ok(lines == 2, `switch burst: the line was put in the plot {lines - 1} times when {#arriving} switches changed together`)
	FigureService.drawSlot(2, kinds)
	task.wait(0.2)
	ok(standIn() ~= nil, "stand-in: no line was drawn in the empty plot")
	local standInWas = standIn()
	ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. CounterRules.FLAG, false)
	ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. CounterRules.FLAG, true)
	task.wait(0.2)
	ok(
		standIn() ~= nil and standIn() ~= standInWas,
		"stand-in: a fresh redraw took the empty plot's line away and did not put it back"
	)
	FigureService.clearSlot(2)
	ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. CounterRules.FLAG, false)
	ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. CounterRules.FLAG, true)
	task.wait(0.2)
	ok(standIn() == nil, "stand-in: a cleared stand-in line came back on a fresh redraw")
	fresh()
	lines = 2
	-- a redraw that changes nothing keeps every customer (the same queue shown again)
	FigureService.showQueue(player, kinds)
	task.wait(0.2)
	made = fresh()
	ok(made == 0 and lines == 2, `same queue: {made} customers were drawn again`)
	FigureService.trimDrawn(player)
	local records = plot:FindFirstChild(LineRecord.FOLDER)
	ok(records ~= nil, "server: no records were written with localCustomers on")
	if records == nil then
		return
	end
	local sent = 0
	for _, item in records:GetDescendants() do
		if not item:IsA("Configuration") then
			sent += 1
		end
	end
	ok(sent == 0, `server: {sent} instances that are not records would reach every device`)
	local first, count = shown()
	ok(count >= 3, `server: {count} customers in a line of {#kinds}`)
	for place, entry in first do
		ok(entry.figure ~= nil, `server: the customer at place {place} was not built on this device`)
		local cat = entry.figure and entry.figure:FindFirstChild(CounterRules.CAT_NAME)
		ok(cat ~= nil, `server: the customer at place {place} has no cat for the counter`)
	end
	watch(16, "server, walk in")
	settled("server, walk in")
	for place, entry in shown() do
		local cat = entry.figure and entry.figure:FindFirstChild(CounterRules.CAT_NAME)
		ok(
			cat ~= nil and cat:GetAttribute(DirtRules.ATTRIBUTE) == ({ 1, 2, 3, 4, 1, 2 })[place],
			`server: the cat at place {place} does not show its own dirt`
		)
	end

	-- the front customer is served: they go, everyone steps up, a new one walks in
	local front = first[1]
	local second = first[2]
	-- (flatCustomers, switch ownerPickup) the player asked for the front cat: its owner waits by the door as a second,
	-- fresh figure once the server takes theirs away
	local OwnerPickup = if flat then UIShim.require(SPA .. "OwnerPickup") else nil
	local stood = front.figure and front.figure:GetPivot()
	if OwnerPickup and front.figure then
		OwnerPickup.expect(1)
	end
	FigureService.served(player, kinds[1])
	kinds = { "Cotton", "Inky", "Tux", "Muffin", "Cotton", "Inky" }
	FigureService.showQueue(player, kinds)
	task.wait(0.2)
	ok(front.figure == nil or front.figure.Parent == nil, "serve: the served customer's figure stayed")
	if OwnerPickup and stood then
		local Flat = UIShim.require(SPA .. "FlatFigures")
		local waits = Workspace:FindFirstChild(OwnerPickup.FOLDER_NAME)
		local owner = waits and waits:FindFirstChildWhichIsA("Model")
		ok(owner ~= nil, "owner: no owner waits by the door for the cat that was taken")
		if owner then
			ok(Flat.has(owner), "owner: the waiting owner is not drawn as a flat customer")
			ok(owner:FindFirstChild("Carrier") ~= nil, "owner: the waiting owner has no carrier")
			local built = offsets(owner)
			local worst, worstPart = 0, ""
			for _ = 1, 20 do
				task.wait(0.1)
				local d, n = drift(owner, built)
				if d > worst then
					worst, worstPart = d, n
				end
			end
			ok(worst <= SLACK, `owner: {worstPart} moved {string.format("%.2f", worst)} studs against the waiting owner`)
			if OwnerPickup.waitsLeft() then
				-- (waitLeft) they walk to the waiting area instead of stepping aside: off the line either way
				ok((owner:GetPivot().Position - stood.Position).Magnitude > 1, "owner: the waiting owner did not leave the line for the waiting area")
			else
				ok(near(owner:GetPivot(), OwnerPickup.asideAt(stood, 1)), "owner: the waiting owner did not step aside off the line")
			end
		end
	end
	watch(12, "serve, step up")
	settled("serve, step up")
	local after, afterCount = shown()
	ok(afterCount == count, `serve: the line went from {count} customers to {afterCount}`)
	ok(second.figure ~= nil and after[1] ~= nil and after[1].figure == second.figure, "serve: the second customer did not step up as the same figure")

	-- the customer at place 2 leaves unserved: their cat goes back in the carrier and they go
	local leaver = after[2]
	FigureService.left(player, 2, true)
	if leaver and leaver.figure then
		ok(leaver.figure:GetAttribute("LineLeaving") == true, "leave: the figure was not told its customer leaves")
		ok(leaver.figure:FindFirstChild(CounterRules.CAT_NAME) == nil, "leave: the leaver's cat stayed on the counter")
		local carrier = leaver.figure:FindFirstChild("Carrier", true)
		ok(carrier ~= nil and carrier:FindFirstChild(CounterRules.PACKED_NAME) ~= nil, "leave: the leaver's cat is not in their carrier")
	end
	kinds = { "Cotton", "Tux", "Muffin", "Cotton", "Inky", "Tux" }
	FigureService.showQueue(player, kinds)
	watch(12, "leave, step up")
	settled("leave, step up")
	ok(leaver == nil or leaver.figure == nil or leaver.figure.Parent == nil, "leave: the leaver's figure stayed")

	-- a helper takes the front cat: the server's cat is on the spot, this device's is let go
	local now = shown()
	local helped = now[1]
	local cat, at = FigureService.handOver(player, 1)
	ok(cat ~= nil and at ~= nil and near(cat:GetPivot(), at), "hand-over: the server gave the helper no cat on the counter")
	task.wait(LineRecord.HANDOVER_SECONDS + 0.2)
	if helped and helped.figure then
		ok(helped.figure:FindFirstChild(CounterRules.CAT_NAME) == nil, "hand-over: this device kept its own cat on the counter")
		ok(helped.figure:FindFirstChild(LineRecord.GONE_NAME) == nil, "hand-over: this device's cat was never taken away")
	end
	FigureService.left(player, 1)
	kinds = { "Tux", "Muffin", "Cotton", "Inky", "Tux", "Muffin" }
	FigureService.showQueue(player, kinds)
	watch(12, "hand-over, step up")
	settled("hand-over, step up")

	-- (switch helperReach, issues 4194 and 4195) helpers a second apart, as WorkerService's tick sends them. Before,
	-- the second took the new front customer's cat while that customer still stood a place back, and its copy was put
	-- on the front spot inside the first helper's cat (three takes, three cats 0.00 studs apart). A helper now leaves
	-- a cat alone until its customer stands at their place, and the cat they walk to is the one this device shows.
	local spare = { "Cotton", "Inky", "Tux" }
	for take = 1, 3 do
		local waited = 0
		while not FigureService.standing(player, 1) and waited < 12 do
			task.wait(0.1)
			look()
			waited += 0.1
		end
		ok(FigureService.standing(player, 1), `helpers, take {take}: the front customer never stood at their place`)
		local front = shown()[1]
		local mine = front and front.figure and front.figure:FindFirstChild(CounterRules.CAT_NAME)
		local spot = FigureService.reachSpot(player, 1)
		ok(spot ~= nil and mine ~= nil, `helpers, take {take}: no cat on the counter for the helper to walk to`)
		if spot and mine then
			local off = (mine:GetPivot().Position - spot.Position).Magnitude
			ok(off <= 0.1, `helpers, take {take}: the helper walks to a spot {string.format("%.2f", off)} studs from the cat this device shows`)
		end
		local held = FigureService.handOver(player, 1)
		if held then
			held:Destroy() -- in the helper's arms from this moment (SpaService.takeClaimed)
		end
		FigureService.left(player, 1)
		table.remove(kinds, 1)
		table.insert(kinds, spare[take])
		FigureService.showQueue(player, kinds)
		task.wait(1)
		ok(
			not FigureService.standing(player, 1),
			`helpers, take {take}: a second after a take the new front customer already counts as standing at the front`
		)
	end
	watch(12, "helpers, step up")
	settled("helpers, step up")

	-- the line is taken away
	FigureService.clearSlot(1)
	ok(plot:FindFirstChild(LineRecord.FOLDER) == nil, "clear: the records stayed")
	ok(plot:FindFirstChild(LineRecord.FIGURES) == nil, "clear: this device's figures stayed")
end

-- (switch waitIdles, issue 4697) Every townsfolk look, the winter ones included, waits on a seat for a long time under
-- the game's own WaitIdle. Whenever it has headphones on, no flat piece of its head (a hat, a crown) may come up to
-- the band's top where the band runs: the two would cut through each other and flicker. A look with nothing on its
-- head must still get them, so the act is not simply gone.
local BARE = { Bea = true, Mo = true, Pip = true, Rae = true, Theo = true }
local HEADPHONES = 5 -- parts in the prop; the phone has 4
local WAIT_SECONDS = 900
local function headphones()
	local Figure = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Effects.CustomerFigure")
	local WaitIdle = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Effects.WaitIdle")
	WaitIdle.start(function() -- binds once; EffectsController does this in the game
		return LiveFlags.isOn(WaitIdle.FLAG)
	end)
	local looks = 0
	for _, base in ReplicatedStorage.Assets:GetChildren() do
		local look = string.match(base.Name, "^CleanACat_NPC_Townsfolk_(%w+)$")
		if look == nil then
			continue
		end
		looks += 1
		local model = base:Clone()
		model.Parent = Workspace
		local figure = Figure.build(model, looks / 17)
		figure.sit = 1
		local wore, clash = false, nil
		for step = 0, WAIT_SECONDS * 2 do
			Figure.acting(figure, step / 2, false)
			local prop = model:FindFirstChild("WaitProp")
			if prop == nil or #prop:GetChildren() ~= HEADPHONES or wore then
				continue
			end
			wore = true
			local band = nil
			for _, part in prop:GetChildren() do
				if band == nil or part.Position.Y > band.Position.Y then
					band = part
				end
			end
			local top = band.Position.Y + band.Size.Y / 2
			for i, part in figure.parts do
				if figure.owner[i] ~= model or part:GetAttribute("Piece") ~= "Head" or part.Shape == Enum.PartType.Ball then
					continue
				end
				local at, size = part.CFrame, part.Size
				local up = math.abs(at.RightVector.Y) * size.X + math.abs(at.UpVector.Y) * size.Y + math.abs(at.LookVector.Y) * size.Z
				if at.Position.Y + up / 2 > top - 0.01 then
					clash = part
				end
			end
		end
		ok(clash == nil, `headphones: {look} wears them through a piece {clash and tostring(clash.Size)} on its head`)
		if BARE[look] then
			ok(wore, `headphones: {look} has nothing on its head and never put them on in {WAIT_SECONDS} seconds`)
		end
		Figure.destroy(figure)
	end
	ok(looks >= 15, `headphones: only {looks} townsfolk looks found`)
end

return {
	run = function()
		run()
		serverLine()
		if flat then
			headphones()
		end
		-- the dev game's own counter over everything above: every customer this device built, at every sample
		local looks, splits, worst = Watch.take(true)
		ok(looks ~= nil and looks > 300, `the dev counter measured only {tostring(looks)} customers`)
		if flat then
			ok(
				worstLoose <= TIGHT,
				`flat customers: {looseName} came {string.format("%.3f", worstLoose)} studs loose from its piece, its joint or the hand`
			)
		end
		ok(splits == 0, `the dev counter found {tostring(splits)} customers built on this device split (worst part {tostring(worst)} studs out of reach)`)
	end,
	report = function()
		return checks, table.concat(failures, "\n")
	end,
}
