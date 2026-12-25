--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TrailRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrailRules"))

return function()
	describe("TrailRules.marks", function()
		it("lays arrows on the floor between the feet and the spot, facing the spot", function()
			local marks = TrailRules.marks(Vector3.new(0, 5, 0), Vector3.new(0, 9, 20), 2, 0)
			expect(#marks > 3).to.equal(true)
			for _, mark in marks do
				local position = mark.position
				expect(position.Y).to.equal(2)
				expect(math.abs(position.X) < 1e-6).to.equal(true)
				expect(position.Z >= TrailRules.START_GAP - 1e-6).to.equal(true)
				expect(position.Z <= 20 - TrailRules.END_GAP + 1e-6).to.equal(true)
				expect(mark.direction:Dot(Vector3.new(0, 0, 1)) > 0.999).to.equal(true)
				expect(mark.fade >= 0 and mark.fade <= 1).to.equal(true)
			end
		end)

		it("slides the arrows toward the spot as the phase grows", function()
			local before = TrailRules.marks(Vector3.zero, Vector3.new(30, 0, 0), 0, 0.1)
			local after = TrailRules.marks(Vector3.zero, Vector3.new(30, 0, 0), 0, 0.6)
			expect(after[1].position.X > before[1].position.X).to.equal(true)
		end)

		it("shows nothing when the player is already at the spot, and never too many", function()
			expect(#TrailRules.marks(Vector3.zero, Vector3.new(2, 0, 0), 0, 0)).to.equal(0)
			local far = TrailRules.marks(Vector3.zero, Vector3.new(5000, 0, 0), 0, 0)
			expect(#far).to.equal(TrailRules.MAX_MARKS)
		end)

		it("fades the arrows in at the feet and out at the spot", function()
			local marks = TrailRules.marks(Vector3.zero, Vector3.new(40, 0, 0), 0, 0)
			expect(marks[1].fade).to.equal(1)
			local middle = marks[math.floor(#marks / 2)]
			expect(middle.fade).to.equal(0)
		end)
	end)

	describe("TrailRules.lineShown", function()
		it(
			"shows the guide line until the player is within LINE_HIDE of the spot, height aside",
			function()
				local spot = Vector3.new(10, 0, 0)
				expect(TrailRules.lineShown(Vector3.new(0, 0, 0), spot)).to.equal(true)
				expect(TrailRules.lineShown(Vector3.new(7.5, 0, 0), spot)).to.equal(false)
				expect(TrailRules.lineShown(Vector3.new(10, 40, 0), spot)).to.equal(false)
				expect(TrailRules.lineShown(Vector3.new(10, 0, 3.5), spot)).to.equal(true)
			end
		)
	end)

	-- (issue 2505) plot-local points of the walk-in room: front wall z -17 to -16 with the doorway at x -9 to -1, the
	-- counter x -5.7 to 23.7 and z -1.7 to 2.4 (CleanACat_Area_SpaPlotInside)
	describe("TrailRules.route (trailRound)", function()
		local WALL: { [string]: number } = { minX = -24, maxX = 24, minZ = -17, maxZ = -16 }
		local BAR: { [string]: number } = { minX = -5.7, maxX = 23.7, minZ = -1.7, maxZ = 2.4 }
		local DOORWAY: { [string]: number } = { minX = -9, maxX = -1 }

		-- Does the flat segment a-b pass through the box (x and z ranges)?
		local function hits(a: Vector3, b: Vector3, box: { [string]: number }): boolean
			for i = 0, 200 do
				local p = a:Lerp(b, i / 200)
				if p.X > box.minX and p.X < box.maxX and p.Z > box.minZ and p.Z < box.maxZ then
					return true
				end
			end
			return false
		end

		local function crossesWall(a: Vector3, b: Vector3): boolean
			for i = 0, 200 do
				local p = a:Lerp(b, i / 200)
				if
					p.Z > WALL.minZ
					and p.Z < WALL.maxZ
					and p.X > WALL.minX
					and p.X < WALL.maxX
					and not (p.X > DOORWAY.minX and p.X < DOORWAY.maxX)
				then
					return true
				end
			end
			return false
		end

		local function clear(points: { Vector3 }): boolean
			for i = 2, #points do
				if crossesWall(points[i - 1], points[i]) or hits(points[i - 1], points[i], BAR) then
					return false
				end
			end
			return true
		end

		it(
			"goes from outside to the tub through the doorway and round the counter, never through either",
			function()
				local tub = Vector3.new(5, 0.5, 17)
				for _, box in
					{
						Vector3.new(-14, 0.5, -24),
						Vector3.new(6, 0.5, -26),
						Vector3.new(-20, 0.5, -30),
					}
				do
					local way = TrailRules.route(box, tub)
					expect(way[1]).to.equal(box)
					expect(way[#way]).to.equal(tub)
					expect(#way).to.equal(5)
					expect(way[2].X).to.equal(TrailRules.DOOR.X)
					expect(clear(way)).to.equal(true)
					-- the straight line it replaces did cut through
					expect(clear({ box, tub })).to.equal(false)
				end
			end
		)

		it("goes the same way back out, reversed", function()
			local tub = Vector3.new(5, 0.5, 17)
			local box = Vector3.new(-14, 0.5, -24)
			local inn = TrailRules.route(box, tub)
			local out = TrailRules.route(tub, box)
			expect(#out).to.equal(#inn)
			for i = 2, #inn - 1 do
				expect((out[#out - i + 1] - inn[i]).Magnitude < 1e-6).to.equal(true)
			end
		end)

		it(
			"keeps a walk in one part of the room straight, and skips the aisle when the counter is not in the way",
			function()
				expect(#TrailRules.route(Vector3.new(-14, 0.5, -24), Vector3.new(20, 0.5, -30))).to.equal(
					2
				)
				expect(#TrailRules.route(Vector3.new(-10, 0.5, -10), Vector3.new(10, 0.5, -5))).to.equal(
					2
				)
				expect(#TrailRules.route(Vector3.new(5, 0.5, 10), Vector3.new(15, 0.5, 20))).to.equal(
					2
				)
				-- far left of the counter's end: straight past it
				expect(#TrailRules.route(Vector3.new(-15, 0.5, -8), Vector3.new(-15, 0.5, 10))).to.equal(
					2
				)
				-- lobby to the tub: round the end, no doorway
				local way = TrailRules.route(Vector3.new(10, 0.5, -8), Vector3.new(5, 0.5, 17))
				expect(#way).to.equal(4)
				expect(clear(way)).to.equal(true)
				-- beside the counter's end already: straight to the back corner, never back to the front one
				local beside = TrailRules.route(Vector3.new(-8, 0.5, -3), Vector3.new(5, 0.5, 17))
				expect(#beside).to.equal(3)
				expect(beside[2].Z > TrailRules.BAR_BACK_Z).to.equal(true)
				expect(clear(beside)).to.equal(true)
				-- street to the lobby: the doorway alone
				expect(#TrailRules.route(Vector3.new(-14, 0.5, -24), Vector3.new(10, 0.5, -8))).to.equal(
					3
				)
			end
		)

		it("reaches a cat on the counter from the side the player is on (goalSlim)", function()
			local cat = Vector3.new(3.4, 3.38, 1.1)
			expect(#TrailRules.route(Vector3.new(-10, 0.5, -10), cat)).to.equal(2)
			expect(#TrailRules.route(Vector3.new(5, 0.5, 17), cat)).to.equal(2)
			local fromStreet = TrailRules.route(Vector3.new(-14, 0.5, -24), cat)
			expect(#fromStreet).to.equal(3)
			expect(fromStreet[2].X).to.equal(TrailRules.DOOR.X)
		end)

		it("puts every corner at the feet's height", function()
			for _, p in TrailRules.route(Vector3.new(-14, 2, -24), Vector3.new(5, 0.5, 17)) do
				if p ~= Vector3.new(5, 0.5, 17) then
					expect(p.Y).to.equal(2)
				end
			end
		end)
	end)

	-- (issue 4627) the picture Derek sent: from the wash floor out to the entrance and back to the back door
	describe("TrailRules.shortWay (trailShort)", function()
		local LONG = TrailRules.BAR_END_X
		local DOOR = Vector3.new(12, 0.5, 32.5) -- SpotGardenDoor
		local DESK = Vector3.new(19.6, 0.5, 34) -- the expedition desk in the hotel

		local function length(points: { Vector3 }): number
			local sum = 0
			for i = 2, #points do
				local a, b = points[i - 1], points[i]
				sum += Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
			end
			return sum
		end

		-- What the way runs into: the counter, or the middle of the front or back wall away from its doorway; nil
		-- when clear. Worked out, not sampled: the grid below walks thousands of ways.
		local function hit(points: { Vector3 }, barEnd: number): string?
			for i = 2, #points do
				local a, b = points[i - 1], points[i]
				local dz = b.Z - a.Z
				local function xAt(z: number): number
					return if dz == 0
						then a.X
						else a.X + (b.X - a.X) * math.clamp((z - a.Z) / dz, 0, 1)
				end
				local low, high = math.min(a.Z, b.Z), math.max(a.Z, b.Z)
				if low < 2.4 and high > -1.7 then
					local x = math.max(xAt(-1.7), xAt(2.4))
					if x > barEnd and math.min(xAt(-1.7), xAt(2.4)) < 24 then
						return "counter"
					end
				end
				local front, back = xAt(-16.5), xAt(32.5)
				if low < -16.5 and high > -16.5 and math.abs(front) < 24 then
					if front < -9 or front > -1 then
						return "front wall"
					end
				end
				if low < 32.5 and high > 32.5 and math.abs(back) < 24 then
					if back < 8.5 or back > 15.5 then
						return "back wall"
					end
				end
			end
			return nil
		end

		it("goes straight from the wash floor to the back door, never by the entrance", function()
			local from = Vector3.new(-8, 0.5, 24)
			local old = TrailRules.route(from, DOOR)
			expect(length(old) > 60).to.equal(true) -- the bug: out to the front door and back
			local way = TrailRules.shortWay(from, DOOR, LONG)
			expect(#way).to.equal(2)
			expect(length(way) < 25).to.equal(true)
		end)

		it("goes through the back door between the wash floor and the hotel, both ways", function()
			local tub = Vector3.new(5, 0.5, 17)
			local way = TrailRules.shortWay(tub, DESK, LONG)
			expect(#way).to.equal(3)
			expect(way[2].X).to.equal(TrailRules.BACK_DOOR.X)
			expect(#TrailRules.shortWay(DESK, tub, LONG)).to.equal(3)
			-- both ends in the hotel: straight
			expect(#TrailRules.shortWay(Vector3.new(-10, 0.5, 40), DESK, LONG)).to.equal(2)
		end)

		it("goes from the street through both doors and round the counter to the hotel", function()
			local way = TrailRules.shortWay(Vector3.new(-14, 0.5, -24), DESK, LONG)
			expect(way[2].X).to.equal(TrailRules.DOOR.X)
			expect(way[#way - 1].X).to.equal(TrailRules.BACK_DOOR.X)
			expect(hit(way, LONG)).to.equal(nil)
		end)

		it("keeps close to a short wall counter's own end", function()
			-- 3 places, a new spa: the counter ends at x 7.2, so the way from the door to the tub is straight
			local barEnd = TrailRules.wallBarEnd(3)
			expect(math.abs(barEnd - 7.2) < 1e-6).to.equal(true)
			local tub = Vector3.new(5, 0.5, 17)
			expect(#TrailRules.shortWay(Vector3.new(-5, 0.5, -10), tub, barEnd)).to.equal(2)
			expect(#TrailRules.route(Vector3.new(-5, 0.5, -10), tub) > 2).to.equal(true)
			-- all 6 places reach about where the plot's own counter did
			expect(math.abs(TrailRules.wallBarEnd(6) - LONG) < 0.5).to.equal(true)
		end)

		it("reaches a cat on the counter from the side the player is on", function()
			local cat = Vector3.new(13, 3.38, 1.1)
			expect(#TrailRules.shortWay(Vector3.new(5, 0.5, 17), cat, LONG)).to.equal(2)
			expect(#TrailRules.shortWay(Vector3.new(10, 0.5, -8), cat, LONG)).to.equal(2)
			expect(#TrailRules.shortWay(Vector3.new(-14, 0.5, -24), cat, LONG)).to.equal(3)
		end)

		it(
			"never runs through the counter or a wall, and is never a detour next to the old way",
			function()
				local spots = {
					DOOR,
					DESK,
					Vector3.new(5, 0.5, 17), -- the tub
					Vector3.new(-22.5, 0.5, 21), -- the builder
					Vector3.new(-17.5, 0.5, 28.5), -- Jo
					Vector3.new(-22.4, 0.5, -9.5), -- the gift stand
					Vector3.new(21.2, 0.5, -11), -- the crate
					Vector3.new(0, 0.5, -30.6), -- the box in the street
				}
				for places = 3, 6 do
					local barEnd = TrailRules.wallBarEnd(places)
					for x = -22, 22, 4 do
						for z = -30, 56, 4 do
							local from = Vector3.new(x, 0.5, z)
							if hit({ from, from }, barEnd - 1) == nil then
								for _, spot in spots do
									local way = TrailRules.shortWay(from, spot, barEnd)
									local why = hit(way, barEnd)
									if why then
										error(
											`{from} to {spot}, {places} places: through the {why}`
										)
									end
									local back = TrailRules.shortWay(spot, from, barEnd)
									expect(math.abs(length(back) - length(way)) < 1e-3).to.equal(
										true
									)
									local old = TrailRules.route(from, spot)
									if hit(old, barEnd) == nil then
										local more = length(way) - length(old)
										-- a few studs at most: the middle of a doorway, where the old way grazed its frame
										if more > 3 then
											error(
												`{from} to {spot}, {places} places: {more} longer`
											)
										end
									end
								end
							end
						end
					end
				end
			end
		)
	end)

	describe("TrailRules.floorHeights (trailRound)", function()
		it("keeps samples over a prop's top on the floor", function()
			local out = TrailRules.floorHeights(
				{ 0.5, 0.5, 3.3, 3.3, 0.5, 0.5 },
				{ 50, 40, 30, 20, 10, 0 },
				0.5
			)
			expect(#out).to.equal(5) -- the last sample is inside END_STOP
			for _, h in out do
				expect(h).to.equal(0.5)
			end
		end)

		it("follows a small step up, and stops at the edge of the prop at the end", function()
			local out = TrailRules.floorHeights(
				{ 0, 0.6, 0.6, 3.2, 1.2, 1.2 },
				{ 10, 8, 6, 4, 2, 0 },
				0
			)
			expect(#out).to.equal(3)
			expect(out[2]).to.equal(0.6)
		end)

		it("always ends outside the tub, pointing at it from the floor", function()
			local out = TrailRules.floorHeights(
				{ 0.5, 0.5, 0.5, 0.5, 0.5, 0.5 },
				{ 10, 8, 6, 4, 2, 0 },
				0.5
			)
			expect(#out).to.equal(4)
		end)

		it(
			"keeps the feet's sample, so a line next to the tub draws nothing rather than climbing in",
			function()
				expect(#TrailRules.floorHeights({ 0.5, 3, 3 }, { 2, 1, 0 }, 0.5)).to.equal(1)
			end
		)
	end)
end
