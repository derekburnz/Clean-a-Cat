--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelPathRules = require(Shared:WaitForChild("HotelPathRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

-- Whether a way runs through any of the room's grown footprints other than the ones under its two ends.
local function through(room: HotelPathRules.Room, points: { HotelPathRules.Point }): number?
	local first, last = points[1], points[#points]
	for i, shape in room.shapes do
		if
			HotelPathRules.inside(shape, first.x, first.z, 0)
			or HotelPathRules.inside(shape, last.x, last.z, 0)
		then
			continue
		end
		for k = 2, #points do
			local a, b = points[k - 1], points[k]
			if HotelPathRules.crosses(shape, a.x, a.z, b.x, b.z) then
				return i
			end
		end
	end
	return nil
end

-- The playroom model as cloudcheck loads it (a .model.json file is a ModuleScript returning its table there; in
-- Studio it is a Model, and the checks that need it are left out).
local function roomJson(): any
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local file = if assets then assets:FindFirstChild("CleanACat_Area_HotelPlay.model") else nil
	if file == nil or not file:IsA("ModuleScript") then
		return nil
	end
	local ok, data = pcall(require, file :: any)
	return if ok and type(data) == "table" then data else nil
end

type Spot = { x: number, z: number, fx: number, fz: number }
type Wall = { far: number, out: number }

-- The play spots' X and Z in the room's frame and the way each looks (fx, fz), from the model's attachments on its
-- first part.
local function spotsOf(data: any): { [string]: Spot }
	local out: { [string]: Spot } = {}
	local function walk(node: any, parent: any)
		local props = node.properties or {}
		if node.className == "Attachment" and parent and props.CFrame then
			local base = parent.CFrame.CFrame.position
			local o = parent.CFrame.CFrame.orientation
			local p = props.CFrame.CFrame.position
			-- the part's turn applied to the attachment's offset (rows of the rotation matrix)
			local x = base[1] + o[1][1] * p[1] + o[1][2] * p[2] + o[1][3] * p[3]
			local z = base[3] + o[3][1] * p[1] + o[3][2] * p[2] + o[3][3] * p[3]
			-- a cat's face is on its -Z side: the turn's third column, turned with the part, the other way round
			local t = props.CFrame.CFrame.orientation
			local fx = -(o[1][1] * t[1][3] + o[1][2] * t[2][3] + o[1][3] * t[3][3])
			local fz = -(o[3][1] * t[1][3] + o[3][2] * t[2][3] + o[3][3] * t[3][3])
			out[node.name] = { x = x, z = z, fx = fx, fz = fz }
		end
		for _, child in node.children or {} do
			walk(child, props)
		end
	end
	walk(data, nil)
	return out
end

return function()
	describe("HotelPathRules", function()
		it("ships behind its own switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, HotelPathRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HotelPathRules.FLAG]).to.equal(true)
		end)

		it("reads boxes and round pieces and leaves out anything malformed", function()
			local blocks = HotelPathRules.parse(
				"r,1,2,-1,0,3,0.5;c,4,5,1.5;r,1,2,0,0,1,1;c,1,2;x,1,2,3;c,1,2,nan"
			)
			expect(#blocks).to.equal(2)
			expect(blocks[1].kind).to.equal("r")
			expect(blocks[1].ux).to.equal(-1)
			expect(blocks[1].hx).to.equal(3)
			expect(blocks[2].kind).to.equal("c")
			expect(blocks[2].r).to.equal(1.5)
			expect(#HotelPathRules.parse(nil)).to.equal(0)
			expect(#HotelPathRules.parse(42)).to.equal(0)
			local bounds = HotelPathRules.parseBounds("-36,0.74,12,24.8")
			expect(bounds).to.be.ok()
			expect(HotelPathRules.parseBounds("1,2,0,3")).to.equal(nil)
			expect(HotelPathRules.parseBounds("1,2,3")).to.equal(nil)
		end)

		it("walks straight when nothing is in the way", function()
			local room = HotelPathRules.room(HotelPathRules.parse("c,0,10,1"), nil)
			local way = HotelPathRules.route(room, 0, 0, 5, 0)
			expect(#way).to.equal(2)
			expect(HotelPathRules.length(way)).to.be.near(5, 1e-6)
		end)

		it("goes round a box in the way, never through it, and only a little longer", function()
			local room = HotelPathRules.room(HotelPathRules.parse("r,0,0,1,0,1,1"), nil)
			local way = HotelPathRules.route(room, -5, 0, 5, 0)
			expect(#way > 2).to.equal(true)
			expect(through(room, way)).to.equal(nil)
			local length = HotelPathRules.length(way)
			expect(length > 10).to.equal(true)
			expect(length < 13).to.equal(true)
		end)

		it("goes round a round piece", function()
			local room = HotelPathRules.room(HotelPathRules.parse("c,0,0,1.5"), nil)
			local way = HotelPathRules.route(room, 0, -5, 0.2, 5)
			expect(#way > 2).to.equal(true)
			expect(through(room, way)).to.equal(nil)
		end)

		it("steps straight off the piece it stands on and onto the one it goes to", function()
			-- a bed at the start, a cat tree at the end, nothing between
			local room =
				HotelPathRules.room(HotelPathRules.parse("c,0,0,1.5;r,8,0,1,0,1.4,1.4"), nil)
			local way = HotelPathRules.route(room, 0, 0, 8, 0)
			expect(#way).to.equal(2)
		end)

		it(
			"goes through a tunnel along its length, in at an end, never through its sides",
			function()
				-- a tunnel along X from -3 to 3, its sides 1.05 either side of the middle
				local room = HotelPathRules.room(
					HotelPathRules.parse("r,0,-1.05,1,0,3,0.25;r,0,1.05,1,0,3,0.25"),
					nil
				)
				-- from beside the tunnel to its middle: round an end, not through a side
				local way = HotelPathRules.route(room, 0, 4, 0, 0)
				expect(#way > 2).to.equal(true)
				expect(through(room, way)).to.equal(nil)
				for k = 2, #way - 1 do
					expect(math.abs(way[k].x) >= 3).to.equal(true)
				end
				-- from one end into the middle: straight
				expect(#HotelPathRules.route(room, -4, 0, 0, 0)).to.equal(2)
				-- right through it from end to end: straight
				expect(#HotelPathRules.route(room, -4, 0, 4, 0)).to.equal(2)
			end
		)

		it("stays inside the walls", function()
			local bounds = HotelPathRules.parseBounds("-10,-10,10,1.6")
			-- a box against the top wall: the way goes round its bottom, not past the wall
			local room = HotelPathRules.room(HotelPathRules.parse("r,0,0,1,0,1,1"), bounds)
			local way = HotelPathRules.route(room, -5, 0, 5, 0)
			expect(through(room, way)).to.equal(nil)
			for _, p in way do
				expect(p.z <= 1.6).to.equal(true)
			end
		end)

		it("walks straight rather than stopping short when shut in", function()
			-- a ring of boxes round the end point with no gap
			local room = HotelPathRules.room(
				HotelPathRules.parse(
					"r,0,3,1,0,4,0.5;r,0,-3,1,0,4,0.5;r,3,0,1,0,0.5,4;r,-3,0,1,0,0.5,4"
				),
				nil
			)
			local way = HotelPathRules.route(room, 10, 0, 0, 0)
			expect(#way).to.equal(2)
		end)

		it("finds the point along the way and the way it faces", function()
			local way: { HotelPathRules.Point } =
				{ { x = 0, z = 0 }, { x = 4, z = 0 }, { x = 4, z = 3 } }
			expect(HotelPathRules.length(way)).to.be.near(7, 1e-6)
			local p = HotelPathRules.pointAt(way, 5)
			expect(p.x).to.be.near(4, 1e-6)
			expect(p.z).to.be.near(1, 1e-6)
			local q = HotelPathRules.pointAt(way, 99)
			expect(q.z).to.be.near(3, 1e-6)
			local f = HotelPathRules.facing(way, 1) :: HotelPathRules.Point
			expect(f.x).to.be.near(1, 1e-6)
			local corner = HotelPathRules.facing(way, 4) :: HotelPathRules.Point
			expect(corner.x).to.be.near(math.sqrt(0.5), 1e-3)
			expect(corner.z).to.be.near(math.sqrt(0.5), 1e-3)
			expect(HotelPathRules.facing({ { x = 1, z = 1 }, { x = 1, z = 1 } }, 0)).to.equal(nil)
		end)

		it("puts the corners on the cat and reads them back, safely", function()
			local way: { HotelPathRules.Point } =
				{ { x = 0, z = 0 }, { x = 1.234, z = -2 }, { x = 3, z = 4.5 }, { x = 9, z = 9 } }
			local raw = HotelPathRules.encode(way)
			expect(raw).to.equal("1.23,-2.00;3.00,4.50")
			local back = HotelPathRules.decode(raw)
			expect(#back).to.equal(2)
			expect(back[2].z).to.be.near(4.5, 1e-6)
			expect(#HotelPathRules.decode("")).to.equal(0)
			expect(#HotelPathRules.decode("1,2;x,3")).to.equal(0)
			expect(#HotelPathRules.decode("1,2,3")).to.equal(0)
			expect(#HotelPathRules.decode(5)).to.equal(0)
			expect(#HotelPathRules.decode(string.rep("1,1;", 20))).to.equal(0)
		end)

		it("times a walk by its length", function()
			expect(HotelPathRules.moveTime(0)).to.equal(HotelPathRules.MIN_MOVE)
			expect(HotelPathRules.moveTime(14)).to.be.near(2, 1e-6)
			expect(HotelPathRules.moveTime(500)).to.equal(HotelPathRules.MAX_MOVE)
		end)

		it("walks every guest round the real playroom's pieces, between every two spots", function()
			local data = roomJson()
			if data == nil then
				return -- Studio: the model is a Model there, not its file
			end
			local attrs = data.attributes or {}
			local blocks = HotelPathRules.parse(attrs[HotelPathRules.BLOCKS_ATTRIBUTE])
			local bounds = HotelPathRules.parseBounds(attrs[HotelPathRules.BOUNDS_ATTRIBUTE])
			expect(#blocks >= 15).to.equal(true)
			expect(bounds).to.be.ok()
			local room = HotelPathRules.room(blocks, bounds)
			local spots = spotsOf(data)
			local names: { string } = {}
			for name in spots do
				if
					string.sub(name, 1, 13) == "SpotHotelPlay"
					or string.sub(name, 1, 12) == "SpotHotelOut"
				then
					table.insert(names, name)
				end
			end
			table.sort(names)
			expect(#names >= 30).to.equal(true)
			local b = bounds :: HotelPathRules.Bounds
			local bent = 0
			for _, from in names do
				for _, to in names do
					if from == to then
						continue
					end
					local a, c = spots[from], spots[to]
					local way = HotelPathRules.route(room, a.x, a.z, c.x, c.z)
					local hit = through(room, way)
					if hit ~= nil then
						error(`{from} to {to} runs through footprint {hit}`)
					end
					for _, p in way do
						if p.x < b.x0 or p.x > b.x1 or p.z < b.z0 or p.z > b.z1 then
							error(`{from} to {to} leaves the room`)
						end
					end
					expect(#way - 2 <= HotelPathRules.MAX_CORNERS).to.equal(true)
					if #way > 2 then
						bent += 1
					end
				end
			end
			-- some walks really do go round something (the tunnel's middle from its side, the trees, the beds)
			expect(bent > 20).to.equal(true)
		end)

		it("turns every guest resting by a wall to face the room, in the real playroom", function()
			local data = roomJson()
			if data == nil then
				return
			end
			local attrs = data.attributes or {}
			local bounds = HotelPathRules.parseBounds(attrs[HotelPathRules.BOUNDS_ATTRIBUTE])
			expect(bounds).to.be.ok()
			local b = bounds :: HotelPathRules.Bounds
			local spots = spotsOf(data)
			local seen: { [string]: number } = { shelf = 0, perch = 0, bed = 0, condo = 0 }
			for k, kind in string.split(attrs.PlayKinds, ",") do
				if seen[kind] == nil then
					continue -- a bowl's cat faces its bowl; trees, toys and the tunnel stand out in the room
				end
				seen[kind] += 1
				local spot = spots[`SpotHotelPlay{k}`]
				expect(spot).to.be.ok()
				-- how far each wall is, and how much the cat looks into the room from it (1 is straight out)
				local walls: { Wall } = {
					{ far = spot.x - b.x0, out = spot.fx },
					{ far = b.x1 - spot.x, out = -spot.fx },
					{ far = spot.z - b.z0, out = spot.fz },
					{ far = b.z1 - spot.z, out = -spot.fz },
				}
				table.sort(walls, function(one: Wall, two: Wall)
					return one.far < two.far
				end)
				if walls[1].out < 0.7 then
					error(`SpotHotelPlay{k} ({kind}) does not face the room from its wall`)
				end
			end
			expect(seen.shelf).to.equal(2)
			expect(seen.perch).to.equal(2)
			expect(seen.bed >= 1 and seen.condo >= 1).to.equal(true)
		end)

		it("sends a cat into the tunnel's middle by an end, in the real playroom", function()
			local data = roomJson()
			if data == nil then
				return
			end
			local attrs = data.attributes or {}
			local kinds = string.split(attrs.PlayKinds, ",")
			local room = HotelPathRules.room(
				HotelPathRules.parse(attrs[HotelPathRules.BLOCKS_ATTRIBUTE]),
				HotelPathRules.parseBounds(attrs[HotelPathRules.BOUNDS_ATTRIBUTE])
			)
			local spots = spotsOf(data)
			local middle = spots[`SpotHotelPlay{table.find(kinds, "tunnel")}`]
			expect(middle).to.be.ok()
			-- from every bed: the last leg into the middle runs in at an end
			for k, kind in kinds do
				if kind ~= "bed" then
					continue
				end
				local bed = spots[`SpotHotelPlay{k}`]
				local way = HotelPathRules.route(room, bed.x, bed.z, middle.x, middle.z)
				-- the last leg comes from past an end (the tunnel runs 3 studs either side of its middle along X)
				-- and crosses that end between the sides (0.8 either side of the middle line)
				local a, c = way[#way - 1], way[#way]
				local along = math.abs(a.x - c.x)
				expect(along >= 3).to.equal(true)
				local zAtEnd = c.z + (a.z - c.z) * (3 / along)
				expect(math.abs(zAtEnd - c.z) < 0.8).to.equal(true)
			end
		end)
	end)
end
