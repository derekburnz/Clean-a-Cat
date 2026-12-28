--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelHopRules = require(Shared:WaitForChild("HotelHopRules"))
local HotelPathRules = require(Shared:WaitForChild("HotelPathRules"))
local HotelStrollRules = require(Shared:WaitForChild("HotelStrollRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

type Spot = HotelHopRules.Spot
type Named = { name: string, kind: string, spot: Spot }

local STEP = 1 / 20 -- seconds between the frames looked at
local MAX_SPEED, MAX_RISE = 14, 32 -- studs a second along and up or down: past it a jump reads as a jolt

-- The playroom model as cloudcheck loads it (in Studio it is a Model, and the checks that need it are left out).
local function roomJson(): any
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local file = if assets then assets:FindFirstChild("CleanACat_Area_HotelPlay.model") else nil
	if file == nil or not file:IsA("ModuleScript") then
		return nil
	end
	local ok, data = pcall(require, file :: any)
	return if ok and type(data) == "table" then data else nil
end

-- The room's play and check-out spots in its own frame: place, height and the way each faces.
local function spotsOf(data: any): { Named }
	local kinds = string.split(data.attributes.PlayKinds, ",")
	local out: { Named } = {}
	local function walk(node: any, parent: any)
		local props = node.properties or {}
		if node.className == "Attachment" and parent and props.CFrame then
			local base = parent.CFrame.CFrame.position
			local o = parent.CFrame.CFrame.orientation
			local p = props.CFrame.CFrame.position
			local r = props.CFrame.CFrame.orientation
			local function turned(x: number, y: number, z: number): (number, number, number)
				return o[1][1] * x + o[1][2] * y + o[1][3] * z,
					o[2][1] * x + o[2][2] * y + o[2][3] * z,
					o[3][1] * x + o[3][2] * y + o[3][3] * z
			end
			local x, y, z = turned(p[1], p[2], p[3])
			-- it looks along its own -Z: the third column, turned round
			local lx, _, lz = turned(-r[1][3], -r[2][3], -r[3][3])
			local play = string.match(node.name, "^SpotHotelPlay(%d+)$")
			if play or string.match(node.name, "^SpotHotelOut%d+$") then
				table.insert(out, {
					name = node.name,
					kind = if play then kinds[tonumber(play) :: number] else "out",
					spot = {
						x = base[1] + x,
						y = base[2] + y,
						z = base[3] + z,
						yaw = HotelHopRules.yaw(lx, lz),
					},
				})
			end
		end
		for _, child in node.children or {} do
			walk(child, props)
		end
	end
	walk(data, nil)
	table.sort(out, function(a: Named, b: Named): boolean
		return a.name < b.name
	end)
	return out
end

local function floorOf(spots: { Named }): number
	local low = math.huge
	for _, entry in spots do
		low = math.min(low, entry.spot.y)
	end
	return low
end

local function realRoom(): (HotelPathRules.Room?, { Named }, number)
	local data = roomJson()
	if data == nil then
		return nil, {}, 0
	end
	local room = HotelPathRules.room(
		HotelPathRules.parse(data.attributes[HotelPathRules.BLOCKS_ATTRIBUTE]),
		HotelPathRules.parseBounds(data.attributes[HotelPathRules.BOUNDS_ATTRIBUTE]),
		nil,
		true
	)
	local spots = spotsOf(data)
	return room, spots, floorOf(spots)
end

local function options(over: { [string]: any }?): HotelHopRules.Options
	local out: any = { scale = 1, sits = true, settles = true, stretch = false, budget = 60 }
	for key, value in over or {} :: { [string]: any } do
		out[key] = value
	end
	return out
end

local function gap(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
end

-- Studs a move of the old plan (hotelStroll alone) covers over the open floor with no jump: off both spots and more
-- than RAISED up while it walks. What Derek saw.
local function oldFloats(a: Spot, b: Spot, length: number, floor: number): number
	local plan = HotelStrollRules.plan(length, b.y - a.y, true, false, 60)
	local out, was = 0, 0
	for i = 0, math.ceil(plan.total / STEP) do
		local t = i * STEP
		local frame = HotelStrollRules.at(plan, t)
		local jumping = plan.hop and t >= plan.crouch0 and t <= plan.after0
		local gone = frame.along * length
		local y = a.y + (b.y - a.y) * frame.up
		if not jumping and y - floor > HotelHopRules.RAISED and gone > 1 and length - gone > 1 then
			out += gone - was
		end
		was = gone
	end
	return out
end

-- What is wrong with a trip, or nil: a step that is not on a spot, on the floor or in a jump; a walk through a piece
-- or out of the room; a jump that is too long; a jolt.
local function wrong(
	room: HotelPathRules.Room,
	trip: HotelHopRules.Trip,
	a: Spot,
	b: Spot,
	floor: number
): string?
	local last: HotelHopRules.Frame? = nil
	for i = 0, math.ceil(trip.total / STEP) + 1 do
		local f = HotelHopRules.at(trip, i * STEP)
		if f == nil then
			return "no frame"
		end
		local onSpot = (gap(f.x, f.z, a.x, a.z) < 0.01 and math.abs(f.y - a.y) < 0.01)
			or (gap(f.x, f.z, b.x, b.z) < 0.01 and math.abs(f.y - b.y) < 0.01)
		if not f.air and not onSpot and f.y - floor > HotelHopRules.RAISED then
			return `floats {string.format("%.2f", f.y - floor)} up at {i * STEP} s`
		end
		if last then
			local moved = gap(last.x, last.z, f.x, f.z)
			if moved > MAX_SPEED * STEP or math.abs(f.y - last.y) > MAX_RISE * STEP then
				return `jolts at {i * STEP} s`
			end
			if math.abs(HotelHopRules.turn(last.yaw, f.yaw)) > 1 then
				return `spins at {i * STEP} s`
			end
		end
		last = f
	end
	for _, leg in trip.legs do
		if leg.kind == "hop" and gap(leg.from.x, leg.from.z, leg.to.x, leg.to.z) > 3.3 then
			return "leaps too far"
		end
		local way = leg.way
		if way then
			local first, final = way[1], way[#way]
			for n, shape in room.shapes do
				if
					HotelPathRules.inside(shape, first.x, first.z, 0)
					or HotelPathRules.inside(shape, final.x, final.z, 0)
				then
					continue -- a spot on the floor right by a piece (a bowl, a toy)
				end
				for k = 2, #way do
					local p, q = way[k - 1], way[k]
					if HotelPathRules.crosses(shape, p.x, p.z, q.x, q.z) then
						return `walks through footprint {n}`
					end
				end
			end
		end
	end
	return nil
end

return function()
	describe("HotelHopRules", function()
		it("ships behind its own switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, HotelHopRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HotelHopRules.FLAG]).to.equal(true)
		end)

		it("jumps down, walks and jumps up between two high spots of the same height", function()
			local room = HotelPathRules.room(HotelPathRules.parse("r,10,0,1,0,1.4,1.4"), nil)
			local a: Spot = { x = 0, y = 3, z = 0, yaw = 0 }
			local b: Spot = { x = 10, y = 3, z = 0, yaw = 0 }
			local trip = HotelHopRules.plan(room, a, b, 0, options())
			local kinds = {}
			for _, leg in trip.legs do
				if leg.kind ~= "turn" then
					table.insert(kinds, leg.kind)
				end
			end
			expect(table.concat(kinds, " ")).to.equal("rise hop walk hop settle")
			expect(wrong(room, trip, a, b, 0)).to.equal(nil)
			local first = HotelHopRules.at(trip, 0) :: HotelHopRules.Frame
			expect(first.x).to.equal(0)
			expect(first.y).to.equal(3)
			local last = HotelHopRules.at(trip, trip.total + 1) :: HotelHopRules.Frame
			expect(last.x).to.equal(10)
			expect(last.y).to.equal(3)
			expect(last.yaw).to.equal(0)
		end)

		it("is one jump between two high spots close together", function()
			local room = HotelPathRules.room({}, nil)
			local trip = HotelHopRules.plan(
				room,
				{ x = 0, y = 2, z = 0, yaw = 0 },
				{ x = 2, y = 4, z = 0, yaw = 0 },
				0,
				options()
			)
			local hops, walks = 0, 0
			for _, leg in trip.legs do
				hops += if leg.kind == "hop" then 1 else 0
				walks += if leg.kind == "walk" then 1 else 0
			end
			expect(hops).to.equal(1)
			expect(walks).to.equal(0)
		end)

		it("only walks between two spots on the floor", function()
			local room = HotelPathRules.room({}, nil)
			local a: Spot = { x = 0, y = 0.1, z = 0, yaw = 0 }
			local b: Spot = { x = 5, y = 0.15, z = 0, yaw = 1 }
			local trip = HotelHopRules.plan(room, a, b, 0.1, options())
			for _, leg in trip.legs do
				expect(leg.kind ~= "hop").to.equal(true)
			end
			expect(wrong(room, trip, a, b, 0.1)).to.equal(nil)
		end)

		it("leaves a sill away from its wall, whichever way the spot faces", function()
			local room = HotelPathRules.room({}, HotelPathRules.parseBounds("-20,0,20,24.8"))
			for _, yaw in { 0, math.pi } do
				local spot: Spot = { x = 0, y = 3, z = 23.95, yaw = yaw }
				local down, good =
					HotelHopRules.foot(room, spot, { x = 15, y = 0, z = 23, yaw = 0 })
				expect(good).to.equal(true)
				expect(down.z < 23.95 - 1).to.equal(true)
				expect(down.x > 0).to.equal(true) -- on the side it is bound for
			end
		end)

		it("clears the edge of the piece it jumps onto and off", function()
			local room = HotelPathRules.room({}, nil)
			local high: Spot = { x = 0, y = 7, z = 0, yaw = 0 }
			local low: Spot = { x = 0, y = 0, z = -12, yaw = 0 }
			for _, pair in { { high, low }, { low, high } } do
				local trip = HotelHopRules.plan(room, pair[1], pair[2], 0, options())
				for i = 0, math.ceil(trip.total / STEP) do
					local f = HotelHopRules.at(trip, i * STEP) :: HotelHopRules.Frame
					if gap(f.x, f.z, 0, 0) < 0.7 then
						expect(f.y > 6.9).to.equal(true)
					end
				end
			end
		end)

		it("fits the time before the next move: drops the stretch, then walks faster", function()
			local room = HotelPathRules.room({}, nil)
			local a: Spot = { x = 0, y = 3, z = 0, yaw = 0 }
			local b: Spot = { x = 0, y = 3, z = -30, yaw = 0 }
			local slow = HotelHopRules.plan(room, a, b, 0, options({ stretch = true }))
			local fast = HotelHopRules.plan(room, a, b, 0, options({ stretch = true, budget = 10 }))
			expect(slow.legs[2].kind).to.equal("stretch")
			expect(fast.legs[2].kind ~= "stretch").to.equal(true)
			expect(fast.total <= 10 + 1e-3).to.equal(true)
		end)

		it("finds the same way in a lazy room as in one worked out up front", function()
			local data = roomJson()
			if data == nil then
				return
			end
			local blocks = HotelPathRules.parse(data.attributes[HotelPathRules.BLOCKS_ATTRIBUTE])
			local bounds =
				HotelPathRules.parseBounds(data.attributes[HotelPathRules.BOUNDS_ATTRIBUTE])
			local full = HotelPathRules.room(blocks, bounds)
			local lazy = HotelPathRules.room(blocks, bounds, nil, true)
			local spots = spotsOf(data)
			for i = 1, #spots - 1 do
				local a, b = spots[i].spot, spots[i + 1].spot
				local one = HotelPathRules.length(HotelPathRules.route(full, a.x, a.z, b.x, b.z))
				local two = HotelPathRules.length(HotelPathRules.route(lazy, a.x, a.z, b.x, b.z))
				expect(two).to.be.near(one, 1e-6)
			end
		end)

		it("has a good landing place by every high spot of the real playroom", function()
			local room, spots, floor = realRoom()
			if room == nil then
				return
			end
			local high = 0
			for _, from in spots do
				if not HotelHopRules.raised(from.spot.y, floor) then
					continue
				end
				high += 1
				for _, to in spots do
					local _, good = HotelHopRules.foot(room, from.spot, to.spot)
					if not good then
						error(`{from.name} ({from.kind}) has no landing place toward {to.name}`)
					end
				end
			end
			-- eight tree levels, three beds, two shelves, two windows and the condo
			expect(high).to.equal(16)
		end)

		it("never floats between any two spots of the real playroom (issue 4731)", function()
			local room, spots, floor = realRoom()
			if room == nil then
				return
			end
			expect(#spots >= 30).to.equal(true)
			local high, floated, bad, worst = 0, 0, 0, 0
			local first: string? = nil
			for _, from in spots do
				for _, to in spots do
					if from == to then
						continue
					end
					local a, b = from.spot, to.spot
					local trip = HotelHopRules.plan(room, a, b, floor, options())
					local why = wrong(room, trip, a, b, floor)
					if why then
						bad += 1
						first = first or `{from.name} ({from.kind}) to {to.name} ({to.kind}): {why}`
					end
					if HotelHopRules.raised(a.y, floor) and HotelHopRules.raised(b.y, floor) then
						high += 1
						local way = HotelPathRules.route(room, a.x, a.z, b.x, b.z)
						local studs = oldFloats(a, b, HotelPathRules.length(way), floor)
						worst = math.max(worst, studs)
						if studs > 0.5 then
							floated += 1
						end
					end
				end
			end
			print(
				`hotelHops: {high} pairs of high spots; before, {floated} floated, up to {string.format(
					"%.1f",
					worst
				)} studs; now {bad} of all pairs`
			)
			if first then
				error(`{bad} moves are wrong, the first {first}`)
			end
			-- the same look at the old plan finds what Derek saw, so this check can see a float
			expect(floated > high / 2).to.equal(true)
		end)
	end)
end
