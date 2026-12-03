--!strict
-- FlatFigures: the customers this device draws with Motion-FX's Effects/CustomerFigure (switch flatCustomers, issue
-- 1579 step two; Derek, 2026-12-03: "completely rework all our walking/animations/models").
--
-- Step one (localCustomers) made each device build its customers whole. They were still moved with PivotTo and posed
-- by turning joint Models, two writers on one model. A flat customer (Model-Agent's CleanACat_NPC_Townsfolk_<Name>,
-- attribute Flat) has one writer: every part is laid out from one ground frame each frame and written in one
-- Workspace:BulkMoveTo, the way Cat Cafe drew its customers. So here a customer is never moved, only told where its
-- ground is, and this module is the one place that draws:
--   - Controllers/CustomerLineController adopts each flat customer it builds, before the figure is tagged,
--   - Controllers/CustomerWalkController gives the ground along a walk (place) and draws them all each frame (draw),
--   - Spa/OwnerPickup does the same for the owner who waits by the door,
--   - a leave hands the figure to Motion-FX's CustomerLeave.walkOff (walkOff).
-- What the figure does not draw itself is kept in step here: the carrier is attached to the carrying arm, attached
-- again when what is inside it changes (refit), and the cat on the counter rides the ground during a walk.
-- A model that is not flat is not taken: every call answers false for it and the caller moves it the old way.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))

local CustomerFigure =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CustomerFigure"))

local FlatFigures = {}

