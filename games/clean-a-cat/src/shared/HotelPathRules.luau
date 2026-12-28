--!strict
-- HotelPathRules: the way a Cat Hotel playroom guest walks from one play spot to the next round the room's pieces
-- (issue 2990, switch hotelPath). Derek, 2026-12-12: "cats walking through cat tunnel diagonally make sure they path
-- around properly not through stuff".
--
-- The room model lists the floor footprint of every piece a walking cat must go round (hotel.py's PLAY_BLOCKS, the
-- room's attribute BLOCKS_ATTRIBUTE) and its walls (BOUNDS_ATTRIBUTE), in the room's own frame about its pivot (X
-- and Z). Each footprint grows by MARGIN, about half a cat's width, into a convex shape: a box stays a box, a round
-- piece becomes an octagon round its circle. The way between two points is the shortest line through the corners of
-- those shapes that crosses none of them (a visibility graph), so it hugs the pieces' corners and runs straight
-- where it can. The pieces a cat stands on or in at either end (the cat tree it climbs, the bed it lies in) do not
-- count for that walk, so it steps straight off or onto them. The tunnel is its two sides, so a cat goes in at one
-- end and comes out of the other.
--
-- HotelService finds the way on the server, times the walk by its length and puts the corners on the cat
-- (PATH_ATTRIBUTE); HotelController and Effects/HotelStroll walk the cat along them on every client.
-- Pure, so tests/specs/HotelPathRules.spec.luau covers it.

local HotelPathRules = {}

HotelPathRules.FLAG = "hotelPath"
HotelPathRules.BLOCKS_ATTRIBUTE = "PlayBlocks" -- on the room model
HotelPathRules.BOUNDS_ATTRIBUTE = "PlayBounds" -- on the room model: "x0,z0,x1,z1"
HotelPathRules.PATH_ATTRIBUTE = "PlayPath" -- on a walking guest: its corners, "x,z;x,z" in world X and Z

HotelPathRules.MARGIN = 0.45 -- studs a footprint grows by: half a cat's width, at guest scale 1
HotelPathRules.WALK_SPEED = 7 -- studs a second, as HotelPlayRules.WALK_SPEED
HotelPathRules.MIN_MOVE = 0.8 -- seconds
HotelPathRules.MAX_MOVE = 6 -- a way round is longer than the straight line, so it may take a little longer
HotelPathRules.MAX_CORNERS = 12 -- the most corners put on a cat (the attribute stays short)
HotelPathRules.LOOK = 0.4 -- studs either side of a point the facing looks over, to round the turns at corners

local EPS = 1e-3
local OCT = math.cos(math.pi / 8)

-- A footprint: "r" a box (its middle, its X axis as a unit vector, its half sizes), "c" a round piece.
export type Block = {
	kind: string,
	x: number,
	z: number,
	ux: number,
	uz: number,
	hx: number,
	hz: number,
	r: number,
}
export type Point = { x: number, z: number }
export type Shape = { points: { Point }, normals: { Point }, cx: number, cz: number, reach: number }
export type Bounds = { x0: number, z0: number, x1: number, z1: number }
export type Room = {
	shapes: { Shape },
	nodes: { Point },
	-- seen[i][j]: node j can be seen from node i with every shape in the way. A lazy room (room's `lazy`) starts with
	-- none and route works out the ones it needs.
	seen: { { [number]: boolean } },
	bounds: Bounds?,
}

local function finite(n: number?): boolean
	return n ~= nil and n == n and n > -1e6 and n < 1e6
end

-- The room's footprints from its attribute. Anything malformed is left out.
function HotelPathRules.parse(raw: unknown): { Block }
	local out: { Block } = {}
	if type(raw) ~= "string" then
		return out
	end
	for entry in string.gmatch(raw, "[^;]+") do
		local fields = string.split(entry, ",")
		local kind = fields[1]
		local nums: { number } = {}
		for i = 2, #fields do
			local n = tonumber(fields[i])
			if not finite(n) then
				nums = {}
				break
			end
			table.insert(nums, n :: number)
		end
		if kind == "c" and #nums == 3 and nums[3] > 0 then
			table.insert(out, {
				kind = "c",
				x = nums[1],
				z = nums[2],
				ux = 1,
				uz = 0,
				hx = 0,
				hz = 0,
				r = nums[3],
			})
		elseif kind == "r" and #nums == 6 and nums[5] > 0 and nums[6] > 0 then
			local len = math.sqrt(nums[3] * nums[3] + nums[4] * nums[4])
			if len > EPS then
				table.insert(out, {
					kind = "r",
					x = nums[1],
					z = nums[2],
					ux = nums[3] / len,
					uz = nums[4] / len,
					hx = nums[5],
					hz = nums[6],
					r = 0,
				})
			end
		end
	end
	return out
end

-- The room's walls from its attribute, or nil.
function HotelPathRules.parseBounds(raw: unknown): Bounds?
	if type(raw) ~= "string" then
		return nil
	end
	local fields = string.split(raw, ",")
	local x0, z0, x1, z1 =
		tonumber(fields[1]), tonumber(fields[2]), tonumber(fields[3]), tonumber(fields[4])
	if
		#fields ~= 4
		or not (finite(x0) and finite(z0) and finite(x1) and finite(z1))
		or (x0 :: number) >= (x1 :: number)
		or (z0 :: number) >= (z1 :: number)
	then
		return nil
	end
	return { x0 = x0 :: number, z0 = z0 :: number, x1 = x1 :: number, z1 = z1 :: number }
end

local function shapeOf(points: { Point }): Shape
	local cx, cz = 0, 0
	for _, p in points do
		cx += p.x
		cz += p.z
	end
	cx /= #points
	cz /= #points
	local normals: { Point } = {}
	for i, a in points do
		local b = points[i % #points + 1]
		local nx, nz = b.z - a.z, -(b.x - a.x)
		local len = math.sqrt(nx * nx + nz * nz)
		nx, nz = nx / len, nz / len
		-- outward: away from the middle
		if nx * (a.x - cx) + nz * (a.z - cz) < 0 then
			nx, nz = -nx, -nz
		end
		table.insert(normals, { x = nx, z = nz })
	end
	local reach = 0 -- the circle round it about its middle
	for _, p in points do
		reach = math.max(reach, math.sqrt((p.x - cx) ^ 2 + (p.z - cz) ^ 2))
	end
	return { points = points, normals = normals, cx = cx, cz = cz, reach = reach }
end

-- A footprint grown by `margin` into a convex shape.
function HotelPathRules.shape(block: Block, margin: number): Shape
	local points: { Point } = {}
	if block.kind == "c" then
		local radius = (block.r + margin) / OCT
		for k = 0, 7 do
			local a = (k + 0.5) * math.pi / 4
			table.insert(
				points,
				{ x = block.x + radius * math.cos(a), z = block.z + radius * math.sin(a) }
			)
		end
	else
		local hx, hz = block.hx + margin, block.hz + margin
		local ux, uz = block.ux, block.uz
		local vx, vz = -uz, ux
		for _, s in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do
			table.insert(points, {
				x = block.x + ux * hx * s[1] + vx * hz * s[2],
				z = block.z + uz * hx * s[1] + vz * hz * s[2],
			})
		end
	end
	return shapeOf(points)
end

-- Whether (x, z) lies inside `shape`, more than `eps` from its edges.
function HotelPathRules.inside(shape: Shape, x: number, z: number, eps: number?): boolean
	local e = eps or EPS
	for i, n in shape.normals do
		local p = shape.points[i]
		if n.x * (x - p.x) + n.z * (z - p.z) > -e then
			return false
		end
	end
	return true
end

-- Whether the line from a to b runs through `shape`'s inside (more than a hair in from its edges; running along an
-- edge or touching a corner is not through).
function HotelPathRules.crosses(
	shape: Shape,
	ax: number,
	az: number,
	bx: number,
	bz: number
): boolean
	local dx, dz = bx - ax, bz - az
	-- a line that stays outside the circle round the shape is not through it: most are settled here
	local px, pz = shape.cx - ax, shape.cz - az
	local along = math.clamp((px * dx + pz * dz) / math.max(dx * dx + dz * dz, 1e-9), 0, 1)
	local ox, oz = px - dx * along, pz - dz * along
	if ox * ox + oz * oz >= shape.reach * shape.reach then
		return false
	end
	local enter, leave = 0, 1
	for i, n in shape.normals do
		local p = shape.points[i]
		local num = n.x * (ax - p.x) + n.z * (az - p.z) + EPS
		local den = n.x * dx + n.z * dz
		if math.abs(den) < 1e-9 then
			if num >= 0 then
				return false
			end
		else
			local t = -num / den
			if den < 0 then
				enter = math.max(enter, t)
			else
				leave = math.min(leave, t)
			end
			if enter >= leave then
				return false
			end
		end
	end
	return leave - enter > 1e-6
end

local function inBounds(bounds: Bounds?, x: number, z: number, margin: number): boolean
	if bounds == nil then
		return true
	end
	return x >= bounds.x0 + margin
		and x <= bounds.x1 - margin
		and z >= bounds.z0 + margin
		and z <= bounds.z1 - margin
end

local NONE: { [number]: boolean } = table.freeze({}) :: any

local function clear(
	shapes: { Shape },
	skip: { [number]: boolean },
	ax: number,
	az: number,
	bx: number,
	bz: number
): boolean
	for i, shape in shapes do
		if not skip[i] and HotelPathRules.crosses(shape, ax, az, bx, bz) then
			return false
		end
	end
	return true
end

-- Whether corner `i` sees corner `j`, worked out once and kept on the room.
local function sees(room: Room, i: number, j: number): boolean
	local row = room.seen[i]
	local known: boolean? = row[j]
	if known ~= nil then
		return known
	end
	local a, b = room.nodes[i], room.nodes[j]
	local ok = clear(room.shapes, NONE, a.x, a.z, b.x, b.z)
	row[j] = ok
	room.seen[j][i] = ok
	return ok
end

-- The room ready for walks: its grown footprints, the corners a walk may turn at and which corners see each other.
-- `lazy` leaves the last part to the walks that need it, so a device is not held up all at once (HotelHopRules).
function HotelPathRules.room(
	blocks: { Block },
	bounds: Bounds?,
	margin: number?,
	lazy: boolean?
): Room
	local m = margin or HotelPathRules.MARGIN
	local shapes: { Shape } = {}
	for _, block in blocks do
		table.insert(shapes, HotelPathRules.shape(block, m))
	end
	local nodes: { Point } = {}
	for _, shape in shapes do
		for _, p in shape.points do
			-- a hair out from the corner, so a walk round it never clips it
			local ox, oz = p.x - shape.cx, p.z - shape.cz
			local len = math.max(math.sqrt(ox * ox + oz * oz), EPS)
			local x, z = p.x + ox / len * 0.02, p.z + oz / len * 0.02
			local free = inBounds(bounds, x, z, m * 0.5)
			if free then
				for _, other in shapes do
					if HotelPathRules.inside(other, x, z) then
						free = false
						break
					end
				end
			end
			if free then
				table.insert(nodes, { x = x, z = z })
			end
		end
	end
	local seen: { { [number]: boolean } } = {}
	for i = 1, #nodes do
		seen[i] = {}
	end
	local room: Room = { shapes = shapes, nodes = nodes, seen = seen, bounds = bounds }
	if not lazy then
		for i = 1, #nodes do
			for j = i + 1, #nodes do
				sees(room, i, j)
			end
		end
	end
	return room
end

-- The shapes a point stands in: the pieces a walk starting or ending there leaves out.
local function under(room: Room, x: number, z: number, into: { [number]: boolean })
	for i, shape in room.shapes do
		if HotelPathRules.inside(shape, x, z, 0) then
			into[i] = true
		end
	end
end

-- The way from a to b: a list of points from a to b, both included, round the room's pieces. A straight line when
-- nothing is in the way, and also when no way round is found (never a walk that stops short).
function HotelPathRules.route(room: Room, ax: number, az: number, bx: number, bz: number): { Point }
	local a: Point, b: Point = { x = ax, z = az }, { x = bx, z = bz }
	local skip: { [number]: boolean } = {}
	under(room, ax, az, skip)
	under(room, bx, bz, skip)
	if clear(room.shapes, skip, ax, az, bx, bz) then
		return { a, b }
	end
	-- A* over the corners: index 0 is a, n + 1 is b. A corner's line of sight is looked at only once going by it could
	-- make the way shorter.
	local nodes = room.nodes
	local n = #nodes
	local left: { number } = table.create(n) -- the straight line from each corner to b: no way there is shorter
	local dist: { [number]: number } = {}
	local prev: { [number]: number } = {}
	local done: { [number]: boolean } = {}
	for i, p in nodes do
		left[i] = math.sqrt((p.x - bx) ^ 2 + (p.z - bz) ^ 2)
		if clear(room.shapes, skip, ax, az, p.x, p.z) then
			dist[i] = math.sqrt((p.x - ax) ^ 2 + (p.z - az) ^ 2)
			prev[i] = 0
		end
	end
	local best = math.huge
	local last: number? = nil
	while true do
		local at: number? = nil
		local low = math.huge
		for i, d in dist do
			if not done[i] and d + left[i] < low then
				at, low = i, d + left[i]
			end
		end
		if at == nil or low >= best then
			break
		end
		local i = at :: number
		done[i] = true
		local p = nodes[i]
		if clear(room.shapes, skip, p.x, p.z, bx, bz) then
			best, last = low, i
		end
		for j = 1, n do
			if not done[j] then
				local q = nodes[j]
				local d = dist[i] + math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2)
				local was = dist[j]
				if (was == nil or d < was) and d + left[j] < best and sees(room, i, j) then
					dist[j] = d
					prev[j] = i
				end
			end
		end
	end
	if last == nil then
		return { a, b }
	end
	local corners: { Point } = {}
	local k = last :: number
	while k ~= 0 do
		table.insert(corners, 1, nodes[k])
		k = prev[k]
	end
	local out: { Point } = { a }
	for _, p in corners do
		table.insert(out, { x = p.x, z = p.z })
	end
	table.insert(out, b)
	return out
end

-- How long the way is, in studs along the floor.
function HotelPathRules.length(points: { Point }): number
	local total = 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		total += math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
	end
	return total
end

-- How long a walk of `distance` studs along the way takes, in seconds.
function HotelPathRules.moveTime(distance: number): number
	return math.clamp(
		distance / HotelPathRules.WALK_SPEED,
		HotelPathRules.MIN_MOVE,
		HotelPathRules.MAX_MOVE
	)
end

-- The point `s` studs along the way (clamped to its ends).
function HotelPathRules.pointAt(points: { Point }, s: number): Point
	if #points == 0 then
		return { x = 0, z = 0 }
	end
	local left = math.max(s, 0)
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local len = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
		if left <= len and len > 0 then
			local u = left / len
			return { x = a.x + (b.x - a.x) * u, z = a.z + (b.z - a.z) * u }
		end
		left -= len
	end
	local last = points[#points]
	return { x = last.x, z = last.z }
end

-- The way the walk faces `s` studs along (a unit vector), looking LOOK either side so it turns round a corner rather
-- than snapping. nil where the way has no length there.
function HotelPathRules.facing(points: { Point }, s: number): Point?
	local total = HotelPathRules.length(points)
	if total < EPS then
		return nil
	end
	local look = math.min(HotelPathRules.LOOK, total / 2)
	local at = math.clamp(s, look, total - look)
	local a = HotelPathRules.pointAt(points, at - look)
	local b = HotelPathRules.pointAt(points, at + look)
	local dx, dz = b.x - a.x, b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	if len < EPS then
		return nil
	end
	return { x = dx / len, z = dz / len }
end

-- The corners of a way (its points less both ends) for the cat's attribute, at most MAX_CORNERS.
function HotelPathRules.encode(points: { Point }): string
	local parts = {}
	for i = 2, math.min(#points - 1, HotelPathRules.MAX_CORNERS + 1) do
		local p = points[i]
		table.insert(parts, string.format("%.2f,%.2f", p.x, p.z))
	end
	return table.concat(parts, ";")
end

-- The corners from a cat's attribute; anything malformed gives no corners (a straight walk).
function HotelPathRules.decode(raw: unknown): { Point }
	local out: { Point } = {}
	if type(raw) ~= "string" or #raw > 400 then
		return out
	end
	for entry in string.gmatch(raw, "[^;]+") do
		local fields = string.split(entry, ",")
		local x, z = tonumber(fields[1]), tonumber(fields[2])
		if #fields ~= 2 or not finite(x) or not finite(z) then
			return {}
		end
		table.insert(out, { x = x :: number, z = z :: number })
		if #out > HotelPathRules.MAX_CORNERS then
			return {}
		end
	end
	return out
end

return HotelPathRules
