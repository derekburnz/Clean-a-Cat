--!strict
-- CustomerWalkController: walks each customer at a door to their mat on this device (switch townsfolk, #446; the
-- owner on 2026-11-25: what bothers him most about the customers is how they look and walk in). FigureService puts
-- each of Model-Agent's townsfolk where it comes from (the pavement, or its old mat after a serve) and marks it with
-- its mat and the server time it sets off (WalkRules). This moves the whole customer there in a straight line at the
-- model's WalkSpeed, facing the way it walks and turning to the door at the end; Motion-FX's CustomerMotion swings
-- the legs and arms from that movement. A customer waiting to set off behind another is hidden, so a file of new
-- customers never stands in one spot. Client only: the server never moves a customer, so nothing replicates per
-- frame, and every player sees the same walk because all go by server time.
--
-- (switch flatCustomers, issue 1579 step two) A flat customer is not moved here at all: the walk only tells
-- Spa/FlatFigures where its ground is, and FlatFigures.draw lays every part out from that each frame in one write
-- (Motion-FX's CustomerFigure), walking or standing. Nothing else writes to such a figure, so no part can lag.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Players = game:GetService("Players")

local CounterHop = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CounterHop"))
local CounterRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CounterRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local WalkRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WalkRules"))

local FlatFigures = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("FlatFigures"))

-- (switch walkFloor, issue 1206 item 8) the straight line from the pavement to the mat cuts under a kerb or the
-- pavement edge on the wide street, so feet sank up to 0.46 studs. A down ray at the walk's spot, a few times a
-- second, lifts the customer onto any floor up to FLOOR_REACH above the line, eased, and never lowers below it.
local FLOOR_FLAG = "walkFloor"
local FLOOR_EVERY = 1 / 12 -- seconds between rays for one walk
local FLOOR_REACH = 0.6 -- studs above the line's feet a floor is still followed (higher is a wall or a prop)
local FLOOR_EASE = 12 -- per second, how fast the lift follows the floor
local FLOOR_SETTLE = 0.35 -- seconds before the mat over which the lift eases back to the line

local CustomerWalkController = {}

type Walk = {
	figure: Model,
	from: CFrame,
	to: CFrame,
	at: number,
	duration: number,
	facing: CFrame, -- the turn the customer walks with
	turned: boolean, -- (walkTurn) faces the way they walk, turning in and out, with the walk eased over the turns
	travel: CFrame?, -- (walkTurn) the turn facing the travel; nil on a sidestep, taken turning straight to the mat's way
	hidden: boolean,
	file: boolean, -- a new customer in the file from the pavement: hidden until they set off
	flat: boolean, -- (flatCustomers) drawn by Spa/FlatFigures: the walk gives its ground and never moves a part
	feet: number, -- (walkFloor) the pivot's height over the figure's lowest point when it set off
	lift: number, -- (walkFloor) studs the figure is raised over its line now
	want: number, -- (walkFloor) studs the last ray asked for
	rayAt: number, -- (walkFloor) os.clock() of the last ray
	cat: Model?, -- (counterSeat) the customer's cat sitting on the counter, slid to its new spot through the walk
	catFrom: CFrame?, -- (counterSeat) where that cat sat when the walk found it
	catWas: CFrame?, -- (counterSeat) where the figure's counter cat sat as the walk began
	bow: WalkRules.Bow?, -- (walkAround) the bow round the customers standing on the walk's line
	bowed: boolean, -- (walkAround) the line was looked at, as the walk set off
	-- (spaInside) the doorway, and (townRing, issue 2127) the garden path's end and the pavement, this walk goes
	-- through: straight legs through them (WalkRules.route), and never a bow; nil for a straight walk
	route: { Vector3 }?,
}

-- Where `walk` is at `share` of its path: along its legs through the path, pavement and doorway, else the straight
-- line, bowed round the line (walkAround) when it has a bow.
local function pathAt(walk: Walk, share: number): Vector3
	local route = walk.route
	if route then
		return WalkRules.routeAt(route, share)
	end
	return WalkRules.along(walk.from.Position, walk.to.Position, walk.bow, share)
end

local walks: { [Model]: Walk } = {}
local watched: { [Model]: boolean } = {} -- figures whose WalkAt is listened to

local function setHidden(walk: Walk, hidden: boolean)
	if walk.hidden == hidden then
		return
	end
	walk.hidden = hidden
	if walk.flat then
		FlatFigures.setHidden(walk.figure, hidden)
		return
	end
	for _, descendant in walk.figure:GetDescendants() do
		if descendant:IsA("BasePart") then
			(descendant :: BasePart).LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- (switch counterLine) The figure's cat on the counter goes exactly on its spot (the server's CounterSpotAt) once the
