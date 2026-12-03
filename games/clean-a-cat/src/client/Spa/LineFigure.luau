--!strict
-- LineFigure: builds one customer on this device from its record (switch localCustomers, issue 1579; LineRecord).
--
-- The same tree FigureService's townsfolkFor builds on the server, made here in one go from the models in
-- ReplicatedStorage.Assets: the customer at the record's spot, the carrying arm turned out, the carrier on the Grip
-- with its cat inside, and the cat on the counter. Every part is anchored and none collides. Nothing here is
-- parented into the world: Controllers/CustomerLineController parents the finished figure, so a device never sees
-- half a customer, and no later PivotTo can leave a piece behind.
--
-- (switch flatCustomers, step two) A flat customer (CleanACat_NPC_Townsfolk_<Name>, attribute Flat: every part a
-- direct child) is drawn by Motion-FX's CustomerFigure, which also holds the carrying arm out. So no arm is turned
-- here: the carrier and the cat on the counter go straight under the figure, and the carrier is laid so that it hangs
-- upright from the hand once the arm is held out (layForArm). Spa/FlatFigures then attaches it to that arm.
-- No events and no waits, so the fake game checks it (tools/cloudcheck/linecheck.mjs).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local IdleRules = require(Shared:WaitForChild("IdleRules"))
local LineRecord = require(Shared:WaitForChild("LineRecord"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local CARRIER_NAME = "Carrier"
local DEFAULT_CAT_SCALE = 0.8 -- a carrier with no CatScale, as FigureService

local LineFigure = {}

local function setAll(model: Instance)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local part = descendant :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
end

local function modelNamed(assets: Instance, name: unknown): Model?
	local wanted = LineRecord.name(name)
	local found = if wanted then assets:FindFirstChild(wanted) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

-- Whether the model `name` is in `assets` with all `need` pieces. A record that names no model needs none.
local function arrived(assets: Instance, name: unknown, need: unknown): boolean
	if LineRecord.name(name) == nil then
		return true
	end
	local model = modelNamed(assets, name)
	return model ~= nil and LineRecord.whole(#model:GetDescendants(), need)
end

local function copyAttributes(from: Instance, to: Instance)
	for name, value in from:GetAttributes() do
		if LineRecord.copied(name) then
			to:SetAttribute(name, value)
		end
	end
end

-- The record of the cat on the counter under customer record `record`, or nil (none, or handed to a helper).
function LineFigure.catRecord(record: Instance): Instance?
	for _, child in record:GetChildren() do
		if child:IsA("Configuration") and child:GetAttribute(LineRecord.CAT_ASSET) ~= nil then
			return child
		end
	end
	return nil
end

-- Whether everything `record` names has fully arrived on this device, so the customer can be built whole.
function LineFigure.ready(record: Instance, assets: Instance): boolean
	if
		not arrived(
			assets,
			record:GetAttribute(LineRecord.ASSET),
			record:GetAttribute(LineRecord.PARTS)
		)
		or not arrived(
			assets,
			record:GetAttribute(LineRecord.CARRIER),
			record:GetAttribute(LineRecord.CARRIER_PARTS)
		)
		or not arrived(
			assets,
			record:GetAttribute(LineRecord.CARRIER_CAT),
			record:GetAttribute(LineRecord.CARRIER_CAT_PARTS)
		)
	then
		return false
	end
	local cat = LineFigure.catRecord(record)
	if cat == nil then
		return record:GetAttribute(LineRecord.HAS_CAT) ~= true
	end
	return arrived(
		assets,
		cat:GetAttribute(LineRecord.CAT_ASSET),
		cat:GetAttribute(LineRecord.CAT_PARTS)
	)
end

-- Whether `record` can be built at all: its customer's model is there, whole or not.
function LineFigure.possible(record: Instance, assets: Instance): boolean
	return modelNamed(assets, record:GetAttribute(LineRecord.ASSET)) ~= nil
		and LineRecord.frame(record:GetAttribute(LineRecord.SPOT)) ~= nil
end

local function carrierOf(figure: Instance): Instance?
	return figure:FindFirstChild(CARRIER_NAME, true)
end

-- The cats of `figure` that show dirt: the one on the counter and the carrier's own.
local function dirtyCats(figure: Instance): { Instance }
	local cats: { Instance } = {}
	local onCounter = figure:FindFirstChild(CounterRules.CAT_NAME)
	if onCounter then
		table.insert(cats, onCounter)
	end
	local carrier = carrierOf(figure)
	if carrier then
		for _, child in carrier:GetChildren() do
			if child:IsA("Model") and CounterRules.isCarrierCat(child.Name) then
				table.insert(cats, child)
			end
		end
	end
	return cats
end

-- (switch counterDirt) Trims the figure's cats to dirt `level`, once each, as FigureService's trimCats does.
function LineFigure.trim(figure: Instance, level: unknown)
	local dirt = DirtRules.levelOf(level)
	if dirt == nil then
		return
	end
	for _, cat in dirtyCats(figure) do
		if cat:GetAttribute(DirtRules.ATTRIBUTE) == nil then
			DirtRules.trim(cat, dirt)
			cat:SetAttribute(DirtRules.ATTRIBUTE, dirt)
		end
	end
end

-- (switch carrierOneCat) Takes the carrier's own cat out of the figure's carrier.
function LineFigure.dropSpare(figure: Instance)
	local carrier = carrierOf(figure)
	if carrier == nil then
		return
	end
	for _, child in carrier:GetChildren() do
		if child:IsA("Model") and CounterRules.isCarrierCat(child.Name) then
			child:Destroy()
		end
	end
end

-- A leaving customer's cat goes off the counter back into their carrier, as FigureService's packCat does.
function LineFigure.pack(figure: Instance)
	local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
	if cat == nil or not cat:IsA("Model") then
		return
	end
	local carrier = carrierOf(figure)
	local seat = if carrier then carrier:FindFirstChild("CatSeat", true) else nil
	if carrier == nil or seat == nil or not seat:IsA("Attachment") then
		cat:Destroy()
		return
	end
	local scale = carrier:GetAttribute("CatScale")
	local model = cat :: Model
	model:ScaleTo(if type(scale) == "number" and scale > 0 then scale else DEFAULT_CAT_SCALE)
	model:PivotTo((seat :: Attachment).WorldCFrame)
	model:SetAttribute(CounterRules.PLACE_ATTRIBUTE, nil)
	IdleRules.mark(model, nil, false)
	model.Name = CounterRules.PACKED_NAME
	model.Parent = carrier
end

-- The cat on the counter for cat record `config`, built into `figure` (the customer of `record`). It is placed from
-- where the figure stands now as the record places it from where the customer was put, so a cat that comes after the
-- walk began still rides with its customer. Nil when its model is not there.
function LineFigure.addCat(
	figure: Model,
	record: Instance,
	config: Instance,
	assets: Instance
): Model?
	local base = modelNamed(assets, config:GetAttribute(LineRecord.CAT_ASSET))
	if base == nil then
		return nil
	end
	local cat = base:Clone() :: Model
	cat.Name = CounterRules.CAT_NAME
	cat:ScaleTo(CounterRules.CAT_SCALE)
	local spot = LineRecord.frame(record:GetAttribute(LineRecord.SPOT))
	local at = LineRecord.frame(config:GetAttribute(LineRecord.CAT_AT))
	cat:PivotTo(
		if spot and at then figure:GetPivot() * spot:ToObjectSpace(at) else figure:GetPivot()
	)
	setAll(cat)
	copyAttributes(config, cat)
	cat.Parent = figure
	LineFigure.trim(figure, record:GetAttribute(LineRecord.DIRT))
	if config:GetAttribute(LineRecord.CAT_PACKED) == true then
		LineFigure.pack(figure)
	end
	return cat
end

-- The carrier `record` names, hung on `grip` (the figure's hand) by its own Grip, door to the front, its cat inside.
local function carrierFor(
	figure: Model,
	grip: Attachment,
	record: Instance,
	assets: Instance
): Model?
	local base = modelNamed(assets, record:GetAttribute(LineRecord.CARRIER))
	if base == nil then
		return nil
	end
	local carrier = base:Clone() :: Model
	carrier.Name = CARRIER_NAME
	local own = carrier:FindFirstChild("Grip", true)
	if own == nil or not own:IsA("Attachment") then
		carrier:Destroy()
		return nil
	end
	local gripLocal = carrier:GetPivot():PointToObjectSpace((own :: Attachment).WorldPosition)
	carrier:PivotTo(
		CFrame.new(grip.WorldPosition) * figure:GetPivot().Rotation * CFrame.new(-gripLocal)
	)
	setAll(carrier)
	local seat = carrier:FindFirstChild("CatSeat", true)
	local catBase = if record:GetAttribute(LineRecord.SPARE_GONE) == true
		then nil
		else modelNamed(assets, record:GetAttribute(LineRecord.CARRIER_CAT))
	if catBase and seat and seat:IsA("Attachment") then
		local copy = catBase:Clone() :: Model
		local scale = carrier:GetAttribute("CatScale")
		copy:ScaleTo(if type(scale) == "number" and scale > 0 then scale else DEFAULT_CAT_SCALE)
		copy:PivotTo((seat :: Attachment).WorldCFrame)
		setAll(copy)
		IdleRules.mark(
			copy,
			"carrier",
			LiveFlags.isOn(IdleRules.FLAG) and record:GetAttribute(LineRecord.CALM) ~= true
		)
		copy.Parent = carrier
	end
	return carrier
end

-- (flatCustomers) CustomerFigure turns the carrying arm out about its shoulder by the figure's CarryArmDegrees and
-- takes an attached carrier where it stands against the arm hanging straight. `carrier` hangs upright from the
-- straight hand now; this lays it so that it is upright at the hand held out instead: moved to where the turn takes
-- the hand, then turned back by the arm's turn, which the draw undoes.
local function layForArm(figure: Model, grip: Attachment, carrier: Model)
	local degrees = figure:GetAttribute("CarryArmDegrees")
	local joint = figure:GetAttribute("JointArmR")
	if type(degrees) ~= "number" or degrees == 0 or typeof(joint) ~= "Vector3" then
		return
	end
	local shoulder = joint :: Vector3
	local pivot = figure:GetPivot()
	local turn = CFrame.new(shoulder)
		* CFrame.Angles(0, 0, math.rad(degrees))
		* CFrame.new(-shoulder)
	local hand = pivot:PointToObjectSpace(grip.WorldPosition)
	local hung = pivot:ToObjectSpace(carrier:GetPivot()) + (turn * hand - hand)
	carrier:PivotTo(pivot * turn:Inverse() * hung)
end

-- The customer `record` describes, whole, standing on the record's spot. Not parented and not tagged. Nil when its
-- model or its spot is missing.
function LineFigure.build(record: Instance, assets: Instance): Model?
	local base = modelNamed(assets, record:GetAttribute(LineRecord.ASSET))
	local spot = LineRecord.frame(record:GetAttribute(LineRecord.SPOT))
	if base == nil or spot == nil then
		return nil
	end
	local figure = base:Clone() :: Model
	figure:PivotTo(spot)
	setAll(figure)
	local grip = figure:FindFirstChild("Grip", true)
	-- the carrying arm turns out about the shoulder before the carrier is hung, and CarryArmOut tells CustomerMotion
	-- how far to turn it back in while the carrier is hidden (FigureService's townsfolkFor, #874 and #871)
	local flat = figure:GetAttribute("Flat") == true
	local arm = if grip then grip:FindFirstAncestorWhichIsA("Model") else nil
	local jointed = not flat and arm ~= nil and arm ~= (figure :: Instance)
	local degrees = figure:GetAttribute("CarryArmDegrees")
	if
		arm
		and jointed
		and figure:GetAttribute("ArmsStraight") == true
		and type(degrees) == "number"
		and degrees ~= 0
	then
		local armModel = arm :: Model
		armModel:PivotTo(armModel:GetPivot() * CFrame.Angles(0, 0, math.rad(degrees)))
		figure:SetAttribute("CarryArmOut", degrees)
	end
	if grip and grip:IsA("Attachment") then
		local carrier = carrierFor(figure, grip :: Attachment, record, assets)
		if carrier then
			if flat then
				layForArm(figure, grip :: Attachment, carrier)
			end
			-- under the arm's joint Model, so the carrier sways with the arm Motion-FX turns; a flat figure has none
			carrier.Parent = if arm and jointed then arm else figure
		end
	end
	copyAttributes(record, figure)
	local config = LineFigure.catRecord(record)
	if config then
		LineFigure.addCat(figure, record, config, assets)
	end
	LineFigure.trim(figure, record:GetAttribute(LineRecord.DIRT))
	if record:GetAttribute(LineRecord.CALM) == true then
		IdleRules.clearIn(figure)
	end
	return figure
end

return LineFigure
