--!strict
-- CustomerLineController: builds every customer at a door on this device, whole (switch localCustomers, issue 1579).
--
-- Derek, 2026-12-03, from the published dev game: "MASSIVE ISSUES WITH CUSTOMER MODELS STILL ... completely rework
-- all our walking/animations/models". A customer the server built reached a device piece by piece, and the walk
-- moved only the pieces that were there yet, so a leg, an arm or the carrier stayed behind (LineRecord has the full
-- story). With the switch on the server sends no customer parts at all. FigureService writes one small record per
-- customer under the plot (LineRecord.FOLDER); this builds the customer from it with Spa/LineFigure, out of the
-- world, and parents the finished figure into the plot's "Customers" folder, which only this device has. Only then is
-- the figure tagged WalkRules.TAG, so the walk, the poses, the crate, the cards and the take prompt (which all start
-- from that tag or from that folder) never see half a customer.
--
-- After that the record stays the truth: every change to it (a new place, a new walk, the heart bar, leaving) is
-- copied onto the figure as it comes, in the order the server made it, and the figure goes when its record goes.
-- The cat on the counter is this device's own too: packed into the carrier for a leave, let go when a helper takes
-- it (the server then shows the helper's cat on the same spot).
-- The device never asks for anything here and sends nothing: no remote.
--
-- (switch flatCustomers, step two) When the record names a flat customer, Spa/FlatFigures takes the built figure
-- before it is tagged and is the only thing that draws it from then on. A flat customer handed to its walk off
-- (FlatFigures.walkOff) destroys itself at the end of it, so it is not destroyed here when its record goes.
--
-- API (for the fake game's check; the game itself only needs Start)
--   CustomerLineController.adopt(record)             starts building `record`'s customer once its models are in
--   CustomerLineController.drop(record)              takes its customer away
--   CustomerLineController.figureOf(record) -> Model?  the customer built for `record`, nil until it is shown
--   CustomerLineController.twinOf(figure) -> Model?    a second, fresh build of the customer `figure` is (not
--                                                      parented, unposed), nil when `figure` is not from a record
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local IdleRules = require(Shared:WaitForChild("IdleRules"))
local LineRecord = require(Shared:WaitForChild("LineRecord"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))

local FlatFigures = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("FlatFigures"))
local LineFigure = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("LineFigure"))

local POLL_SECONDS = 0.1 -- how often a record whose models are still arriving is looked at again

local CustomerLineController = {}

type Entry = {
	record: Instance,
	figure: Model?,
	cat: Model?, -- this device's cat on the counter, while it is the record's
	catRecord: Instance?,
	connections: { RBXScriptConnection },
	catConnections: { RBXScriptConnection },
	gone: boolean,
}

local entries: { [Instance]: Entry } = {}
local homes: { [Instance]: Folder } = {} -- plot -> this device's folder of figures in it

local function homeIn(plot: Instance): Folder
	local home: Folder? = homes[plot]
	if home and home.Parent == plot then
		return home
	end
	local made = Instance.new("Folder")
	made.Name = LineRecord.FIGURES
	made.Parent = plot
	homes[plot] = made
	return made
end

local function disconnectAll(connections: { RBXScriptConnection })
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

-- The cat's record changed: the cat this device built follows.
local function onCatAttribute(entry: Entry, config: Instance, name: string)
	local figure = entry.figure
	local cat = entry.cat
	if figure == nil or cat == nil or entry.catRecord ~= config then
		return
	end
	local value = config:GetAttribute(name)
	if name == LineRecord.CAT_PACKED then
		if value == true then
			LineFigure.pack(figure) -- its leaving customer has it back in the carrier
			FlatFigures.refit(figure) -- (flatCustomers) the packed cat rides the arm with the carrier
		end
	elseif LineRecord.copied(name) and cat.Parent ~= nil then
		cat:SetAttribute(name, value)
	end
end

local function watchCat(entry: Entry, config: Instance, cat: Model?)
	disconnectAll(entry.catConnections)
	entry.catRecord = config
	entry.cat = cat
	table.insert(
		entry.catConnections,
		config.AttributeChanged:Connect(function(name: string)
			onCatAttribute(entry, config, name)
		end)
	)
end

-- A helper took the cat (FigureService.handOver): the server shows the helper's own cat on the same spot, and this
-- one goes a moment later, so the counter is never seen empty in between.
local function letCatGo(entry: Entry)
	local cat = entry.cat
	disconnectAll(entry.catConnections)
	entry.cat = nil
	entry.catRecord = nil
	if cat == nil or cat.Name ~= CounterRules.CAT_NAME then
		return -- none built, or already back in the carrier
	end
	cat.Name = LineRecord.GONE_NAME
	cat:SetAttribute(CounterRules.PLACE_ATTRIBUTE, nil)
	IdleRules.mark(cat, nil, false)
	task.delay(LineRecord.HANDOVER_SECONDS, function()
		if cat.Parent then
			cat:Destroy()
		end
	end)
end