-- figure stands on its mat: places 2 to 6 sat about 4 studs off their mats and some floated outside the counter
-- (issue 923), so the spot no longer rides on the figure's pivot.
local function seatCounterCat(figure: Model)
	local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
	local at = if cat then cat:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE) else nil
	if cat and cat:IsA("Model") and typeof(at) == "CFrame" then
		(cat :: Model):PivotTo(at :: CFrame)
	end
end

-- (switch counterSeat, issue 1595; Sync-Agent's Studio run, 2026-12-03: when the line shifts, a counter cat swings
-- about 4 studs out past the counter front, still in its loaf) The cat is a child of its customer's figure, so it
-- rode the figure's pivot through the whole walk, and since walkTurn the figure turns as it sets off and arrives, which
-- swung a cat that sits 4 studs from the pivot round in an arc; it was only seated in finish(). With the switch on, a
-- cat that already sits on the counter (CounterRules.settled) is put back on the counter every frame of the walk,
-- straight after the figure moves: on the line from where it sat to its new spot (CounterSpotAt), `share` of the way.
-- A cat still on its way in (in its crate, not set down yet) rides with its customer as before.
local SEAT_FLAG = "counterSeat"

local function slideCounterCat(walk: Walk, share: number)
	local found = walk.figure:FindFirstChild(CounterRules.CAT_NAME)
	if found == nil or not found:IsA("Model") then
		walk.cat, walk.catFrom = nil, nil
		return
	end
	local cat = found :: Model
	local at = cat:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE)
	if
		typeof(at) ~= "CFrame"
		or not CounterRules.settled(
			cat:GetAttribute(CounterRules.READY_ATTRIBUTE),
			Workspace:GetServerTimeNow()
		)
	then
		walk.cat, walk.catFrom = nil, nil
		return
	end
	if walk.cat ~= cat then
		-- first seen this walk: the figure has carried it this frame, so where it sat is one move back
		walk.cat = cat
		walk.catFrom = walk.catWas or cat:GetPivot()
	end
	local from = walk.catFrom
	if from then
		-- (switch counterHop, issue 1725) Motion-FX's eased hop, the plain line with the switch off; (issue 1840)
		-- with the cat's idle pose kept on, so it does not flicker in every 4th frame
		CounterHop.move(cat, from, at :: CFrame, share)
	end
end

-- A leaving customer's cat goes back into their carrier on the server (FigureService.packCat), placed at the
-- carrier's CatSeat where the server keeps the figure: on the pavement, not where this device walked it. Seat it in
-- the carrier as this device draws it, or it shows about 16 studs off on the street (Sync on 208dc9d, issue 871).
local PACKED_NAME = "PackedCat"
local function seatPacked(item: Instance)
	if not item:IsA("Model") then
		return
	end
	-- the new name can reach this device after the new parent: look once both are in
	task.defer(function()
		local carrier = item.Parent
		if item.Name ~= PACKED_NAME or carrier == nil then
			return
		end
		local seat = carrier:FindFirstChild("CatSeat", true)
		if seat and seat:IsA("Attachment") then
			(item :: Model):PivotTo((seat :: Attachment).WorldCFrame)
		end
	end)
end

-- Puts the walk's customer on `ground`. False when a flat customer is no longer drawn at its door (it walks off).
local function moveTo(walk: Walk, ground: CFrame): boolean
	if walk.flat then
		return FlatFigures.place(walk.figure, ground)
	end
	walk.figure:PivotTo(ground)
	return true
end

local function finish(walk: Walk)
	walks[walk.figure] = nil
	setHidden(walk, false)
	if walk.figure.Parent and moveTo(walk, walk.to) then
		seatCounterCat(walk.figure)
	end
end

