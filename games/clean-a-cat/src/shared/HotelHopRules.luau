--!strict
-- HotelHopRules: a Cat Hotel playroom guest's way between two spots when one or both are off the floor (issue 4731,
-- switch hotelHops). Derek, 2026-12-27: "cats in hotel floating across window area to cat tree instead of jumping off
-- window then going to bottom of cat tree and jumping up".
--
-- Why they floated: HotelStrollRules.plan has room for one hop at most. Between two high spots it walked the whole way
-- at the height of one of them (a climb walks at the first spot's height and hops at the end, a drop hops first and
-- walks at the second's), and with less than HOP_MIN between them it had no hop at all. A bed is 0.6 up, so a cat
-- leaving one for a tree walked 0.6 over the floor too.
--
-- With the switch on a trip is a list of legs, each its own step:
--   rise, stretch      as HotelStrollRules, where the cat sits
--   turn, hop          off the first spot, down to the floor beside its piece (foot below)
--   turn, walk         along the floor round the room's pieces (HotelPathRules), its own two among them
--   turn, hop          from the foot of the second spot's piece up onto it
--   turn, settle       to face the spot's way, and it sits
-- Two high spots within DIRECT of each other (two levels of one cat tree, two shelves, a bed beside a tree) are one
-- hop. An end on the floor has no hop. In a hop the cat goes up before it goes over on a climb, and over before it
-- goes down on a drop, so it clears the piece's edge.
--
-- Everything is in the room's own frame (X, Z along the floor, Y up, yaw about Y with 0 facing -Z), in studs; the
-- poses are in cat units. Pure, so tests/specs/HotelHopRules.spec.luau covers it.

local HotelPathRules = require(script.Parent:WaitForChild("HotelPathRules"))
local HotelStrollRules = require(script.Parent:WaitForChild("HotelStrollRules"))

local HotelHopRules = {}

HotelHopRules.FLAG = "hotelHops"

HotelHopRules.RAISED = 0.35 -- studs over the floor: a spot higher than this is reached and left by a jump
HotelHopRules.DIRECT = 3.2 -- studs along the floor: two high spots this close are one jump
HotelHopRules.CLEAR = 0.5 -- studs past the piece's grown footprint a cat lands and takes off
HotelHopRules.MIN_LEAP = 1.5 -- studs: the least a jump covers (a window sill and a shelf have no footprint)
HotelHopRules.SPREAD = 0.8 -- studs: only sides of a piece this close to its nearest side are used
HotelHopRules.WAYS = 16 -- directions tried round a spot
HotelHopRules.DROP_ARC = 0.18 -- of ARC_PER_UNIT's kind, for a drop: a smaller spring before it falls
HotelHopRules.AIR_PER_REACH = 0.05 -- seconds more in the air for each cat unit a hop covers along the floor
HotelHopRules.TURN_FROM = math.rad(8) -- a turn smaller than this takes no time

type Point = HotelPathRules.Point
type Room = HotelPathRules.Room
type Pose = HotelStrollRules.Pose

-- A place a cat stands: where it is and the way it faces.
export type Spot = { x: number, y: number, z: number, yaw: number }

export type Leg = {
	kind: string, -- "rise", "stretch", "turn", "walk", "hop" or "settle"
	start: number, -- seconds from the trip's start
	time: number,
	from: Spot,
	to: Spot,
	way: { Point }?, -- a walk's points
	length: number, -- a walk's studs
}
export type Trip = { legs: { Leg }, total: number, scale: number }

export type Options = {
	scale: number,
	sits: boolean, -- it starts sitting and gets up first
	settles: boolean, -- it sits down at the end
	stretch: boolean,
	budget: number, -- seconds it should end within, as HotelStrollRules.plan
}

export type Frame = { x: number, y: number, z: number, yaw: number, pose: Pose, air: boolean }

-- The yaw that faces along (dx, dz).
function HotelHopRules.yaw(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- The turn from yaw `a` to yaw `b` the short way round.
function HotelHopRules.turn(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

function HotelHopRules.raised(y: number, floor: number): boolean
	return y - floor > HotelHopRules.RAISED
end

local function flat(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
end

-- How far from (x, z) along the unit vector (dx, dz) a point inside `shape` is out of it.
local function exit(
	shape: HotelPathRules.Shape,
	x: number,
	z: number,
	dx: number,
	dz: number
): number
	local out = math.huge
	for i, n in shape.normals do
		local den = n.x * dx + n.z * dz
		if den > 1e-6 then
			local p = shape.points[i]
			out = math.min(out, (n.x * (p.x - x) + n.z * (p.z - z)) / den)
		end
	end
	return if out == math.huge then 0 else math.max(out, 0)
end

-- The way out of a spot that hangs on a wall: straight away from the nearest one, or the way it faces in a room with no
-- walls. The spot's own facing is no guide in a real room: a cat at its bowl looks at the wall.
local function away(room: Room, spot: Spot): number
	local bounds = room.bounds
	if bounds == nil then
		return spot.yaw
	end
	local yaw, low = spot.yaw, math.huge
	for _, wall in
		{
			{ spot.x - bounds.x0, 1, 0 },
			{ bounds.x1 - spot.x, -1, 0 },
			{ spot.z - bounds.z0, 0, 1 },
			{ bounds.z1 - spot.z, 0, -1 },
		}
	do
		if wall[1] < low then
			yaw, low = HotelHopRules.yaw(wall[2], wall[3]), wall[1]
		end
	end
	return yaw
end

-- The place on the floor beside `spot`'s piece where a cat bound for (or coming from) `other` lands or takes off, and
-- whether it is a good one: clear of every piece, inside the walls, with nothing else between it and the spot. It is
-- on one of the piece's nearest sides, the one that makes the walk shortest. A spot with no footprint under it (a
-- window sill, a shelf) hangs on a wall, so the cat leaves it away from that wall.
function HotelHopRules.foot(room: Room, spot: Spot, other: Spot): (Point, boolean)
	local H = HotelHopRules
	local own: { [number]: boolean } = {}
	local stands = false
	for i, shape in room.shapes do
		if HotelPathRules.inside(shape, spot.x, spot.z, 0) then
			own[i] = true
			stands = true
		end
	end
	local bounds = room.bounds
	local margin = HotelPathRules.MARGIN
	local out = if stands then spot.yaw else away(room, spot)
	local tries: { { at: Point, reach: number, cost: number } } = {}
	local least = math.huge
	for k = 0, H.WAYS - 1 do
		local yaw = out + k * 2 * math.pi / H.WAYS
		if not stands and math.abs(H.turn(out, yaw)) > math.pi / 4 + 1e-3 then
			continue
		end
		local dx, dz = -math.sin(yaw), -math.cos(yaw)
		local reach = H.MIN_LEAP
		for i in own do
			reach = math.max(reach, exit(room.shapes[i], spot.x, spot.z, dx, dz) + H.CLEAR)
		end
		local at: Point = { x = spot.x + dx * reach, z = spot.z + dz * reach }
		local ok = bounds == nil
			or (
				at.x >= bounds.x0 + margin
				and at.x <= bounds.x1 - margin
				and at.z >= bounds.z0 + margin
				and at.z <= bounds.z1 - margin
			)
		if ok then
			for i, shape in room.shapes do
				if
					HotelPathRules.inside(shape, at.x, at.z, 0)
					or (not own[i] and HotelPathRules.crosses(shape, spot.x, spot.z, at.x, at.z))
				then
					ok = false
					break
				end
			end
		end
		if ok then
			least = math.min(least, reach)
			table.insert(
				tries,
				{ at = at, reach = reach, cost = reach + flat(at.x, at.z, other.x, other.z) }
			)
		end
	end
	local best: Point? = nil
	local low = math.huge
	for _, try in tries do
		if try.reach <= least + H.SPREAD and try.cost < low then
			best, low = try.at, try.cost
		end
	end
	if best then
		return best, true
	end
	-- shut in on every side: straight out, inside the walls
	local x = spot.x - math.sin(out) * H.MIN_LEAP
	local z = spot.z - math.cos(out) * H.MIN_LEAP
	if bounds then
		x = math.clamp(x, bounds.x0 + margin, bounds.x1 - margin)
		z = math.clamp(z, bounds.z0 + margin, bounds.z1 - margin)
	end
	return { x = x, z = z }, false
end

-- Seconds a hop of `rise` studs up or down and `over` along is in the air, at `scale`.
function HotelHopRules.air(rise: number, over: number, scale: number): number
	return HotelStrollRules.AIR
		+ (HotelStrollRules.AIR_PER_UNIT * math.abs(rise) + HotelHopRules.AIR_PER_REACH * over)
			/ scale
end

-- The trip from `a` to `b` in a room whose floor is at height `floor`.
function HotelHopRules.plan(room: Room, a: Spot, b: Spot, floor: number, options: Options): Trip
	local H, R = HotelHopRules, HotelStrollRules
	local scale = math.max(options.scale, 0.05)
	local legs: { Leg } = {}
	local at: Spot = a
	local function add(kind: string, to: Spot, time: number, way: { Point }?, length: number?)
		table.insert(legs, {
			kind = kind,
			start = 0,
			time = time,
			from = at,
			to = to,
			way = way,
			length = length or 0,
		})
		at = to
	end
	local function turnTo(yaw: number)
		if math.abs(H.turn(at.yaw, yaw)) > H.TURN_FROM then
			add("turn", { x = at.x, y = at.y, z = at.z, yaw = yaw }, R.TURN)
		end
	end
	local function hopTo(x: number, y: number, z: number)
		local yaw = if flat(at.x, at.z, x, z) > 0.05 then H.yaw(x - at.x, z - at.z) else at.yaw
		turnTo(yaw)
		add(
			"hop",
			{ x = x, y = y, z = z, yaw = yaw },
			R.CROUCH + H.air(y - at.y, flat(at.x, at.z, x, z), scale) + R.LAND
		)
	end

	if options.sits then
		add("rise", a, R.RISE)
	end
	if options.stretch then
		add("stretch", a, R.STRETCH)
	end
	local high, higher = H.raised(a.y, floor), H.raised(b.y, floor)
	if high and higher and flat(a.x, a.z, b.x, b.z) <= H.DIRECT then
		hopTo(b.x, b.y, b.z)
	else
		if high then
			local down = H.foot(room, a, b)
			hopTo(down.x, floor, down.z)
		end
		local up: Point = if higher then (H.foot(room, b, at)) else { x = b.x, z = b.z }
		local way = HotelPathRules.route(room, at.x, at.z, up.x, up.z)
		local length = HotelPathRules.length(way)
		if length > 0.05 then
			local first = HotelPathRules.facing(way, 0)
			local last = HotelPathRules.facing(way, length)
			if first then
				turnTo(H.yaw(first.x, first.z))
			end
			add("walk", {
				x = up.x,
				y = if higher then floor else b.y,
				z = up.z,
				yaw = if last then H.yaw(last.x, last.z) else at.yaw,
			}, length / (R.WALK_SPEED * scale), way, length)
		end
		if higher then
			hopTo(b.x, b.y, b.z)
		end
	end
	turnTo(b.yaw)
	if options.settles then
		add("settle", b, R.SETTLE)
	end

	-- over the budget it drops the stretch, then walks faster (HotelStrollRules.plan)
	local fixed, walking, stretching = 0, 0, 0
	for _, leg in legs do
		if leg.kind == "walk" then
			walking += leg.time
		elseif leg.kind == "stretch" then
			stretching += leg.time
		else
			fixed += leg.time
		end
	end
	local drop = fixed + walking + stretching > options.budget
	local fast = 1
	if walking > 0 and fixed + walking > options.budget then
		local left = options.budget - fixed
		fast = if left > 0 then math.min(walking / left, R.FAST_WALK) else R.FAST_WALK
	end
	local kept: { Leg } = {}
	local t = 0
	for _, leg in legs do
		if leg.kind == "stretch" and drop then
			continue
		elseif leg.kind == "walk" then
			leg.time /= fast
		end
		leg.start = t
		t += leg.time
		table.insert(kept, leg)
	end
	return { legs = kept, total = t, scale = scale }
end

local function legAt(trip: Trip, t: number): Leg?
	local found: Leg? = nil
	for _, leg in trip.legs do
		if leg.start > t and found then
			break
		end
		found = leg
	end
	return found
end

-- The trip at `t` seconds in: where the cat is, the way it faces, its pose and whether it is in the air.
function HotelHopRules.at(trip: Trip, t: number): Frame?
	local H, R = HotelHopRules, HotelStrollRules
	local leg = legAt(trip, t)
	if leg == nil then
		return nil
	end
	local a, b = leg.from, leg.to
	local into = math.clamp(t - leg.start, 0, leg.time)
	local u = into / math.max(leg.time, 1e-3)
	local o = R.stand()
	local frame: Frame = { x = b.x, y = b.y, z = b.z, yaw = b.yaw, pose = o, air = false }
	if leg.kind == "rise" then
		R.sit(o, 1 - R.smooth(u))
	elseif leg.kind == "stretch" then
		R.stretch(o, u)
	elseif leg.kind == "turn" then
		frame.yaw = a.yaw + H.turn(a.yaw, b.yaw) * R.smooth(u)
		R.gait(o, u * R.TURN_STEPS, R.TURN_SWING * math.sin(math.pi * u))
	elseif leg.kind == "walk" then
		local s = leg.length * u
		local way = leg.way :: { Point }
		local p = HotelPathRules.pointAt(way, s)
		frame.x, frame.z = p.x, p.z
		frame.y = a.y + (b.y - a.y) * u
		local face = HotelPathRules.facing(way, s)
		if face then
			frame.yaw = H.yaw(face.x, face.z)
		end
		R.gait(o, s / trip.scale / R.GAIT.stride, R.walkAmount(into, leg.time))
	elseif leg.kind == "settle" then
		R.sit(o, R.smooth(u))
	elseif leg.kind == "hop" then
		local air = leg.time - R.CROUCH - R.LAND
		if into < R.CROUCH then
			frame.x, frame.y, frame.z = a.x, a.y, a.z
			R.crouch(o, R.smooth(into / R.CROUCH))
		elseif into < R.CROUCH + air then
			local k = (into - R.CROUCH) / air
			local rise = b.y - a.y
			local climb = rise > 0
			-- up before over on a climb, over before down on a drop
			local over = if climb then k * k else 1 - (1 - k) * (1 - k)
			local up = if climb then 1 - (1 - k) * (1 - k) else k * k
			local arc = R.ARC * trip.scale
				+ (if climb then R.ARC_PER_UNIT else H.DROP_ARC) * math.abs(rise)
			frame.x = a.x + (b.x - a.x) * over
			frame.z = a.z + (b.z - a.z) * over
			frame.y = a.y + rise * up + arc * 4 * k * (1 - k)
			frame.air = true
			R.leapPose(o, k, climb)
		else
			R.land(o, (into - R.CROUCH - air) / R.LAND)
		end
	end
	return frame
end

return HotelHopRules
