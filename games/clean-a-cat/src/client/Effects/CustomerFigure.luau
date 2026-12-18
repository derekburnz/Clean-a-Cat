--!strict
-- CustomerFigure: a customer drawn the way Catch a Cat Cafe drew its customers, which never came apart (issue 1579,
-- Derek 2026-12-03: "MASSIVE ISSUES WITH CUSTOMER MODELS STILL look into the 2 cat cafe repos and see how they do it
-- and completely rework all our walking/animations/models"; the notes are the asset library's
-- guides/customers-in-one-piece.md and effects/luau-effects/CustomerWalk.luau). Switch flatCustomers, registered
-- by Gameplay, whose line controller is this module's caller.
--
-- The rule: one owner, one draw. A figure is a townsfolk model that THIS device cloned from ReplicatedStorage.Assets,
-- so nothing about it replicates and no server write can land on half a body. When it is built, every part's place is
-- taken once in the model's pivot frame (its rest), with the piece it belongs to (body, head, an arm, a leg) and each
-- piece's hinge. Every step lays out every part from the ground frame the caller gives, through its piece's turn, and
-- stepAll writes every customer's parts in one Workspace:BulkMoveTo. A part is never moved from where it was last
-- frame, only from its rest, so no error can build up, and the walk moves the ground frame, never the parts.
--
-- The model's shape. Model-Agent's flat townsfolk (CleanACat_NPC_Townsfolk_<Name>): every part a direct child with
-- the attribute Piece ("Body", "Head", "ArmL", "ArmR", "LegL", "LegR") and the root's Vector3 attributes
-- JointHead, JointArmL and so on (each hinge in the pivot's frame). Today's townsfolk with joint Models are read too
-- (the child Model's name gives the piece and its pivot the hinge), so either works from a fresh clone.
--
-- What rides along. attach(figure, model, piece) takes a carrier's parts where they stand at that moment and they
-- ride that piece from then on; detach lets them go where they are. A part parented under the figure later is picked
-- up the same way, except inside a child Model named Carrier (it rides only once attached) or CounterCat (the line
-- controller seats the cat on the counter; it is never moved or hidden from here). Hiding and showing goes through setHidden, and whatever is added while hidden is hidden too.
--
-- The walk, the idle look round and the impatient foot tap are CustomerPose's numbers, unchanged.
--
--   CustomerFigure.pieceOf(attribute, names) -> number   pure: a part's piece (an index into CustomerPose.JOINTS)
--   CustomerFigure.armOutFor(state, degrees, emptyHand?, reaching?) -> number   pure: radians the carrying arm is out
--   CustomerFigure.reachAt(t) -> number                   pure: the arm's forward reach t seconds into setting down
--   CustomerFigure.build(model, seed?) -> Figure          from a fresh, unposed clone, before or after it is parented
--   CustomerFigure.step(figure, ground, state?)           one customer, one frame
--   CustomerFigure.stepAll(list)                          every customer in one write: { {figure, ground, state?} }
--   CustomerFigure.setHidden(figure, hidden)
--   CustomerFigure.attach(figure, model, piece) / detach(figure, model)
--   CustomerFigure.frameOf(figure, piece) -> CFrame?      that piece's hinge as last drawn (to hang a carrier)
--   CustomerFigure.destroy(figure)                        destroys the model and lets go of everything
local Workspace = game:GetService("Workspace")

local CustomerPose = require(script.Parent:WaitForChild("CustomerPose"))
local OwnerSit = require(script.Parent:WaitForChild("OwnerSit"))

local CustomerFigure = {}

CustomerFigure.FLAG = "flatCustomers"
CustomerFigure.BODY = 1
CustomerFigure.PIECE_ATTRIBUTE = "Piece" -- on each part of a flat townsfolk model
CustomerFigure.JOINT_PREFIX = "Joint" -- root Vector3 attributes: JointHead, JointArmL, ...
CustomerFigure.ARM_ATTRIBUTE = "CarryArmDegrees" -- on the model: how far the carrying arm is held out
-- child Models of the figure that are not its own parts: the carrier rides only once attach is called, and the cat on
-- the counter (CounterRules.CAT_NAME) is placed by the line controller and never moved or hidden from here
-- (waitIdles) WaitIdle's phone or headphones ride only once attached
CustomerFigure.APART =
	table.freeze({ Carrier = true, CounterCat = true, WaitProp = true } :: { [string]: boolean })
-- CounterCrate's two local marks on the figure (its EMPTY_HAND_ATTRIBUTE and REACH_ATTRIBUTE, kept as plain names here
-- so this module needs nothing but CustomerPose): the carrier in the hand is hidden while its copy sits on the counter,
-- so the arm hangs straight, and the arm reaches forward as the crate is set down (issue 757; its REACH numbers).
CustomerFigure.EMPTY_HAND_ATTRIBUTE = "CarrierHidden"
CustomerFigure.REACH_ATTRIBUTE = "CounterReachAt"
CustomerFigure.REACH = math.rad(50)
CustomerFigure.REACH_SECONDS = 0.7
CustomerFigure.WALK_EASE = 10 -- a second: how fast the walk swings in and out
CustomerFigure.ARM_EASE = 8 -- a second: how fast the carrying arm turns out and back in
CustomerFigure.MIN_LEG = 0.5 -- studs: a shorter measured leg uses DEFAULT_LEG
CustomerFigure.DEFAULT_LEG = 2
CustomerFigure.MAX_DT = 0.1 -- a frame longer than this (a hitch, a first step) is taken as this long

-- (switch ownerSit) Effects/OwnerSit sets this: the seat a waiting owner's figure is to sit on, or nil.
CustomerFigure.seatOf = nil :: ((Model) -> Vector3?)?
-- (switch waitIdles) Effects/WaitIdle sets this: a seated waiting owner's act (phone, doze, music, stretch) laid over
-- the seated pose each frame: (figure, now, reduced)
CustomerFigure.acting = nil :: ((any, number, boolean) -> ())?

-- What the line controller knows about a customer this frame.
export type State = {
	speed: number?, -- studs a second along the ground frame's travel, 0 standing
	carrying: boolean?, -- a carrier that shows hangs from the hand
	heart: number?, -- the cat's heart bar, 1 full to 0 empty; nil with none
	armIn: boolean?, -- the carrying arm hangs straight even while carrying
	leaving: boolean?, -- walking off: no look round
	reduced: boolean?, -- Reduced Motion: no walk cycle, no look round, no tap
}

export type Figure = {
	model: Model,
	seed: number,
	parts: { BasePart },
	rest: { CFrame }, -- each part in its piece's frame, standing
	piece: { number },
	owner: { Instance }, -- the model each part came with: the figure's own, or an attached one
	frames: { CFrame }, -- reused every draw
	hinge: { [number]: CFrame }, -- each joint's pivot in the model's pivot frame, standing
	at: { CFrame }, -- each piece's frame as last drawn (world)
	attached: { [Model]: number }, -- attached models and the piece each rides
	veiled: { [Instance]: boolean }, -- guis and emitters setHidden turned off, to turn back on
	legLength: number,
	armDegrees: number,
	pose: CustomerPose.Pose,
	phase: number,
	amount: number,
	armOut: number,
	ground: CFrame?,
	clock: number?,
	hidden: boolean,
	dirty: boolean,
	gone: boolean,
	sit: number, -- 0 standing to 1 seated (OwnerSit)
	sitShift: Vector3, -- the body's full move onto the seat, in world studs
}

export type Entry = { figure: Figure, ground: CFrame, state: State? }

-- A part's piece: its Piece attribute when it names one, else the joint its outermost ancestor inside the model is
-- (`names`, outermost first). Only the model's own child decides, so a cat's "_Head" inside the carrier rides with the
-- arm the carrier hangs under, never with the customer's head.
function CustomerFigure.pieceOf(attribute: unknown, names: { string }): number
	if type(attribute) == "string" then
		local index = table.find(CustomerPose.JOINTS, attribute)
		if index then
			return index
		end
	end
	local outer = names[1]
	local key = if outer then CustomerPose.jointKey(outer) else nil
	if key and key ~= "Body" then
		return table.find(CustomerPose.JOINTS, key) or CustomerFigure.BODY
	end
	return CustomerFigure.BODY
end

-- Radians the carrying (right) arm is held out from the body: the model's CarryArmDegrees while a carrier hangs from
-- the hand, 0 with an empty hand or when the arm is asked in. `emptyHand` is CounterCrate's mark that the carrier in
-- the hand is hidden; the arm stays out through the reach that sets the crate down and hangs straight after it.
function CustomerFigure.armOutFor(
	state: State?,
	degrees: number,
	emptyHand: boolean?,
	reaching: boolean?
): number
	if state == nil or not state.carrying or state.armIn then
		return 0
	end
	if emptyHand and not reaching then
		return 0
	end
	return math.rad(degrees)
end

-- The carrying arm's forward turn (radians) `t` seconds after the crate starts down: out and back over REACH_SECONDS.
function CustomerFigure.reachAt(t: number): number
	if t <= 0 or t >= CustomerFigure.REACH_SECONDS then
		return 0
	end
	return CustomerFigure.REACH * math.sin(math.pi * t / CustomerFigure.REACH_SECONDS)
end

-- Whether `d` is one of the figure's own: not inside a child Model the figure does not draw. The carrier comes in
-- through attach, and the cat on the counter is seated by the line controller.
local function own(model: Model, d: Instance): boolean
	local outer = d
	local parent = d.Parent
	while parent and parent ~= (model :: Instance) do
		outer = parent
		parent = parent.Parent
	end
	return not (outer:IsA("Model") and CustomerFigure.APART[outer.Name] == true)
end

local function pieceFor(model: Model, part: BasePart): number
	local names: { string } = {}
	local parent = part.Parent
	while parent and parent ~= (model :: Instance) do
		table.insert(names, 1, parent.Name)
		parent = parent.Parent
	end
	return CustomerFigure.pieceOf(part:GetAttribute(CustomerFigure.PIECE_ATTRIBUTE), names)
end

local function hush(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
end

-- Hides or shows one thing. A gui or an emitter is turned back on only if this is what turned it off, so one that
-- was off on purpose stays off (Review-QA on pull request 1600).
local function veil(figure: Figure, item: Instance, hidden: boolean)
	if item:IsA("BasePart") then
		(item :: BasePart).LocalTransparencyModifier = if hidden then 1 else 0
	elseif item:IsA("Decal") then
		(item :: Decal).LocalTransparencyModifier = if hidden then 1 else 0
	elseif item:IsA("BillboardGui") or item:IsA("ParticleEmitter") then
		local thing = item :: any
		if hidden then
			if thing.Enabled then
				figure.veiled[item] = true
				thing.Enabled = false
			end
		elseif figure.veiled[item] then
			figure.veiled[item] = nil
			thing.Enabled = true
		end
	end
end

local function add(figure: Figure, part: BasePart, index: number, place: CFrame, owner: Instance)
	hush(part)
	table.insert(figure.parts, part)
	table.insert(figure.rest, place)
	table.insert(figure.piece, index)
	table.insert(figure.owner, owner)
	table.insert(figure.frames, part.CFrame)
end

local function drop(figure: Figure, i: number)
	table.remove(figure.parts, i)
	table.remove(figure.rest, i)
	table.remove(figure.piece, i)
	table.remove(figure.owner, i)
	table.remove(figure.frames, i)
end

function CustomerFigure.build(model: Model, seed: number?): Figure
	local pivot = model:GetPivot()
	local hinge: { [number]: CFrame } = {}
	for index, key in CustomerPose.JOINTS do
		local joint = model:GetAttribute(CustomerFigure.JOINT_PREFIX .. key)
		if index ~= CustomerFigure.BODY and typeof(joint) == "Vector3" then
			hinge[index] = CFrame.new(joint :: Vector3)
		end
	end
	for _, child in model:GetChildren() do
		if child:IsA("Model") then
			local index = CustomerFigure.pieceOf(nil, { child.Name })
			local had: CFrame? = hinge[index]
			if index ~= CustomerFigure.BODY and had == nil then
				local found: CFrame = pivot:ToObjectSpace((child :: Model):GetPivot())
				hinge[index] = found
			end
		end
	end
	local at: { CFrame } = {}
	for index in CustomerPose.JOINTS do
		at[index] = pivot
	end
	local degrees = model:GetAttribute(CustomerFigure.ARM_ATTRIBUTE)
	local seeded = seed or 0
	local figure: Figure = {
		model = model,
		seed = seeded,
		parts = {},
		rest = {},
		piece = {},
		owner = {},
		frames = {},
		hinge = hinge,
		at = at,
		attached = {},
		veiled = {},
		legLength = CustomerFigure.DEFAULT_LEG,
		armDegrees = if type(degrees) == "number" then degrees else 0,
		pose = CustomerPose.newPose(),
		phase = seeded,
		amount = 0,
		armOut = 0,
		sit = 0,
		sitShift = Vector3.zero,
		ground = nil,
		clock = nil,
		hidden = false,
		dirty = false,
		gone = false,
	}
	local lowest = math.huge
	local legL = table.find(CustomerPose.JOINTS, "LegL")
	local legR = table.find(CustomerPose.JOINTS, "LegR")
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and own(model, d) then
			local part = d :: BasePart
			local index = pieceFor(model, part)
			local place: CFrame = pivot:ToObjectSpace(part.CFrame)
			add(figure, part, index, place, model)
			if index == legL or index == legR then
				lowest = math.min(lowest, place.Position.Y - part.Size.Y / 2)
			end
		end
	end
	local hip: CFrame? = if legL then hinge[legL] else nil
	if hip and lowest < math.huge and hip.Position.Y - lowest >= CustomerFigure.MIN_LEG then
		figure.legLength = hip.Position.Y - lowest
	end
	local function changed(d: Instance)
		if (d:IsA("BasePart") or figure.hidden) and own(model, d) then
			figure.dirty = true
		end
	end
	model.DescendantAdded:Connect(changed)
	model.DescendantRemoving:Connect(changed)
	-- a figure holds its own model, so nothing weak would ever free it: let go by hand when the customer goes
	model.Destroying:Once(function()
		figure.gone = true
		table.clear(figure.parts)
		table.clear(figure.rest)
		table.clear(figure.piece)
		table.clear(figure.owner)
		table.clear(figure.frames)
		table.clear(figure.attached)
		table.clear(figure.veiled)
	end)
	return figure
end

-- Drops the parts that are gone and adds the ones that came under the figure, each riding with its piece from where it
-- stands now.
local function resync(figure: Figure)
	figure.dirty = false
	local model = figure.model
	local known: { [BasePart]: boolean } = {}
	for i = #figure.parts, 1, -1 do
		local part = figure.parts[i]
		local owner = figure.owner[i]
		if part.Parent ~= nil and (part :: Instance):IsDescendantOf(owner) then
			known[part] = true
		else
			drop(figure, i)
		end
	end
	for _, d in model:GetDescendants() do
		if not own(model, d) then
			continue
		end
		if d:IsA("BasePart") and not known[d :: BasePart] then
			local part = d :: BasePart
			local index = pieceFor(model, part)
			local place: CFrame = figure.at[index]:ToObjectSpace(part.CFrame)
			add(figure, part, index, place, model)
		end
		if figure.hidden then
			veil(figure, d, true)
		end
	end
end

function CustomerFigure.attach(figure: Figure, model: Model, piece: string)
	if figure.gone or figure.attached[model] then
		return
	end
	local index = table.find(CustomerPose.JOINTS, piece) or CustomerFigure.BODY
	figure.attached[model] = index
	-- a carrier destroyed without a detach would stay in the draw list until the next resync (Review-QA, 1600)
	model.Destroying:Once(function()
		CustomerFigure.detach(figure, model)
	end)
	local known: { [BasePart]: boolean } = {}
	for _, part in figure.parts do
		known[part] = true
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not known[d :: BasePart] then
			local part = d :: BasePart
			local place: CFrame = figure.at[index]:ToObjectSpace(part.CFrame)
			add(figure, part, index, place, model)
		end
		if figure.hidden then
			veil(figure, d, true)
		end
	end
end

function CustomerFigure.detach(figure: Figure, model: Model)
	if figure.attached[model] == nil then
		return
	end
	figure.attached[model] = nil
	for i = #figure.parts, 1, -1 do
		if figure.owner[i] == (model :: Instance) then
			drop(figure, i)
		end
	end
	if figure.hidden then
		for _, d in model:GetDescendants() do
			veil(figure, d, false)
		end
	end
end

local function turned(figure: Figure, body: CFrame, index: number, turn: CFrame): CFrame
	local hinge: CFrame? = figure.hinge[index]
	if hinge == nil then
		return body
	end
	-- a joint's parts are kept in the body's frame, so the turn goes about the hinge and back
	return body * hinge * turn * hinge:Inverse()
end

-- Works every part's frame out round `ground` at the figure's pose. Writes nothing.
local function lay(figure: Figure, ground: CFrame)
	if figure.dirty then
		resync(figure)
	end
	figure.ground = ground
	if figure.sit > 0 then
		ground = ground + figure.sitShift * figure.sit
	end
	local pose = figure.pose
	local at = figure.at
	for index, key in CustomerPose.JOINTS do
		local turn: CFrame
		if key == "Head" then
			turn = CFrame.Angles(0, pose.headYaw, 0) * CFrame.Angles(-pose.headPitch, 0, 0)
		elseif key == "ArmL" then
			turn = CFrame.Angles(pose.armL, 0, 0)
		elseif key == "ArmR" then
			turn = CFrame.Angles(0, 0, figure.armOut) * CFrame.Angles(pose.armR, 0, 0)
		elseif key == "LegL" then
			turn = CFrame.Angles(pose.legL, 0, 0)
		elseif key == "LegR" then
			turn = CFrame.Angles(pose.legR, 0, 0)
		else
			at[index] = ground
			continue
		end
		at[index] = turned(figure, ground, index, turn)
	end
	local frames = figure.frames
	local piece = figure.piece
	for i, rest in figure.rest do
		frames[i] = at[piece[i]] * rest
	end
	if figure.model.PrimaryPart == nil then
		figure.model.WorldPivot = ground
	end
end

-- Moves the figure's pose on one frame for `state`.
local function advance(figure: Figure, state: State?, now: number, ground: CFrame)
	local last = figure.clock
	local dt = if last then math.clamp(now - last, 0, CustomerFigure.MAX_DT) else 0
	figure.clock = now
	local reduced = state ~= nil and state.reduced == true
	local speed = if state and state.speed then math.max(state.speed, 0) else 0
	local want = if reduced then 0 else CustomerPose.walkAmount(speed)
	figure.amount = CustomerPose.approach(figure.amount, want, CustomerFigure.WALK_EASE, dt)
	if want == 0 and figure.amount < 1e-3 then
		figure.amount = 0
	end
	figure.phase += CustomerPose.cadence(speed, figure.legLength, CustomerPose.LEG_SWING) * dt
	local still = reduced or (state ~= nil and state.leaving == true)
	local pitch, yaw = CustomerPose.idle(now, figure.seed, still)
	CustomerPose.sample(figure.pose, figure.phase, figure.amount, pitch, yaw)
	local heart = if state then state.heart else nil
	if heart then
		CustomerPose.mood(figure.pose, heart, now, figure.seed, 1 - figure.amount, reduced, true)
	end
	local model = figure.model
	local reachAt = model:GetAttribute(CustomerFigure.REACH_ATTRIBUTE)
	local into = if type(reachAt) == "number" then now - reachAt else -1
	local reaching = into >= 0 and into < CustomerFigure.REACH_SECONDS
	if reaching and not reduced then
		figure.pose.armR += CustomerFigure.reachAt(into)
	end
	local out = CustomerFigure.armOutFor(
		state,
		figure.armDegrees,
		model:GetAttribute(CustomerFigure.EMPTY_HAND_ATTRIBUTE) == true,
		reaching
	)
	figure.armOut = CustomerPose.approach(figure.armOut, out, CustomerFigure.ARM_EASE, dt)
	if math.abs(figure.armOut - out) < 1e-3 then
		figure.armOut = out
	end
	-- (ownerSit) a waiting owner stopped at their seat sits on it, and stands up as they set off
	local seatOf = CustomerFigure.seatOf
	local seat: Vector3? = if seatOf then seatOf(model) else nil
	local sitting = seat ~= nil and speed == 0 and OwnerSit.near(ground.Position, seat)
	if sitting and figure.sit == 0 then
		figure.sitShift = OwnerSit.shift(ground.Position, seat :: Vector3, figure.legLength)
	end
	local sitWant = if sitting then 1 else 0
	figure.sit = if reduced
		then sitWant
		else CustomerPose.approach(figure.sit, sitWant, OwnerSit.EASE, dt)
	if math.abs(figure.sit - sitWant) < 1e-3 then
		figure.sit = sitWant
	end
	local sit = figure.sit
	if sit > 0 then
		local pose = figure.pose
		pose.legL += (OwnerSit.LEG - pose.legL) * sit
		pose.legR += (OwnerSit.LEG - pose.legR) * sit
		pose.armL += OwnerSit.ARM * sit
		pose.armR += OwnerSit.ARM * sit
	end
	local acting = CustomerFigure.acting
	if acting then
		acting(figure, now, reduced)
	end
end

local allParts: { BasePart } = {}
local allFrames: { CFrame } = {}

-- Every customer in `list`, one frame, in one write.
function CustomerFigure.stepAll(list: { Entry })
	local now = os.clock()
	table.clear(allParts)
	table.clear(allFrames)
	for _, entry in list do
		local figure = entry.figure
		if figure.gone then
			continue
		end
		advance(figure, entry.state, now, entry.ground)
		lay(figure, entry.ground)
		table.move(figure.parts, 1, #figure.parts, #allParts + 1, allParts)
		table.move(figure.frames, 1, #figure.parts, #allFrames + 1, allFrames)
	end
	if #allParts > 0 then
		Workspace:BulkMoveTo(allParts, allFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function CustomerFigure.step(figure: Figure, ground: CFrame, state: State?)
	if figure.gone then
		return
	end
	advance(figure, state, os.clock(), ground)
	lay(figure, ground)
	if #figure.parts > 0 then
		Workspace:BulkMoveTo(figure.parts, figure.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function CustomerFigure.setHidden(figure: Figure, hidden: boolean)
	if figure.hidden == hidden or figure.gone then
		return
	end
	figure.hidden = hidden
	for _, d in figure.model:GetDescendants() do
		if own(figure.model, d) then
			veil(figure, d, hidden)
		end
	end
	for model in figure.attached do
		for _, d in model:GetDescendants() do
			veil(figure, d, hidden)
		end
	end
end

-- Where `piece` ("ArmR", "Head", ...) was last drawn: its hinge's world frame (the model's pivot before any draw).
function CustomerFigure.frameOf(figure: Figure, piece: string): CFrame?
	local index = table.find(CustomerPose.JOINTS, piece)
	if index == nil or figure.gone then
		return nil
	end
	local hinge: CFrame? = figure.hinge[index]
	return if hinge then figure.at[index] * hinge else figure.at[index]
end

function CustomerFigure.destroy(figure: Figure)
	if figure.gone then
		return
	end
	figure.model:Destroy() -- its Destroying lets go of the tables
	figure.gone = true
end

return CustomerFigure