local function begin(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local figure = instance :: Model
	if not watched[figure] then
		-- a line redrawn in place gives a figure a new walk: it starts again from where it stands now
		watched[figure] = true
		figure:GetAttributeChangedSignal(WalkRules.AT_ATTRIBUTE):Connect(function()
			local old = walks[figure]
			if old then
				walks[figure] = nil
				setHidden(old, false)
			end
			begin(figure)
		end)
		figure.Destroying:Connect(function()
			watched[figure] = nil
			walks[figure] = nil
		end)
		figure.DescendantAdded:Connect(seatPacked)
	end
	if walks[figure] then
		return
	end
	local flat = FlatFigures.is(figure)
	if flat and not FlatFigures.has(figure) then
		return -- handed to its walk off: no longer a customer at a door
	end
	local to = figure:GetAttribute(WalkRules.TO_ATTRIBUTE)
	local at = figure:GetAttribute(WalkRules.AT_ATTRIBUTE)
	if typeof(to) ~= "CFrame" or type(at) ~= "number" then
		seatCounterCat(figure) -- drawn already on its mat
		return
	end
	local mat = to :: CFrame
	local from = FlatFigures.groundOf(figure) or figure:GetPivot()
	local speed = figure:GetAttribute("WalkSpeed")
	-- (spaInside, issue 1890) a walk in or out of the walk-in spa goes through the doorway, and (townRing, issue 2127)
	-- a new customer in town comes down a garden path and along the ring first: legs, so the pace follows the whole
	-- path and the first turn is to the first point, not through a wall
	local points = WalkRules.route(
		from.Position,
		WalkRules.point(figure:GetAttribute(WalkRules.JOIN_ATTRIBUTE)),
		WalkRules.point(figure:GetAttribute(WalkRules.KERB_ATTRIBUTE)),
		WalkRules.point(figure:GetAttribute(WalkRules.VIA_ATTRIBUTE)),
		mat.Position,
		WalkRules.point(figure:GetAttribute(WalkRules.INTO_ATTRIBUTE)) -- (doorWalk) square through the doorway
	)
	local route: { Vector3 }? = if #points > 2 then points else nil
	local heads = points[2]
	local distance = if route
		then WalkRules.routeDistance(points)
		else Vector3.new(mat.X - from.X, 0, mat.Z - from.Z).Magnitude
	local facing = mat.Rotation
	if WalkRules.facesTravel(from.Position, heads, mat.LookVector) then
		local ahead = Vector3.new(heads.X, from.Y, heads.Z)
		facing = CFrame.lookAt(from.Position, ahead).Rotation
	end
	-- (walkTurn, issue 1507) every real walk faces its travel, as Cat Cafe's Mover does; read once, as the walk starts
	local turned = LiveFlags.isOn(WalkRules.TURN_FLAG)
	local travel: CFrame? = nil
	if turned and WalkRules.turnsToWalk(from.Position, heads) then
		travel = CFrame.lookAt(from.Position, Vector3.new(heads.X, from.Y, heads.Z)).Rotation
	end
	local box, size = figure:GetBoundingBox()
	local walk: Walk = {
		turned = turned,
		travel = travel,
		feet = from.Position.Y - (box.Position.Y - size.Y / 2),
		lift = 0,
		want = 0,
		rayAt = 0,
		figure = figure,
		from = from,
		to = mat,
		at = at :: number,
		duration = WalkRules.duration(distance, if type(speed) == "number" then speed else nil),
		facing = facing,
		hidden = false,
		file = figure:GetAttribute(WalkRules.FILE_ATTRIBUTE) == true,
		flat = flat,
		bowed = false,
		route = route,
	}
	if LiveFlags.isOn(SEAT_FLAG) then
		-- only a cat that sits on the counter now: one set down later in the walk slides from where it is then
		local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
		if
			cat
			and cat:IsA("Model")
			and CounterRules.settled(
				cat:GetAttribute(CounterRules.READY_ATTRIBUTE),
				Workspace:GetServerTimeNow()
			)
		then
			walk.catWas = (cat :: Model):GetPivot()
		end
	end
	walks[figure] = walk
end

-- (switch walkAround, issue 1723) Where the other customers at this door stand, or will stand once their own walk
-- is done: the ones `walk` must not go through. A new customer still hidden in the file is not there yet, and a
-- flat customer handed to its walk off is leaving.
local function standing(walk: Walk): { Vector3 }
	local out: { Vector3 } = {}
	local home = walk.figure.Parent
	for _, item in CollectionService:GetTagged(WalkRules.TAG) do
		if item == (walk.figure :: Instance) or item.Parent ~= home or not item:IsA("Model") then
			continue
		end
		local other = item :: Model
		if FlatFigures.is(other) and not FlatFigures.has(other) then
			continue
		end
		local theirs = walks[other]
		if theirs then
			if not (theirs.file and theirs.hidden) then
				table.insert(out, theirs.to.Position)
			end
		else
			local ground = FlatFigures.groundOf(other) or other:GetPivot()
			table.insert(out, ground.Position)
		end
	end
	return out
end

local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.IgnoreWater = true

-- (walkFloor) How far above the line's feet the floor under `position` is, 0 when it is at or under them.
local function floorLift(walk: Walk, position: Vector3): number
	local exclude: { Instance } = { walk.figure }
	for _, other in walks do
		table.insert(exclude, other.figure)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	floorParams.FilterDescendantsInstances = exclude
	local feetY = position.Y - walk.feet
	local origin = Vector3.new(position.X, feetY + FLOOR_REACH + 0.5, position.Z)
	local hit = Workspace:Raycast(origin, Vector3.new(0, -(FLOOR_REACH + 1.5), 0), floorParams)
	if hit == nil then
		return 0
	end
	return math.clamp(hit.Position.Y - feetY, 0, FLOOR_REACH)
end

local function stepWalks(dt: number)
	if next(walks) == nil then
		return
	end
	local floorOn = LiveFlags.isOn(FLOOR_FLAG)
	local seatOn = LiveFlags.isOn(SEAT_FLAG)
	local aroundOn = LiveFlags.isOn(WalkRules.AROUND_FLAG)
	local clock = os.clock()
	local now = Workspace:GetServerTimeNow()
	for _, walk in walks do
		if walk.figure.Parent == nil then
			walks[walk.figure] = nil
			continue
		end
		local elapsed = now - walk.at
		local progress = WalkRules.progress(elapsed, walk.duration)
		if progress == nil then
			-- a new customer waits hidden behind the one ahead in the file; one stepping up stands on their mat
			setHidden(walk, walk.file)
			continue
		end
		if progress >= 1 then
			finish(walk)
			continue
		end
		setHidden(walk, false)
		local share = if walk.turned then WalkRules.eased(progress, walk.duration) else progress
		if not walk.bowed then
			-- looked at once, as they set off: the others are on their spots or on their way to them by now
			walk.bowed = true
			if aroundOn and walk.route == nil then
				walk.bow = WalkRules.bow(
					walk.from.Position,
					walk.to.Position,
					standing(walk),
					-walk.to.LookVector
				)
			end
		end
		local bow = walk.bow
		local position = pathAt(walk, share)
		if floorOn then
			if clock - walk.rayAt >= FLOOR_EVERY then
				walk.rayAt = clock
				walk.want = floorLift(walk, position)
			end
			walk.lift += (walk.want - walk.lift) * math.min(1, dt * FLOOR_EASE)
			-- eased out over the last FLOOR_SETTLE seconds, so the last step lands on the mat with no drop (Sync on a77e3e6)
			local settle = math.clamp((walk.duration - elapsed) / FLOOR_SETTLE, 0, 1)
			position += Vector3.new(0, walk.lift * settle, 0)
		end
		if walk.turned then
			local into, out = WalkRules.turns(elapsed, walk.duration)
			local travel = walk.travel
			if (bow or walk.route) and travel then
				-- (walkAround, spaInside, townRing) on a bow or through a doorway or a path they face the way the path goes just ahead,
				-- not the straight line's way
				local ahead = pathAt(walk, math.min(share + 0.02, 1))
				local here = pathAt(walk, share)
				local heading = Vector3.new(ahead.X - here.X, 0, ahead.Z - here.Z)
				if heading.Magnitude > 1e-3 then
					travel = CFrame.lookAt(Vector3.zero, heading).Rotation
				end
			end
			local rotation = if travel
				then walk.from.Rotation:Lerp(travel, into):Lerp(walk.to.Rotation, out)
				else walk.from.Rotation:Lerp(
					walk.to.Rotation,
					WalkRules.eased(progress, walk.duration)
				)
			if not moveTo(walk, CFrame.new(position) * rotation) then
				walks[walk.figure] = nil
			elseif seatOn then
				slideCounterCat(walk, share)
			end
			continue
		end
		local turn = math.clamp(1 - (walk.duration - elapsed) / WalkRules.TURN_SECONDS, 0, 1)
		if not moveTo(walk, CFrame.new(position) * walk.facing:Lerp(walk.to.Rotation, turn)) then
			walks[walk.figure] = nil
		elseif seatOn then
			slideCounterCat(walk, share)
		end
	end
end

local function step(dt: number)
	stepWalks(dt)
	-- every flat customer, walking or standing, laid out from its ground in one write
	FlatFigures.draw()
end

function CustomerWalkController.Init(_controllers: { [string]: any }) end

function CustomerWalkController.Start()
	CollectionService:GetInstanceAddedSignal(WalkRules.TAG):Connect(begin)
	for _, figure in CollectionService:GetTagged(WalkRules.TAG) do
		begin(figure)
	end
	RunService.RenderStepped:Connect(step)
end

return CustomerWalkController
