--!strict
-- FloorTrail: the tutorial's floor trail, from Design-Agent's tutorial.html step 1. Green arrows on the floor flow
-- from the player's feet to a spot (the next customer, for example), a green ring marks the spot and a gold arrow
-- bobs over it. Behind the live switch tutorialTrail, off by default (rule 16: every first-session change ships
-- behind its own switch). Client only and cosmetic: the parts never collide, catch a ray or touch anything.
--
--   FloorTrail.show(spot, why, plain?, slim?, spotOnly?)   points the way to `spot` (a world position) until hidden
--   FloorTrail.hide()
--   FloorTrail.isShown()
--   FloorTrail.target()     the spot it leads to while shown, else nil
--
-- With the switch trailLine on, it draws Design-Agent's guide line instead (#451): one see-through green band from
-- the player's feet to the spot with an arrowhead at the end, drawn by Motion-FX's Effects/TrailLine, hidden while
-- the player is within TrailRules.LINE_HIDE of the spot; no ring or floating arrow then.
--
-- With the switch goalArrow on (issue 1231, Derek: "it should be arrows at the destinations of where you want them to
-- go/do for each step", for young players who can't read), both looks mark the spot itself: a big gold arrow bobs
-- just over it and a ring pulses on the floor round it, and both stay while the player stands there, until the step
-- is done and the trail is hidden. With the guide line that means the ring and arrow come back, and only the line
-- hides near the spot.
--
-- It follows the player as they walk and never moves them. With reduced motion (Roblox's setting or the comfort
-- toggles) the arrows and the gold arrow hold still. Which step shows it, and when, is the first session's call
-- (issue #5), so nothing here starts it by itself. TrailRules holds the maths.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TrailRules = require(Shared:WaitForChild("TrailRules"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local TrailLine = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("TrailLine"))

local FloorTrail = {}

FloorTrail.FLAG = "tutorialTrail"
FloorTrail.LINE_FLAG = "trailLine"
FloorTrail.GOAL_FLAG = "goalArrow"
-- (switch trailDoor, issue 2004; Sync-Agent's launch path run, 2026-12-07: "the yellow floor line from the kitten
-- pickup to the first tub runs into the shop's front window instead of through the door ... a new player who follows
-- it walks into the wall and gets stuck") In the walk-in spa the trail goes through the doorway whenever the front
-- wall is between the player and the spot: the line bends at the door, and the arrows lead to the door first. The
-- same rule the customers walk by (WalkRules.doorVia).
FloorTrail.DOOR_FLAG = "trailDoor"
-- (switch trailRound, issue 2505) In the walk-in spa the trail goes the way a player walks: through the doorway and
-- round the counter's open end (TrailRules.route), every sample on the floor and never over a prop's top, and the line
-- stops at the edge of the prop it leads to (TrailRules.floorHeights). It takes the doorway itself, so trailDoor is
-- not needed with it.
FloorTrail.ROUND_FLAG = TrailRules.ROUND_FLAG
FloorTrail.ROUND_SAMPLE = 2 -- studs between the ground checks with trailRound, so the cut at a prop is close to it
FloorTrail.SLIM_FLAG = "goalSlim" -- (issue 2623) see FloorTrail.show's `slim`
FloorTrail.ROUND_RADIUS = 4 -- studs back along each leg where a trailRound bend starts
-- (issue 2326, Derek 2026-12-08: "Giant yellow arrow at the end is a little too obnoxious ... you can't even see
-- anything") The marks over the spot are about a third of their old size, lower and see-through.
FloorTrail.GOAL_SIZE = 40 -- px: the goal arrow's box (was 110; the plain arrow is PLAIN_SIZE)
FloorTrail.GOAL_HEIGHT = 2.6 -- studs over the spot: under a cat's head, so the tub and the cat stay in view
FloorTrail.GOAL_BOB = 0.4 -- studs
FloorTrail.GOAL_RING = 3.4 -- studs across
FloorTrail.PLAIN_SIZE = 34 -- px (was 72)
FloorTrail.ARROW_SEEN = 0.35 -- the arrow's see-through, 0 solid
FloorTrail.LIFT = 0.06 -- studs the line floats over the ground under it
FloorTrail.SAMPLE = 4 -- studs between the ground checks along the line
FloorTrail.MAX_SAMPLES = 24

local GREEN = Color3.fromHex("63E87F")
local FLOW = 0.22 * 4 -- spacings a second the arrows flow (the draft's speed, in our spacing)
local ARM = Vector3.new(0.35, 0.08, 1.3) -- one arm of an arrow: width, height, length (studs)
local ARM_ANGLE = math.rad(40)
local RING = 3 -- studs across
local ARROW_HEIGHT = 3 -- studs over the spot
local BOB = 0.3 -- studs
local SOLID = 0.15 -- transparency of a fully shown arrow

type Arrow = { left: Part, right: Part }

local folder: Folder? = nil
local arrows: { Arrow } = {}
local ring: Part? = nil
local marker: BillboardGui? = nil
local spot: Vector3? = nil
local phase = 0
local clock = 0
local stepping: RBXScriptConnection? = nil
local line: TrailLine.Handle? = nil -- the guide line drawn now (trailLine)
local bent: TrailLine.LineHandle? = nil -- (trailDoor) the guide line through the doorway, in place of `line`
local bentAt = 0 -- os.clock() of its last draw
local shownWhy: ArrowGateRules.Why? = nil -- (arrowGate) can the player do it now, is it done
local stays: ((now: number) -> boolean)? = nil -- (arrowGate) whether the trail shown may stay
local shownPlain = false -- shown with `plain` (no goal marks), kept for a re-show on a switch change
local soft = false -- (goalSlim) a goal's Go: the slim line and the small arrow over the spot, no floor ring
local bare = false -- (tripOnce) only the arrow over the spot: nothing on the floor, no line and no ring
local goal = false -- the spot is marked the goalArrow way (big arrow, bigger ring, both looks)
local arrowHidden = false -- (onePointer) the pill pointer points at the pill here, so the arrow over the spot hides

local function part(name: string, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = GREEN
	p.Parent = parent
	return p
end

-- The floor under the player: a short ray down from the root part, past the character and the trail itself. With no
-- floor in reach (a jump), the feet: an R15 body stands HipHeight below its root part, an R6 one on two-stud legs
-- (its HipHeight is 0). Review-QA on #260.
local DOWN = Vector3.new(0, -12, 0)
local R6_LEGS = 2

local RAY_UP = 5 -- studs above the highest point the ground ray starts, so a spot a little lower than the feet
local RAY_DOWN = 30 -- (issue 2326) still finds the ground when the player sinks in or stands on a step
local lastGround = 0

local function groundParams(): RaycastParams
	local skip: { Instance } = {}
	local character = Players.LocalPlayer.Character
	if character then
		table.insert(skip, character)
	end
	local f = folder
	if f then
		table.insert(skip, f)
	end
	local hits = Workspace:FindFirstChild("CleanACat_CounterHits")
	if hits then
		table.insert(skip, hits)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	return params
end

-- The ground under (x, z): a ray down from above `aboveY`, so it works from a point slightly under the surface. A
-- miss gives the last good height. Pure of side effects but the cached last height.
local function groundAt(x: number, z: number, aboveY: number, params: RaycastParams): number
	local start = Vector3.new(x, aboveY + RAY_UP, z)
	local hit = Workspace:Raycast(start, Vector3.new(0, -(RAY_DOWN + RAY_UP), 0), params)
	if hit then
		lastGround = hit.Position.Y
	end
	return lastGround
end

-- The path through `corners` (the feet first, the spot last, a doorway or an aisle corner between), a point every
-- SAMPLE studs, each lifted from the ground under it. Never below the ground at either end. With `onFloor`
-- (trailRound) a sample over a prop's top is kept on the floor and the end stops at the prop it leads to.
local function groundPath(corners: { Vector3 }, onFloor: boolean): { Vector3 }
	local params = groundParams()
	local top = corners[1].Y
	for _, c in corners do
		top = math.max(top, c.Y)
	end
	local sample = if onFloor then FloorTrail.ROUND_SAMPLE else FloorTrail.SAMPLE
	local spots: { Vector3 } = {}
	local heights: { number } = {}
	local along: { number } = {}
	local walked = 0
	for i = 1, #corners - 1 do
		local p, q = corners[i], corners[i + 1]
		local length = Vector3.new(q.X - p.X, 0, q.Z - p.Z).Magnitude
		local pieces = math.clamp(math.ceil(length / sample), 1, FloorTrail.MAX_SAMPLES)
		for k = if i == 1 then 0 else 1, pieces do
			local t = k / pieces
			local x, z = p.X + (q.X - p.X) * t, p.Z + (q.Z - p.Z) * t
			table.insert(spots, Vector3.new(x, 0, z))
			table.insert(heights, groundAt(x, z, top, params))
			table.insert(along, walked + length * t)
		end
		walked += length
	end
	if onFloor then
		local toEnd: { number } = {}
		for i, d in along do
			toEnd[i] = walked - d
		end
		heights = TrailRules.floorHeights(heights, toEnd, corners[1].Y)
	end
	local out: { Vector3 } = {}
	for i, h in heights do
		local at = spots[i]
		table.insert(out, Vector3.new(at.X, h + FloorTrail.LIFT, at.Z))
	end
	return out
end

local function feet(): (Vector3?, number)
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local found = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local humanoid: Humanoid? = if found then found :: Humanoid else nil
	if character == nil or root == nil or not root:IsA("BasePart") then
		return nil, 0
	end
	local rootPart = root :: BasePart
	local skip: { Instance } = { character }
	local f = folder
	if f then
		table.insert(skip, f)
	end
	local hits = Workspace:FindFirstChild("CleanACat_CounterHits") -- (counterPills) the counter cats' tap boxes
	if hits then
		table.insert(skip, hits)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	-- from above the root part, so a player sunk a little into the ground still finds the surface over them (2326)
	local hit = Workspace:Raycast(rootPart.Position + Vector3.new(0, RAY_UP, 0), DOWN * 3, params)
	if hit then
		return rootPart.Position, hit.Position.Y + 0.05
	end
	local legs = if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
		then humanoid.HipHeight
		else R6_LEGS
	return rootPart.Position, rootPart.Position.Y - rootPart.Size.Y / 2 - legs + 0.05
end

-- (trailDoor) The doorway the way from `from` to `to` goes through, or nil: the same side of the walk-in spa's
-- front wall, another spa than the walk-in one, or the switch off.
local function doorway(from: Vector3, to: Vector3): Vector3?
	if not LiveFlags.isOn(FloorTrail.DOOR_FLAG) or not SpaLayout.inside() then
		return nil
	end
	local slot = SpaLayout.slotOf(Players.LocalPlayer)
	if slot == nil then
		return nil
	end
	local door = SpaLayout.slotSpot(SpaLayout.DOOR_SPOT, slot)
	return WalkRules.doorVia(from, to, door.Position, door.LookVector)
end

-- (trailShort) Where the counter's open end is on plot `slot` now, in the plot's own axes. The wall counter
-- (counterWall) is as long as the places the player has bought: the server takes the others out of the plot
-- (CounterGrowService). Its model is looked up once a plot, its places each time.
local wallCounter: { plot: Model, model: Instance }? = nil

local function barEnd(slot: number): number
	local plot = if SpaLayout.counterWall() then SpaLayout.plotModel(slot) else nil
	if plot == nil then
		return TrailRules.BAR_END_X
	end
	local known = wallCounter
	if known == nil or known.plot ~= plot or known.model.Parent == nil then
		local model = plot:FindFirstChild(SpaLayout.COUNTER_WALL_ASSET)
		if model == nil then
			return TrailRules.BAR_END_X
		end
		known = { plot = plot, model = model }
		wallCounter = known
	end
	local places = 0
	for _, piece in (known :: { plot: Model, model: Instance }).model:GetChildren() do
		places = math.max(places, CounterRules.pieceOf(piece.Name) or 0)
	end
	return if places > 0 then TrailRules.wallBarEnd(places) else TrailRules.BAR_END_X
end

-- The corners of the way from `from` to `to`: the feet first, the spot last. With trailRound in the walk-in spa
-- through the doorway and round the counter (TrailRules.route, in the plot's own axes; with trailShort TrailRules.shortWay,
-- which knows the back door too); else through the doorway alone (trailDoor) when the front wall is in the way. The second value is true with trailRound's floor rules.
local function corners(from: Vector3, to: Vector3): ({ Vector3 }, boolean)
	local slot = if SpaLayout.inside() then SpaLayout.slotOf(Players.LocalPlayer) else nil
	if slot and LiveFlags.isOn(FloorTrail.ROUND_FLAG) then
		local frame = SpaLayout.slotFrame(slot)
		local out: { Vector3 } = {}
		local a, b = frame:PointToObjectSpace(from), frame:PointToObjectSpace(to)
		local way: { Vector3 } = if LiveFlags.isOn(TrailRules.SHORT_FLAG)
			then TrailRules.shortWay(a, b, barEnd(slot))
			else TrailRules.route(a, b)
		for i, p in way do
			local world = frame:PointToWorldSpace(p)
			-- the ends stay exactly where they were; the corners take the feet's height
			out[i] = if i == 1 then from else Vector3.new(world.X, from.Y, world.Z)
		end
		out[#out] = to
		return out, true
	end
	local door = doorway(from, to)
	return if door then { from, door, to } else { from, to }, false
end

-- (switch nextCatCarry, issue 3127) The corners of the way the trail would draw from `from` to `to` (the feet first,
-- the spot last), for a walk the game takes the player on (Spa/AutoWalk). Draws nothing.
function FloorTrail.way(from: Vector3, to: Vector3): { Vector3 }
	local points = corners(from, to)
	return points
end

-- The ring on the floor round the spot and the arrow bobbing over it.
local function drawSpot(target: Vector3, floorY: number, still: boolean)
	local r = ring
	if r then
		r.CFrame = CFrame.new(target.X, floorY + 0.05, target.Z) * CFrame.Angles(0, 0, math.rad(90))
		r.Transparency = if soft or bare
			then 1
			elseif still then 0.55
			else 0.55 + 0.2 * (0.5 + 0.5 * math.sin(clock * 2 * math.pi / 2.2))
	end
	local m = marker
	if m then
		local height = if goal then FloorTrail.GOAL_HEIGHT else ARROW_HEIGHT
		local reach = if goal then FloorTrail.GOAL_BOB else BOB
		local bob = if still then 0 else reach * math.abs(math.sin(clock * math.pi / 0.55))
		m.StudsOffsetWorldSpace = Vector3.new(0, height + bob, 0)
	end
end

local function draw(dt: number)
	local target, f = spot, folder
	if target == nil or f == nil then
		return
	end
	local still = Comfort.reducedMotion()
	if not still then
		phase = (phase + dt * FLOW) % 1
		clock += dt
	end
	local from, floorY = feet()
	-- (trailDoor, trailRound) to the doorway or the counter's end first while a wall or the counter is in the way
	local lead = if from then corners(from, target)[2] else target
	local marks = if from
		then TrailRules.marks(from, lead, floorY, if still then 0.5 else phase)
		else {}
	for index = 1, TrailRules.MAX_MARKS do
		local arrow = arrows[index]
		if arrow == nil then
			arrow = { left = part("Left", f), right = part("Right", f) }
			arrow.left.Size, arrow.right.Size = ARM, ARM
			arrows[index] = arrow
		end
		local mark = marks[index]
		if mark == nil then
			arrow.left.Transparency, arrow.right.Transparency = 1, 1
		else
			local seen = SOLID + (1 - SOLID) * mark.fade
			arrow.left.Transparency, arrow.right.Transparency = seen, seen
			-- two arms meeting at the tip, like a ">" lying on the floor pointing the way
			local facing = CFrame.lookAt(mark.position, mark.position + mark.direction)
			local tip = facing * CFrame.new(0, ARM.Y / 2, -ARM.Z / 2)
			arrow.left.CFrame = tip * CFrame.Angles(0, ARM_ANGLE, 0) * CFrame.new(0, 0, ARM.Z / 2)
			arrow.right.CFrame = tip * CFrame.Angles(0, -ARM_ANGLE, 0) * CFrame.new(0, 0, ARM.Z / 2)
		end
	end
	drawSpot(target, floorY, still)
end

local function dropBent()
	local drawn = bent
	bent = nil
	if drawn then
		drawn.destroy()
	end
end

local function dropLine()
	local drawn = line
	line = nil
	if drawn then
		drawn.destroy()
	end
	dropBent()
end

-- (tripOnce, issue 4719) Only the arrow bobbing over the spot.
local function drawBare(dt: number)
	local target = spot
	if target == nil then
		return
	end
	local still = Comfort.reducedMotion()
	if not still then
		clock += dt
	end
	drawSpot(target, target.Y, still)
end

-- The guide line, redrawn from the feet each frame; gone while the player is near the spot. With goalArrow the
-- spot's ring and arrow stay.
local function drawLine(dt: number)
	local target = spot
	local from, floorY = feet()
	if target == nil or from == nil then
		dropLine()
		return
	end
	if goal then
		local still = Comfort.reducedMotion()
		if not still then
			clock += dt
		end
		drawSpot(target, floorY, still)
	end
	local a = Vector3.new(from.X, floorY, from.Z)
	local b = Vector3.new(target.X, floorY, target.Z)
	if not TrailRules.lineShown(a, b) then
		dropLine()
		return
	end
	local way, onFloor = corners(a, b)
	if onFloor and #way > 2 then
		-- (trailRound) wide round bends at the doorway and the counter's end before the ground samples: rounded
		-- after sampling, a bend is only one sample spacing wide and looks jagged
		way = TrailLine.smooth(way, FloorTrail.ROUND_RADIUS, 8)
	end
	-- (2326) every point on the ground under it, so a step or a kerb never hides the line
	local path = groundPath(way, onFloor)
	if #path < 2 then
		dropLine() -- (trailRound) close to the tub nothing is left outside it to draw
		return
	end
	if #way > 2 then
		-- (trailDoor, trailRound) legs: to the doorway, round the counter and on to the spot
		local straight = line
		line = nil
		if straight then
			straight.destroy()
		end
		local now = os.clock()
		local drawer: TrailLine.LineHandle
		if bent then
			drawer = bent
		else
			drawer = TrailLine.new(nil, soft)
			bent = drawer
			bentAt = now
		end
		drawer.draw(path, math.min(now - bentAt, 0.1))
		bentAt = now
		return
	end
	dropBent()
	local drawn = line
	if drawn then
		drawn.draw(path)
	else
		line = TrailLine.show(path, soft)
	end
end

-- (switch onePointer, issue 1612, Derek 2026-12-03: "multiple arrows pointing for things now during tutorial fix
-- that") Hides the arrow over the spot while `on` (Controllers/PillPointerController's hand points at the pill there,
-- so one arrow per target); the floor ring stays.
function FloorTrail.hideArrow(on: boolean)
	arrowHidden = on
	local m = marker
	if m then
		m.Enabled = not on
	end
end

-- Where the trail leads now, or nil (Controllers/PillPointerController points at the prompt there, issue 861)
function FloorTrail.target(): Vector3?
	return if FloorTrail.isShown() then spot else nil
end

function FloorTrail.isShown(): boolean
	return spot ~= nil
end

function FloorTrail.hide()
	spot = nil
	dropLine()
	local connection = stepping
	if connection then
		connection:Disconnect()
		stepping = nil
	end
	local f = folder
	if f then
		f:Destroy()
	end
	folder, ring, marker, arrows = nil, nil, nil, {}
	goal = false
	soft = false
	bare = false
	shownWhy, stays = nil, nil
end

-- (arrowGate, issue 4607) Takes the trail away only while it still leads to `mine`: several guides share the one
-- trail, and one that ended took away another's. With the switch off it goes whoever showed it, as before.
function FloorTrail.hideOwn(mine: Vector3?)
	if not LiveFlags.isOn(ArrowGateRules.FLAG) or (mine ~= nil and spot == mine) then
		FloorTrail.hide()
	end
end

-- One frame: gone when its Why says so, else drawn by `drawn`.
local function step(drawn: (dt: number) -> ()): (dt: number) -> ()
	return function(dt: number)
		local may = stays
		if may ~= nil and not may(os.clock()) then
			FloorTrail.hide()
			return
		end
		drawn(dt)
	end
end

-- The ring and the arrow that mark the spot, in folder `f`.
local function markSpot(f: Folder, target: Vector3)
	local across = if goal then FloorTrail.GOAL_RING else RING
	local r = part("Ring", f)
	r.Shape = Enum.PartType.Cylinder
	r.Size = Vector3.new(0.1, across, across)
	local anchor = part("ArrowAnchor", f)
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.CFrame = CFrame.new(target)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Arrow"
	gui.Adornee = anchor
	gui.AlwaysOnTop = true
	local size = if goal then FloorTrail.GOAL_SIZE else FloorTrail.PLAIN_SIZE
	gui.Size = UDim2.fromOffset(size, size)
	gui.LightInfluence = 0
	gui.Parent = anchor
	local box = Instance.new("CanvasGroup") -- one see-through layer for the whole arrow (2326)
	box.Name = "IconBox"
	box.GroupTransparency = FloorTrail.ARROW_SEEN
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	box.Rotation = -90 -- the left-pointing arrow turned to point down at the spot
	box.Parent = gui
	Icons.draw("Pointer", box)
	gui.Enabled = not arrowHidden
	if soft or bare then
		r.Transparency = 1 -- (goalSlim) the spot is up on the counter: a floor ring there would sit inside it
	end
	ring, marker = r, gui
end

-- `why`: can the player do it now, is it done (ArrowGateRules): the trail goes by itself the moment either says so.
-- `plain`: never the goalArrow marks (the opening's box has Motion-FX's own arrow, switch boxArrow, issue 1226).
-- `slim` (switch goalSlim, issue 2623): a goal's Go, a slight line and the small arrow over the spot (the first cat
-- on the counter), with no floor ring.
-- `spotOnly` (switch tripOnce, issue 4719): the arrow over the spot and nothing else, no line, arrows or ring.
function FloorTrail.show(
	target: Vector3,
	why: ArrowGateRules.Why,
	plain: boolean?,
	slim: boolean?,
	spotOnly: boolean?
)
	FloorTrail.hide()
	if not ArrowGateRules.may(why, LiveFlags.isOn) then
		return
	end
	local wantLine = LiveFlags.isOn(FloorTrail.LINE_FLAG)
	if not (LiveFlags.isOn(FloorTrail.FLAG) or wantLine) then
		return
	end
	spot = target
	shownWhy, stays = why, ArrowGateRules.watch(why, LiveFlags.isOn)
	goal = LiveFlags.isOn(FloorTrail.GOAL_FLAG) and plain ~= true
	shownPlain = plain == true
	soft = slim == true and LiveFlags.isOn(FloorTrail.SLIM_FLAG)
	bare = spotOnly == true
	phase, clock = 0, 0
	if bare then
		local f = Instance.new("Folder")
		f.Name = "PH_TutorialSpot"
		markSpot(f, target)
		f.Parent = Workspace
		folder = f
		stepping = RunService.RenderStepped:Connect(step(drawBare))
		drawBare(0)
		return
	end
	if wantLine then
		local f = Instance.new("Folder") -- kept so the feet's ray skips it, as with the chevrons
		f.Name = "PH_TutorialLine"
		if goal then
			markSpot(f, target)
		end
		f.Parent = Workspace
		folder = f
		stepping = RunService.RenderStepped:Connect(step(drawLine))
		drawLine(0)
		return
	end
	local f = Instance.new("Folder")
	f.Name = "PH_TutorialTrail"
	markSpot(f, target)
	f.Parent = Workspace
	folder = f
	stepping = RunService.RenderStepped:Connect(step(draw))
	draw(0)
end

local function onSwitch()
	local target = spot
	if target == nil then
		return
	end
	local why = shownWhy or ArrowGateRules.during(function(): boolean
		return false
	end)
	if LiveFlags.isOn(FloorTrail.FLAG) or LiveFlags.isOn(FloorTrail.LINE_FLAG) then
		FloorTrail.show(target, why, shownPlain, soft, bare) -- the other look, the same spot
	else
		FloorTrail.hide()
	end
end

ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FloorTrail.FLAG)
	:Connect(onSwitch)
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FloorTrail.LINE_FLAG)
	:Connect(onSwitch)
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FloorTrail.GOAL_FLAG)
	:Connect(onSwitch)

return FloorTrail
