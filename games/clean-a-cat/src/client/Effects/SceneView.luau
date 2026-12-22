--!strict
-- SceneView: picks where a scene's camera stands so that what it shows is in plain sight (switch sceneSure, issue
-- 3944). Derek, 2026-12-22: "finishing builds still puts your camera in walls do a qa check for every build and level
-- and make sure this is perfect this is supposed to be the satisfying payoff after a long wait".
--
-- Why sceneClear (issue 3725) still put the camera in walls, as the scene check (tools/cloudcheck/scenecheck) showed:
--   * it tried each side with one ray from the build's middle out to the camera. That says nothing about a wall
--     beside the camera (Waiting seats, the Fourth Tub, the Fish Tank: a wall filled a third of the screen), and a
--     ray never meets the part it starts in, so a sign on the front wall looked clear from inside the spa;
--   * with every side blocked it still took the clearest one, at a fifth of the distance at least: in the wall;
--   * the game's rays cannot see scenery with CanQuery off, and every catalogue build is placed that way.
-- Here a spot is only used after it is tested the way the player will see it:
--   room    nothing a player can see stands within ROOM studs of the camera (also not round it: a part's box that
--           holds the camera counts), by Workspace:GetPartBoundsInRadius
--   near    nine rays over the screen, each NEAR of the way to what the camera looks at, meet nothing: no wall,
--           lamp or shelf fills a corner of the picture
--   seen    rays from the camera reach the box that must be shown (toward its middle, face middles and corners):
--           at least SEEN of them, and always the one to its middle
-- Spots are tried in order: the side the player's camera is on first, then turned round the box (TURNS); at the
-- framing distance, then higher, nearer, and last from below (STEPS: a lamp under the ceiling is seen from under
-- it). The first spot that passes is taken. If none does, the best one that has room, a clear screen and LEAST of
-- the box in sight; else nil, and the caller plays no camera scene at all: never a wall.
-- Scenery with CanQuery off is tested with this module's own box maths (SceneView.extras).
--
--   SceneView.on() -> boolean                             the switch
--   SceneView.order(turns?, steps?) -> { Try }            pure: every spot to try, in order
--   SceneView.turned(v, degrees) -> Vector3               pure: a flat way turned round the up axis
--   SceneView.eye(focus, toward, try, dist, side) -> Vector3   pure: where the camera stands for a try
--   SceneView.points(half) -> { Vector3 }                 pure: the box points that must be seen, in the box's frame
--   SceneView.enter(o, d, half) -> number                 pure: where (0 to 1) a ray from o by d enters a box of half
--                                                         size `half` round the origin; 0 inside it, 1 for a miss
--   SceneView.grid(tanH, tanV) -> { Vector3 }             pure: the nine screen rays, in the camera's frame
--   SceneView.extras(root, skip) -> { Extra }             the seen parts under root that rays skip (CanQuery off)
--   SceneView.clear(from, way, skip, extras?) -> boolean  nothing seen stands along from + way
--   SceneView.pick(spec) -> Pick?                         the spot, or nil when there is none
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SceneView = {}

SceneView.FLAG = "sceneSure"
SceneView.TURNS =
	table.freeze({ 0, 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 }) :: { number } -- degrees
SceneView.ROOM = 1.5 -- studs round the camera with nothing in them
SceneView.NEAR = 0.4 -- share of the way to the focus the screen rays run
SceneView.SEEN = 0.75 -- share of the box's points in plain sight for a spot to be taken at once
SceneView.LEAST = 0.6 -- share for the best spot left when none reaches SEEN
SceneView.GROW = 0.3 -- studs the box is grown by: a ray that gets this near a face has reached it
SceneView.INSET = 0.8 -- the points sit this share of the way out from the box's middle
SceneView.GONE = 0.98 -- a part this see-through or more is not there (glass is)
SceneView.HIDDEN = 0.9 -- LocalTransparencyModifier: hidden on this device

export type Step = { out: number, up: number }
export type Try = { turn: number, out: number, up: number }

