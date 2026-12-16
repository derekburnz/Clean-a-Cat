--!strict
-- FoamWrap: where the Foam up coat's puffs go when they wrap the whole cat (switch foamWrap, issue 3336). Derek,
-- 2026-12-16: "the foam always missing the same places and looks ugly". Pure rules: boxes in, puffs out, no
-- Instances, so the specs can run it. Effects/FoamCoat turns the cat's parts into the boxes and the puffs into parts.
--
-- What was wrong with the coat before (drawn from the model files, library/areas/motion-fx/tools/foam_wrap_sheet.py):
--   the same bare spots   the face guard was a whole slab of space: nothing in front of the rearmost head part at or
--                         above a line well under the chin, and nothing within a clump of any head part (ears, hats,
--                         hidden fluff). On a sitting cat that is the top half of the chest, the shoulders, the neck
--                         and the upper back, on every cat and every wash. The twelve lather areas also leave out the
--                         hind paws, the tail's length and the head's back.
--   the puff grid         the head's sides were laid on a plain grid with no jitter, and each face of an area on its
--                         own grid, one size range each, so rows and columns showed.
--   the clumps at the base   only the haunches, rump and front legs were left, so all the foam sat low.
--
-- The wrap instead:
--   1. takes the cat's own blocks (body, head, legs, tail: `carriers`) and scatters candidate points over every
--      face that looks out or up, a little jittered, PITCH apart. A point that another block covers, that a hat or a
--      back prop covers (`blocks`) or that lies on the floor is dropped.
--   2. throws puffs at the candidates in a random order, the big ones first, then the middle ones, then the small
--      ones into the gaps that are left: a puff is kept only when it is CLOSE of both radii away from every puff
--      already there. Neighbours overlap, sizes mix, there is no grid, and the gaps that stay are small and somewhere
--      else on every wash.
--   3. keeps the face clear with one exact rule, in the head's own frame: no part of any puff may be in front of a
--      plane FACE_INSET behind the face while it is above a line CHIN under the chin. So the head's top, sides and
--      back and the chest under the chin take foam, and the eyes, nose and mouth cannot. Ears stay out of the foam.
--   4. never drops puffs at random for the part budget: the smallest go first, so a budget cut cannot open a hole.
--
--   FoamWrap.plan(input, rand, pause?) -> { Puff }   `pause` is called often: FoamCoat yields in it, so the
--                                                    layout never holds a frame on a slow phone
--   FoamWrap.inFace(guard, at, r) -> boolean      pure: a puff of radius r at `at` would touch the face's space
--   FoamWrap.guardOf(head, width) -> Guard
--   FoamWrap.outside(box, point) -> number        how far the point is outside the box (0 inside)
--   FoamWrap.localOf(box, point) -> Vector3       the point in the box's own frame
local FoamWrap = {}

FoamWrap.FLAG = "foamWrap"