local function onAttribute(entry: Entry, name: string)
	local figure = entry.figure
	if figure == nil then
		return
	end
	local value = entry.record:GetAttribute(name)
	if name == LineRecord.SPARE_GONE then
		if value == true then
			LineFigure.dropSpare(figure)
			FlatFigures.refit(figure)
		end
	elseif name == LineRecord.DIRT then
		LineFigure.trim(figure, value)
	elseif name == LineRecord.CALM then
		if value == true then
			IdleRules.clearIn(figure)
		end
	elseif LineRecord.copied(name) then
		figure:SetAttribute(name, value)
	end
end

function CustomerLineController.drop(record: Instance)
	local entry = entries[record]
	if entry == nil then
		return
	end
	entries[record] = nil
	entry.gone = true
	disconnectAll(entry.connections)
	disconnectAll(entry.catConnections)
	local figure = entry.figure
	entry.figure = nil
	if figure then
		-- a flat customer that walks off is destroyed by its walk off, and is out of the plot already
		if not FlatFigures.leaves(figure) and not FlatFigures.destroy(figure) then
			figure:Destroy()
		end
		-- an empty folder goes too: with the switch off again the server's own "Customers" folder is the only one
		for plot, known in homes do
			if #known:GetChildren() == 0 then
				homes[plot] = nil
				known:Destroy()
			end
		end
	end
end

-- Builds `entry`'s customer and shows it, in one go: no wait between the build and the tag.
local function show(entry: Entry, assets: Instance)
	local record = entry.record
	local folder = record.Parent
	local plot = if folder then folder.Parent else nil
	if plot == nil then
		return
	end
	local figure = LineFigure.build(record, assets)
	if figure == nil then
		return
	end
	entry.figure = figure
	local config = LineFigure.catRecord(record)
	if config then
		local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
		watchCat(entry, config, if cat and cat:IsA("Model") then cat :: Model else nil)
	end
	table.insert(
		entry.connections,
		record.AttributeChanged:Connect(function(name: string)
			onAttribute(entry, name)
		end)
	)
	table.insert(
		entry.connections,
		record.ChildAdded:Connect(function(child: Instance)
			-- a cat record that came after its customer's: built from where the figure stands now
			if
				entry.catRecord == nil
				and entry.figure == figure
				and child:IsA("Configuration")
				and child:GetAttribute(LineRecord.CAT_ASSET) ~= nil
			then
				watchCat(entry, child, LineFigure.addCat(figure, record, child, assets))
			end
		end)
	)
	table.insert(
		entry.connections,
		record.ChildRemoved:Connect(function(child: Instance)
			if child == entry.catRecord then
				letCatGo(entry)
			end
		end)
	)
	figure.Parent = homeIn(plot)
	-- (flatCustomers) drawn once, whole, where it stands; from here on only FlatFigures writes to it
	local look = record:GetAttribute("LineLook")
	FlatFigures.adopt(figure, if type(look) == "number" then look else nil)
	-- last: the walk, the poses, the cards and the prompts start from this tag, on a figure that is all there
	CollectionService:AddTag(figure, WalkRules.TAG)
end

function CustomerLineController.adopt(record: Instance)
	if entries[record] or not record:IsA("Configuration") then
		return
	end
	local entry: Entry = {
		record = record,
		figure = nil,
		cat = nil,
		catRecord = nil,
		connections = {},
		catConnections = {},
		gone = false,
	}
	entries[record] = entry
	table.insert(
		entry.connections,
		record.AncestryChanged:Connect(function()
			if not record:IsDescendantOf(Workspace) then
				CustomerLineController.drop(record)
			end
		end)
	)
	task.spawn(function()
		local assets = ReplicatedStorage:WaitForChild("Assets")
		local started = os.clock()
		-- a model the server just brought back (AssetStashService) or a record's cat can still be on its way: wait
		-- until all of it is here, so the customer is built whole. Past WAIT_SECONDS it is built with what there is.
		while not entry.gone do
			if LineFigure.ready(record, assets) then
				break
			end
			if
				os.clock() - started >= LineRecord.WAIT_SECONDS
				and LineFigure.possible(record, assets)
			then
				break
			end
			task.wait(POLL_SECONDS)
		end
		if not entry.gone then
			show(entry, assets)
		end
	end)
end

function CustomerLineController.figureOf(record: Instance): Model?
	local entry = entries[record]
	return if entry then entry.figure else nil
end

function CustomerLineController.twinOf(figure: Model): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if assets == nil then
		return nil
	end
	for record, entry in entries do
		if entry.figure == figure then
			return LineFigure.build(record, assets)
		end
	end
	return nil
end

function CustomerLineController.Init(_controllers: { [string]: any }) end

function CustomerLineController.Start()
	CollectionService:GetInstanceAddedSignal(LineRecord.TAG):Connect(CustomerLineController.adopt)
	CollectionService:GetInstanceRemovedSignal(LineRecord.TAG):Connect(CustomerLineController.drop)
	for _, record in CollectionService:GetTagged(LineRecord.TAG) do
		CustomerLineController.adopt(record)
	end
end

return CustomerLineController