-- `out` is the share of the framing distance, `up` the camera's height over the focus as a share of that distance.
SceneView.STEPS = table.freeze({
	table.freeze({ out = 1, up = 0.15 }),
	table.freeze({ out = 1, up = 0.4 }),
	table.freeze({ out = 0.8, up = 0.15 }),
	table.freeze({ out = 0.8, up = 0.4 }),
	table.freeze({ out = 0.62, up = 0.15 }),
	table.freeze({ out = 0.62, up = 0.4 }),
	table.freeze({ out = 0.8, up = 0.75 }),
	table.freeze({ out = 0.62, up = 0.75 }),
	table.freeze({ out = 1, up = -0.15 }),
	table.freeze({ out = 0.8, up = -0.4 }),
	table.freeze({ out = 0.62, up = -0.4 }),
}) :: { Step }

function SceneView.on(): boolean
	local ok, on = pcall(function(): boolean
		local shared = ReplicatedStorage:FindFirstChild("Shared")
		local module = if shared then shared:FindFirstChild("LiveFlags") else nil
		if not (module and module:IsA("ModuleScript")) then
			return false
		end
		local LiveFlags = require(module) :: any
		return LiveFlags.isOn(SceneView.FLAG) == true
	end)
	return ok and on
end

-- Every spot to try, in order: each step at every turn before the next step.
function SceneView.order(turns: { number }?, steps: { Step }?): { Try }
	local list: { Try } = {}
	for _, step in steps or SceneView.STEPS do
		for _, turn in turns or SceneView.TURNS do
			table.insert(list, { turn = turn, out = step.out, up = step.up })
		end
	end
	return list
end

-- `v` turned `degrees` round the up axis (as CFrame.Angles(0, rad, 0) * v).
function SceneView.turned(v: Vector3, degrees: number): Vector3
	local a = math.rad(degrees)
	local c, s = math.cos(a), math.sin(a)
	return Vector3.new(v.X * c + v.Z * s, v.Y, -v.X * s + v.Z * c)
end

-- Where the camera stands for `try`: `dist` out from `focus` on the flat way `toward` (turned), `side` studs to its
-- side and up by the try's share, all scaled by the try's `out`.
function SceneView.eye(
	focus: Vector3,
	toward: Vector3,
	try: Try,
	dist: number,
	side: number
): Vector3
	local way = SceneView.turned(toward, try.turn)
	local across = Vector3.new(way.Z, 0, -way.X) -- up cross way
	return focus + (way * dist + across * side + Vector3.new(0, dist * try.up, 0)) * try.out
end

-- The points of a box of half size `half` that must be seen, in its own frame: the middle first, then the eight
-- corners and six face middles, INSET of the way out.
function SceneView.points(half: Vector3): { Vector3 }
	local points: { Vector3 } = { Vector3.zero }
	local h = half * SceneView.INSET
	for _, x in { -1, 0, 1 } do
		for _, y in { -1, 0, 1 } do
			for _, z in { -1, 0, 1 } do
				local zeros = (if x == 0 then 1 else 0)
					+ (if y == 0 then 1 else 0)
					+ (if z == 0 then 1 else 0)
				if zeros == 0 or zeros == 2 then
					table.insert(points, Vector3.new(h.X * x, h.Y * y, h.Z * z))
				end
			end
		end
	end
	return points
end

local function slab(o: number, d: number, h: number, tmin: number, tmax: number): (number?, number)
	if math.abs(d) < 1e-9 then
		if o < -h or o > h then
			return nil, tmax
		end
		return tmin, tmax
	end
	local t1, t2 = (-h - o) / d, (h - o) / d
	if t1 > t2 then
		t1, t2 = t2, t1
	end
	local low, high = math.max(tmin, t1), math.min(tmax, t2)
	if low > high then
		return nil, high
	end
	return low, high
end

-- Where a ray from `o` by `d` (0 at o, 1 at o + d) enters the box of half size `half` round the origin: 0 when it
-- starts inside, 1 when it never gets there.
function SceneView.enter(o: Vector3, d: Vector3, half: Vector3): number
	local tmin: number?, tmax = 0, 1
	tmin, tmax = slab(o.X, d.X, half.X, 0, tmax)
	if tmin == nil then
		return 1
	end
	tmin, tmax = slab(o.Y, d.Y, half.Y, tmin, tmax)
	if tmin == nil then
		return 1
	end
	tmin, tmax = slab(o.Z, d.Z, half.Z, tmin, tmax)
	if tmin == nil then
		return 1
	end
	return tmin
end