-- A block in the cat's own space (the cat faces -Z): its middle, its three unit axes and half its size along each.
export type Box = { at: Vector3, x: Vector3, y: Vector3, z: Vector3, half: Vector3, kind: string? }
-- The face's space in the head's frame: in front of `front` (along the head's z) and above `chin` (along its y).
export type Guard = { at: Vector3, x: Vector3, y: Vector3, z: Vector3, front: number, chin: number }
export type Lump = { at: Vector3, r: number }
-- A puff: the carrier it rides (index in input.carriers), its middle in that carrier's own frame, its radius, when
-- it comes in the growing order, and the small ball on its side, if it has one.
export type Puff = { on: number, at: Vector3, r: number, order: number, kind: string, lump: Lump? }
export type Input = {
	carriers: { Box }, -- the cat's own blocks; kind is "body", "head", "leg" or "tail"
	blocks: { Box }, -- hats and props: foam under them would never be seen
	ears: { Box },
	head: Box?, -- the head's main block: its -z side is the face
	width: number, -- the body's width; every size is a share of it
	tier: string, -- "low" on phones
	max: number, -- parts at most, lumps counted
}

-- Shares of the body's width.
FoamWrap.PITCH = table.freeze({ low = 0.1, high = 0.08 }) -- between candidate points
-- Puff radii: big, middle, small. Phones get fewer, bigger puffs.
FoamWrap.SIZES = table.freeze({
	low = table.freeze({
		table.freeze({ 0.215, 0.245 }),
		table.freeze({ 0.165, 0.195 }),
		table.freeze({ 0.12, 0.15 }),
	}),
	high = table.freeze({
		table.freeze({ 0.165, 0.195 }),
		table.freeze({ 0.12, 0.15 }),
		table.freeze({ 0.075, 0.105 }),
	}),
})
-- The biggest size each kind of block takes (1 big, 2 middle, 3 small): big mounds only on the body, so the head
-- keeps its shape and the legs and tail stay slim.
FoamWrap.FIRST = table.freeze({ body = 1, head = 2, leg = 2, tail = 2 } :: { [string]: number })
-- How deep a puff's middle sits in the fur, as a share of its radius: low domes on the body, rounder puffs on the
-- head's flat sides (a dome sunk into a flat side reads as a flat dot, issue 2774) and on the thin tail.
FoamWrap.SINK =
	table.freeze({ body = 0.4, head = 0.25, leg = 0.3, tail = 0.2 } :: { [string]: number })
FoamWrap.CLOSE = 0.6 -- two puffs keep this share of their radii together between their spots: they overlap
FoamWrap.FACE_INSET = 0.1 -- the plane no puff may cross sits this far behind the face
FoamWrap.CHIN = 0.04 -- and the line under the chin this far below it
FoamWrap.EAR_GAP = 0.45 -- a puff's middle keeps this share of its radius off an ear
FoamWrap.BLOCK_GAP = 0.2 -- and this share off a hat or a prop
FoamWrap.FLOOR = 0.04 -- nothing this close to the cat's lowest point: it would lie in the floor
FoamWrap.PROBE = 0.012 -- a candidate is covered when this far off its face is inside another block
-- The chance a big or middle puff carries a small ball on its side, for a fluffy edge. None on phones.
FoamWrap.LUMP = table.freeze({ low = 0, high = 0.35 })
FoamWrap.LUMP_SIZE = table.freeze({ 0.5, 0.65 })
-- The growing order after the puffs round the soap: the body first, then the legs, the head and the tail.
FoamWrap.ORDER = table.freeze({ body = 1, leg = 2, head = 3, tail = 4 } :: { [string]: number })

function FoamWrap.localOf(box: Box | Guard, point: Vector3): Vector3
	local d = point - box.at
	return Vector3.new(d:Dot(box.x), d:Dot(box.y), d:Dot(box.z))
end

function FoamWrap.outside(box: Box, point: Vector3): number
	local p = FoamWrap.localOf(box, point)
	local h = box.half
	local dx = math.max(math.abs(p.X) - h.X, 0)
	local dy = math.max(math.abs(p.Y) - h.Y, 0)
	local dz = math.max(math.abs(p.Z) - h.Z, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function FoamWrap.guardOf(head: Box, width: number): Guard
	return {
		at = head.at,
		x = head.x,
		y = head.y,
		z = head.z,
		front = -head.half.Z + FoamWrap.FACE_INSET * width,
		chin = -head.half.Y - FoamWrap.CHIN * width,
	}
end

-- Whether a puff of radius `r` with its middle at `at` reaches into the face's space.
function FoamWrap.inFace(guard: Guard, at: Vector3, r: number): boolean
	local p = FoamWrap.localOf(guard, at)
	return p.Z - r < guard.front and p.Y + r > guard.chin
end

-- A box's reach along the cat's own axes, for a quick "nowhere near" before the exact test.
type Reach = { lo: Vector3, hi: Vector3 }
local function reachOf(box: Box, grow: number): Reach
	local h = box.half
	local ex = math.abs(box.x.X) * h.X + math.abs(box.y.X) * h.Y + math.abs(box.z.X) * h.Z + grow
	local ey = math.abs(box.x.Y) * h.X + math.abs(box.y.Y) * h.Y + math.abs(box.z.Y) * h.Z + grow
	local ez = math.abs(box.x.Z) * h.X + math.abs(box.y.Z) * h.Y + math.abs(box.z.Z) * h.Z + grow
	local e = Vector3.new(ex, ey, ez)
	return { lo = box.at - e, hi = box.at + e }
end

local function within(reach: Reach, p: Vector3): boolean
	local lo, hi = reach.lo, reach.hi
	return p.X >= lo.X
		and p.X <= hi.X
		and p.Y >= lo.Y
		and p.Y <= hi.Y
		and p.Z >= lo.Z
		and p.Z <= hi.Z
end

local function meets(a: Reach, b: Reach): boolean
	return a.lo.X <= b.hi.X
		and a.hi.X >= b.lo.X
		and a.lo.Y <= b.hi.Y
		and a.hi.Y >= b.lo.Y
		and a.lo.Z <= b.hi.Z
		and a.hi.Z >= b.lo.Z
end

local function inside(box: Box, point: Vector3): boolean
	local d = point - box.at
	local h = box.half
	return math.abs(d:Dot(box.x)) <= h.X
		and math.abs(d:Dot(box.y)) <= h.Y
		and math.abs(d:Dot(box.z)) <= h.Z
end

local function axisOf(box: Box, index: number): (Vector3, number)
	if index == 1 then
		return box.x, box.half.X
	elseif index == 2 then
		return box.y, box.half.Y
	end
	return box.z, box.half.Z
end

type Candidate = { on: number, at: Vector3, n: Vector3, u: Vector3, v: Vector3, kind: string }
type Placed = { c: Candidate, at: Vector3, r: number, class: number }

local CELL_SPAN = 1024 -- cells per axis in a grid key; the cat is a few cells across

function FoamWrap.plan(input: Input, rand: () -> number, pause: (() -> ())?): { Puff }
	local w = input.width
	local carriers = input.carriers
	if w <= 0 or #carriers == 0 then
		return {}
	end
	local high = input.tier ~= "low"
	local pitch = (if high then FoamWrap.PITCH.high else FoamWrap.PITCH.low) * w
	local sizes: { { number } } = if high then FoamWrap.SIZES.high else FoamWrap.SIZES.low

	local carrierReach: { Reach } = {}
	local low = math.huge
	for i, box in carriers do
		local reach = reachOf(box, 0)
		carrierReach[i] = reach
		low = math.min(low, reach.lo.Y)
	end
	local blockReach: { Reach } = {}
	for i, box in input.blocks do
		blockReach[i] = reachOf(box, FoamWrap.BLOCK_GAP * sizes[1][2] * w) -- as far as a puff keeps off it
	end
	local floor = low + FoamWrap.FLOOR * w
	local probeBy = FoamWrap.PROBE * w

	-- 1. candidate points on every face that looks out or up
	local cands: { Candidate } = {}
	for ci, box in carriers do
		local kind = box.kind or "body"
		for a = 1, 3 do
			local axis, depth = axisOf(box, a)
			local u, hu = axisOf(box, a % 3 + 1)
			local v, hv = axisOf(box, (a + 1) % 3 + 1)
			local nu = math.max(1, math.floor(2 * hu / pitch + 0.5))
			local nv = math.max(1, math.floor(2 * hv / pitch + 0.5))
			for _, sign in { 1, -1 } do
				local n = axis * sign
				if n.Y < -0.5 then
					continue -- an underside
				end
				-- the blocks that can cover a point of this face: the ones whose reach meets the face's own
				local middle = box.at + n * (depth + probeBy)
				local spread = Vector3.new(
					math.abs(u.X) * hu + math.abs(v.X) * hv,
					math.abs(u.Y) * hu + math.abs(v.Y) * hv,
					math.abs(u.Z) * hu + math.abs(v.Z) * hv
				)
				local face: Reach = { lo = middle - spread, hi = middle + spread }
				local near: { Box } = {}
				for oi, other in carriers do
					if oi ~= ci and meets(carrierReach[oi], face) then
						table.insert(near, other)
					end
				end
				for bi, block in input.blocks do
					if meets(blockReach[bi], face) then
						table.insert(near, block)
					end
				end
				for i = 1, nu do
					for j = 1, nv do
						local s = ((i - 1 + rand()) / nu * 2 - 1) * hu
						local t = ((j - 1 + rand()) / nv * 2 - 1) * hv
						local at = box.at + u * s + v * t + n * depth
						if at.Y < floor then
							continue
						end
						local probe = at + n * probeBy
						local covered = false
						for _, other in near do
							if inside(other, probe) then
								covered = true
								break
							end
						end
						if not covered then
							table.insert(
								cands,
								{ on = ci, at = at, n = n, u = u, v = v, kind = kind }
							)
						end
					end
				end
			end
		end
		if pause then
			pause()
		end
	end

	-- a random order (Fisher-Yates), so the gaps that stay are somewhere else each wash
	for i = #cands, 2, -1 do
		local j = math.min(i, math.floor(rand() * i) + 1)
		cands[i], cands[j] = cands[j], cands[i]
	end

	-- 2. the puffs, big first; a grid of cells finds the neighbours
	local guard: Guard? = if input.head then FoamWrap.guardOf(input.head, w) else nil
	local cell = FoamWrap.CLOSE * 2 * sizes[1][2] * w
	local grid: { [number]: { Placed } } = {}
	local function keyOf(ix: number, iy: number, iz: number): number
		return (ix * CELL_SPAN + iy) * CELL_SPAN + iz
	end
	local function cellOf(p: Vector3): (number, number, number)
		return math.floor(p.X / cell), math.floor(p.Y / cell), math.floor(p.Z / cell)
	end
	local function crowded(at: Vector3, r: number): boolean
		local ix, iy, iz = cellOf(at)
		for dx = -1, 1 do
			for dy = -1, 1 do
				for dz = -1, 1 do
					local list = grid[keyOf(ix + dx, iy + dy, iz + dz)]
					if list then
						for _, q in list do
							if (q.c.at - at).Magnitude < FoamWrap.CLOSE * (r + q.r) then
								return true
							end
						end
					end
				end
			end
		end
		return false
	end
	-- Too close to an ear, or in or against a hat or a prop.
	local function blocked(at: Vector3, r: number): boolean
		for _, ear in input.ears do
			if FoamWrap.outside(ear, at) < FoamWrap.EAR_GAP * r then
				return true
			end
		end
		for bi, block in input.blocks do
			if
				within(blockReach[bi], at)
				and FoamWrap.outside(block, at) < FoamWrap.BLOCK_GAP * r
			then
				return true
			end
		end
		return false
	end
	local placed: { Placed } = {}
	local used: { [Candidate]: boolean } = {}
	for class, range in sizes do
		for index, c in cands do
			if pause and index % 64 == 0 then
				pause()
			end
			if used[c] or (FoamWrap.FIRST[c.kind] or 1) > class then
				continue
			end
			local r = (range[1] + (range[2] - range[1]) * rand()) * w
			if crowded(c.at, r) then
				continue -- the usual end of a candidate, so it is asked first
			end
			local at = c.at - c.n * ((FoamWrap.SINK[c.kind] or 0.4) * r)
			if guard and FoamWrap.inFace(guard, at, r) then
				continue
			end
			if blocked(at, r) then
				continue
			end
			used[c] = true
			local put: Placed = { c = c, at = at, r = r, class = class }
			table.insert(placed, put)
			local key = keyOf(cellOf(c.at))
			local list = grid[key]
			if list == nil then
				list = {}
				grid[key] = list
			end
			table.insert(list, put)
		end
	end

	-- 3. the part budget: the smallest puffs go, never a random one, so no hole opens
	table.sort(placed, function(a: Placed, b: Placed): boolean
		return a.r > b.r
	end)
	local max = math.max(0, math.floor(input.max))
	while #placed > max do
		table.remove(placed)
	end

	-- 4. out, in each carrier's own frame; lumps while parts are left
	local parts = #placed
	local lumpChance = if high then FoamWrap.LUMP.high else FoamWrap.LUMP.low
	local puffs: { Puff } = {}
	for _, put in placed do
		local c = put.c
		local box = carriers[c.on]
		local lump: Lump? = nil
		if put.class <= 2 and parts < max and rand() < lumpChance then
			local a, b = rand() * 2 - 1, rand() * 2 - 1
			local side = c.u * a + c.v * b
			side = if side.Magnitude > 1e-3 then side / side.Magnitude else c.u
			local small = put.r
				* (FoamWrap.LUMP_SIZE[1] + (FoamWrap.LUMP_SIZE[2] - FoamWrap.LUMP_SIZE[1]) * rand())
			local at = put.at + side * (put.r * 0.65) + c.n * (put.r * 0.5)
			if not (guard and FoamWrap.inFace(guard, at, small)) and not blocked(at, small) then
				lump = { at = FoamWrap.localOf(box, at), r = small }
				parts += 1
			end
		end
		table.insert(puffs, {
			on = c.on,
			at = FoamWrap.localOf(box, put.at),
			r = put.r,
			order = FoamWrap.ORDER[c.kind] or 1,
			kind = c.kind,
			lump = lump,
		})
	end
	return puffs
end

return FoamWrap