FlatFigures.ATTRIBUTE = "Flat" -- on a flat townsfolk model (Model-Agent, PR 1596)
FlatFigures.CARRIER = "Carrier" -- a direct child of a flat figure
FlatFigures.ARM = "ArmR" -- the piece the carrier hangs from
FlatFigures.FAR = 120 -- studs from the camera past which a customer is drawn FAR_EVERY seconds apart, not each frame
FlatFigures.FAR_EVERY = 0.2
FlatFigures.LEAVING_FOLDER = "CleanACat_Fx_Leaving" -- where a customer walking off is kept (CustomerLeave's folder)

local EMPTY_HAND_ATTRIBUTE = "CarrierHidden" -- CounterCrate.EMPTY_HAND_ATTRIBUTE: the carrier is set down or hidden
local FILL_ATTRIBUTE = "HeartFill"
local LEAVING_ATTRIBUTE = "LineLeaving"

type Entry = {
	model: Model,
	figure: CustomerFigure.Figure,
	ground: CFrame,
	drawnAt: Vector3, -- the ground's position at the last draw
	clock: number?, -- os.clock() of the last draw
	state: CustomerFigure.State,
	carrier: Model?,
	hidden: boolean,
}

local entries: { [Model]: Entry } = {}
local leaving: { [Model]: boolean } = {} -- handed to CustomerLeave.walkOff, which destroys them
local list: { CustomerFigure.Entry } = {} -- reused every draw

-- Lazy: the effects modules start a good deal of the game's effects when first required, and a spec or the fake
-- game's plain run never needs them for a customer that only stands and walks.
local function effects(): any
	return require(script.Parent.Parent:WaitForChild("Effects")) :: any
end

function FlatFigures.is(model: Instance): boolean
	return model:IsA("Model") and model:GetAttribute(FlatFigures.ATTRIBUTE) == true
end

-- Whether `model` is a customer this module draws now.
function FlatFigures.has(model: Instance): boolean
	return entries[model :: Model] ~= nil
end

-- Whether `model` was handed to its walk off: it destroys itself, so nothing else may.
function FlatFigures.leaves(model: Instance): boolean
	return leaving[model :: Model] == true
end

local function carrierOf(model: Model): Model?
	local found = model:FindFirstChild(FlatFigures.CARRIER)
	return if found and found:IsA("Model") then found :: Model else nil
end

-- A carrier that shows hangs from the hand: there is one, and CounterCrate has not set it down or hidden it.
local function carrying(entry: Entry): boolean
	local carrier = entry.carrier
	return carrier ~= nil
		and carrier.Parent ~= nil
		and entry.model:GetAttribute(EMPTY_HAND_ATTRIBUTE) ~= true
end

-- The carrier rides the carrying arm, with everything inside it, from where it all stands now.
local function fit(entry: Entry)
	local old = entry.carrier
	if old then
		CustomerFigure.detach(entry.figure, old)
	end
	local carrier = carrierOf(entry.model)
	entry.carrier = carrier
	if carrier then
		CustomerFigure.attach(entry.figure, carrier, FlatFigures.ARM)
	end
end

local function veil(root: Instance, hidden: boolean)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			(d :: BasePart).LocalTransparencyModifier = if hidden then 1 else 0
		elseif d:IsA("Decal") then
			(d :: Decal).LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- Takes flat customer `model` as it was just built by Spa/LineFigure (unposed, its carrier laid for the arm held
-- out) and draws it once where it stands. Call it with the model parented and before anything else can see it. False
-- for a model that is not flat.
function FlatFigures.adopt(model: Model, seed: number?): boolean
	if entries[model] then
		return true
	end
	if not FlatFigures.is(model) then
		return false
	end
	local ground = model:GetPivot()
	local figure = CustomerFigure.build(model, seed)
	local entry: Entry = {
		model = model,
		figure = figure,
		ground = ground,
		drawnAt = ground.Position,
		clock = nil,
		state = { speed = 0 },
		carrier = nil,
		hidden = false,
	}
	entries[model] = entry
	fit(entry)
	entry.state.carrying = carrying(entry)
	-- LineFigure laid the carrier for the arm already held out, so the first draw shows it hanging upright instead of
	-- swinging out from the leg over the first third of a second
	figure.armOut = CustomerFigure.armOutFor(entry.state, figure.armDegrees)
	model.Destroying:Once(function()
		entries[model] = nil
		leaving[model] = nil
	end)
	CustomerFigure.step(figure, ground, entry.state)
	return true
end

-- Where the customer's ground is from now on (the floor between their feet, facing -Z). The cat on the counter is
-- not the figure's: it rides the ground rigidly, as it did when a walk moved the whole model, until the walk seats it.
-- False when `model` is not drawn here (not flat, or handed to its walk off).
function FlatFigures.place(model: Model, ground: CFrame): boolean
	local entry = entries[model]
	if entry == nil then
		return false
	end
	local cat = model:FindFirstChild(CounterRules.CAT_NAME)
	if cat and cat:IsA("Model") and ground ~= entry.ground then
		(cat :: Model):PivotTo(ground * entry.ground:ToObjectSpace((cat :: Model):GetPivot()))
	end
	entry.ground = ground
	return true
end

function FlatFigures.groundOf(model: Model): CFrame?
	local entry = entries[model]
	return if entry then entry.ground else nil
end

-- Hides or shows the whole customer on this device: the figure, the carrier and the cat on the counter.
function FlatFigures.setHidden(model: Model, hidden: boolean): boolean
	local entry = entries[model]
	if entry == nil then
		return false
	end
	if entry.hidden ~= hidden then
		entry.hidden = hidden
		CustomerFigure.setHidden(entry.figure, hidden)
		local cat = model:FindFirstChild(CounterRules.CAT_NAME)
		if cat then
			veil(cat, hidden)
		end
	end
	return true
end

-- What is in the carrier changed (its own cat was taken out, the counter cat was packed back in, or the clean cat
-- was seated in it): everything in it rides the arm from where it stands now.
function FlatFigures.refit(model: Model): boolean
	local entry = entries[model]
	if entry == nil then
		return false
	end
	fit(entry)
	if entry.hidden and entry.carrier then
		veil(entry.carrier, true)
	end
	return true
end

-- Stops drawing `model` without destroying it. False when it was not drawn here.
function FlatFigures.forget(model: Model): boolean
	local entry = entries[model]
	entries[model] = nil
	return entry ~= nil
end

-- Destroys flat customer `model` and lets go of it. False when it is not drawn here (the caller destroys it).
function FlatFigures.destroy(model: Model): boolean
	local entry = entries[model]
	if entry == nil then
		return false
	end
	entries[model] = nil
	CustomerFigure.destroy(entry.figure)
	return true
end

local function leavingFolder(): Folder
	local found = Workspace:FindFirstChild(FlatFigures.LEAVING_FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = FlatFigures.LEAVING_FOLDER
	made.Parent = Workspace
	return made
end

-- The customer turns and walks off, whole, and is destroyed at the end (CustomerLeave.walkOff): `happy` with a full
-- heart. From here on it is no customer at a door: its tag goes and it is moved out of the plot, so no card, prompt
-- or walk finds it, and the line controller leaves its destroying to the walk off. False when `model` is not drawn
-- here: the caller walks a copy off the old way.
function FlatFigures.walkOff(model: Model, happy: boolean?): boolean
	local entry = entries[model]
	if entry == nil then
		return leaving[model] == true
	end
	entries[model] = nil
	leaving[model] = true
	if entry.hidden then
		entry.hidden = false
		CustomerFigure.setHidden(entry.figure, false)
	end
	CollectionService:RemoveTag(model, WalkRules.TAG)
	local cat = model:FindFirstChild(CounterRules.CAT_NAME)
	if cat then
		cat:Destroy() -- never packed (no carrier to pack it in): it does not stay on the counter alone
	end
	model.Parent = leavingFolder()
	local state = entry.state
	state.carrying = carrying(entry)
	local leave =
		require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CustomerLeave")) :: any
	leave.walkOff(entry.figure, state, happy)
	return true
end

-- Draws every customer kept here, one frame, in one write. Called once a frame, after the walks placed them.
function FlatFigures.draw()
	if next(entries) == nil then
		return
	end
	local now = os.clock()
	local reduced = effects().reducedMotion() == true
	local camera = Workspace.CurrentCamera
	local eye: Vector3? = if camera then camera.CFrame.Position else nil
	table.clear(list)
	for model, entry in entries do
		if entry.figure.gone then
			entries[model] = nil
			continue
		end
		if model.Parent == nil then
			continue
		end
		local at = entry.ground.Position
		local last = entry.clock
		local moved = Vector3.new(at.X - entry.drawnAt.X, 0, at.Z - entry.drawnAt.Z).Magnitude
		if last then
			if entry.hidden and moved == 0 then
				continue -- waits hidden in the file: nothing to draw until it sets off
			end
			if
				eye
				and (at - eye).Magnitude > FlatFigures.FAR
				and now - last < FlatFigures.FAR_EVERY
			then
				continue
			end
		end
		local dt = if last then now - last else 0
		local state = entry.state
		state.speed = if dt > 0 then moved / dt else 0
		state.carrying = carrying(entry)
		local fill = model:GetAttribute(FILL_ATTRIBUTE)
		state.heart = if type(fill) == "number" then fill else nil
		state.leaving = model:GetAttribute(LEAVING_ATTRIBUTE) == true
		state.reduced = reduced
		entry.clock = now
		entry.drawnAt = at
		table.insert(list, { figure = entry.figure, ground = entry.ground, state = state })
	end
	CustomerFigure.stepAll(list)
end

return FlatFigures