-- The nine screen rays in the camera's own frame (it looks down -Z), each reaching depth 1: the middle, the edges'
-- middles and the corners, nine tenths of the way out, for half fields of view `tanH` across and `tanV` up.
function SceneView.grid(tanH: number, tanV: number): { Vector3 }
	local rays: { Vector3 } = {}
	for _, x in { 0, -0.9, 0.9 } do
		for _, y in { 0, -0.9, 0.9 } do
			table.insert(rays, Vector3.new(x * tanH, y * tanV, -1))
		end
	end
	return rays
end

-- From here on: instances. Nothing below runs in the specs.

export type Extra = { part: BasePart, frame: CFrame, half: Vector3, at: Vector3, reach: number }

local function seen(part: BasePart): boolean
	return part.Transparency < SceneView.GONE and part.LocalTransparencyModifier < SceneView.HIDDEN
end

-- The parts under `root` a player sees but the game's rays skip (CanQuery off), less everything in or under `skip`.
function SceneView.extras(root: Instance, skip: { Instance }): { Extra }
	local skipped: { [Instance]: boolean } = {}
	for _, item in skip do
		skipped[item] = true
	end
	local list: { Extra } = {}
	local function walk(node: Instance)
		if skipped[node] then
			return
		end
		if node:IsA("BasePart") then
			local part = node :: BasePart
			if not part.CanQuery and seen(part) then
				table.insert(list, {
					part = part,
					frame = part.CFrame,
					half = part.Size / 2,
					at = part.Position,
					reach = part.Size.Magnitude / 2,
				})
			end
		end
		for _, child in node:GetChildren() do
			walk(child)
		end
	end
	walk(root)
	return list
end

local function extraOnRay(extras: { Extra }, from: Vector3, way: Vector3): boolean
	local length = way.Magnitude
	if length < 1e-6 then
		return false
	end
	local unit = way / length
	for _, extra in extras do
		-- a quick ball test first
		local to = extra.at - from
		local along = math.clamp(to:Dot(unit), 0, length)
		if (to - unit * along).Magnitude <= extra.reach then
			local o = extra.frame:PointToObjectSpace(from)
			local d = extra.frame:VectorToObjectSpace(way)
			if SceneView.enter(o, d, extra.half) < 1 then
				return true
			end
		end
	end
	return false
end

-- `point` is within `radius` of the box of half size `half` at `frame` (inside it counts).
local function boxNear(frame: CFrame, half: Vector3, point: Vector3, radius: number): boolean
	local p = frame:PointToObjectSpace(point)
	local off = Vector3.new(
		math.max(math.abs(p.X) - half.X, 0),
		math.max(math.abs(p.Y) - half.Y, 0),
		math.max(math.abs(p.Z) - half.Z, 0)
	)
	return off.Magnitude <= radius
end

local function extraNear(extras: { Extra }, point: Vector3, radius: number): boolean
	for _, extra in extras do
		if
			(extra.at - point).Magnitude <= extra.reach + radius
			and boxNear(extra.frame, extra.half, point, radius)
		then
			return true
		end
	end
	return false
end

type Look = { params: RaycastParams, list: { Instance }, extras: { Extra } }

local function lookFor(skip: { Instance }, extras: { Extra }?): Look
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	return { params = params, list = table.clone(skip), extras = extras or {} }
end

-- Nothing a player sees stands along from + way. A part that is not seen is looked past, and remembered.
local function clearWith(look: Look, from: Vector3, way: Vector3): boolean
	for _ = 1, 12 do
		look.params.FilterDescendantsInstances = look.list
		local hit = Workspace:Raycast(from, way, look.params)
		if hit == nil then
			break
		end
		local part = hit.Instance
		if part:IsA("BasePart") and not seen(part :: BasePart) then
			table.insert(look.list, part)
		else
			return false
		end
	end
	return not extraOnRay(look.extras, from, way)
end

function SceneView.clear(
	from: Vector3,
	way: Vector3,
	skip: { Instance },
	extras: { Extra }?
): boolean
	return clearWith(lookFor(skip, extras), from, way)
end

-- Nothing a player sees stands within `radius` of `point`, or round it.
local function roomWith(look: Look, point: Vector3, radius: number): boolean
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = look.list
	-- the engine answers by each part's upright bounds, which for a turned part reach well past it: each answer is
	-- measured again against the part's own box, so a slanted beam across the room does not rule the room out
	for _, part in Workspace:GetPartBoundsInRadius(point, radius, overlap) do
		if seen(part) and boxNear(part.CFrame, part.Size / 2, point, radius) then
			return false
		end
	end
	return not extraNear(look.extras, point, radius)
