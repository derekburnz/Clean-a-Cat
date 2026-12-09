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