end

function SceneView.room(
	point: Vector3,
	radius: number,
	skip: { Instance },
	extras: { Extra }?
): boolean
	return roomWith(lookFor(skip, extras), point, radius)
end

export type Spec = {
	box: CFrame, -- the box that must be seen
	size: Vector3,
	focus: Vector3, -- what the camera looks at
	toward: Vector3, -- the flat way from the box to the side tried first (the player's)
	dist: number, -- the framing distance
	side: number, -- studs the camera stands to the side of that way
	fov: number, -- vertical field of view, degrees
	viewport: Vector2,
	skip: { Instance }, -- looked past: the scene's own copies, the hidden real build, characters
	extras: { Extra }?, -- SceneView.extras
	-- things that stand on the box (the wash tub on its mat): the camera never stands in them and they never fill
	-- the screen, but they are part of the picture, not a wall, so the box is looked for past them
	carried: { Instance }?,
	turns: { number }?,
	steps: { Step }?,
}

export type Pick = {
	eye: Vector3,
	toward: Vector3, -- the flat way from the box to the camera that was taken
	out: number, -- the share of the framing distance
	seen: number, -- the share of the box's points in sight
	sure: boolean, -- it reached SEEN
}

function SceneView.pick(spec: Spec): Pick?
	local look = lookFor(spec.skip, spec.extras)
	local sight = look
	local carried = spec.carried
	if carried and #carried > 0 then
		local past = table.clone(spec.skip)
		table.move(carried, 1, #carried, #past + 1, past)
		local kept: { Extra } = {}
		local given: { Extra } = spec.extras or {}
		for _, extra in given do
			local onIt = false
			for _, thing in carried do
				if (extra.part :: Instance) == thing or extra.part:IsDescendantOf(thing) then
					onIt = true
					break
				end
			end
			if not onIt then
				table.insert(kept, extra)
			end
		end
		sight = lookFor(past, kept)
	end
	local half = spec.size / 2
	local grown = half + Vector3.new(SceneView.GROW, SceneView.GROW, SceneView.GROW)
	local points = SceneView.points(half)
	local aspect = if spec.viewport.Y > 0 then spec.viewport.X / spec.viewport.Y else 16 / 9
	local tanV = math.tan(math.rad(math.clamp(spec.fov, 20, 100)) / 2)
	local rays = SceneView.grid(tanV * aspect, tanV)
	local best: Pick? = nil
	for _, try in SceneView.order(spec.turns, spec.steps) do
		local eye = SceneView.eye(spec.focus, spec.toward, try, spec.dist, spec.side)
		local o = spec.box:PointToObjectSpace(eye)
		local inBox = math.abs(o.X) <= grown.X
			and math.abs(o.Y) <= grown.Y
			and math.abs(o.Z) <= grown.Z
		if inBox or not roomWith(look, eye, SceneView.ROOM) then
			continue
		end
		local view = CFrame.lookAt(eye, spec.focus)
		local depth = (spec.focus - eye).Magnitude * SceneView.NEAR
		local open = true
		for _, ray in rays do
			if not clearWith(look, eye, view:VectorToWorldSpace(ray) * depth) then
				open = false
				break
			end
		end
		if not open then
			continue
		end
		local count = 0
		local need = math.ceil(SceneView.LEAST * #points)
		for index, point in points do
			-- from the camera to where the ray to this point enters the box. The camera stands in the open (room),
			-- so every part on the way is met from outside: a ray never meets the part it starts in, which is why
			-- these do not run from the box outward (a sign's box reaches into the wall it hangs on)
			local t = SceneView.enter(o, point - o, grown)
			local at = spec.box:PointToWorldSpace(o + (point - o) * t)
			if clearWith(sight, eye, at - eye) then
				count += 1
			elseif index == 1 then
				break -- the middle of the box must be in sight
			end
			if count + (#points - index) < need then
				break -- it can no longer reach LEAST
			end
		end
		if count < need then
			continue
		end
		local share = count / #points
		local pick: Pick = {
			eye = eye,
			toward = SceneView.turned(spec.toward, try.turn),
			out = try.out,
			seen = share,
			sure = share >= SceneView.SEEN,
		}
		if pick.sure then
			return pick
		end
		if share >= SceneView.LEAST and (best == nil or share > best.seen) then
			best = pick
		end
	end
	return best
end

return SceneView
