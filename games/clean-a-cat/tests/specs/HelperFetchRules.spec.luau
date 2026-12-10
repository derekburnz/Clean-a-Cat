--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local HelperFetchRules = require(game:GetService("ReplicatedStorage").Shared.HelperFetchRules)

	describe("HelperFetchRules (helperFetch, issue 884)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, HelperFetchRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HelperFetchRules.FLAG]).to.equal(true)
		end)

		it("stops short of the cat on the helper's own side, on the floor", function()
			local from = Vector3.new(0, 0.5, 10)
			local stop = HelperFetchRules.stopFor(from, Vector3.new(0, 3.2, -10))
			expect(math.abs(stop.Y - 0.5) < 1e-6).to.equal(true)
			expect(math.abs(stop.Z - (-10 + HelperFetchRules.SHORT_OF)) < 1e-6).to.equal(true)
			-- a cat closer than that: they stay put
			expect(HelperFetchRules.stopFor(from, Vector3.new(0, 3, 9))).to.equal(from)
		end)

		it(
			"walks out empty, picks the cat up half way through the stop and carries it back",
			function()
				local from, to = Vector3.new(0, 0, 0), Vector3.new(0, 0, -18)
				local walk = HelperFetchRules.walkSeconds(from, to)
				expect(math.abs(walk - 18 / HelperFetchRules.SPEED) < 1e-6).to.equal(true)
				local pick = HelperFetchRules.PICK_SECONDS
				local out = HelperFetchRules.pose("fetch", from, to, walk / 2)
				expect(out.holding).to.equal(false)
				expect(math.abs(out.position.Z - -9) < 1e-6).to.equal(true)
				expect(out.facing.Z < 0).to.equal(true)
				expect(HelperFetchRules.pose("fetch", from, to, walk + pick * 0.25).holding).to.equal(
					false
				)
				expect(HelperFetchRules.pose("fetch", from, to, walk + pick * 0.75).holding).to.equal(
					true
				)
				local back = HelperFetchRules.pose("fetch", from, to, walk + pick + walk / 2)
				expect(back.holding).to.equal(true)
				expect(back.facing.Z > 0).to.equal(true)
				local home = HelperFetchRules.pose(
					"fetch",
					from,
					to,
					HelperFetchRules.totalSeconds(from, to) + 0.01
				)
				expect(home.done).to.equal(true)
				expect(home.holding).to.equal(false)
				expect(math.abs(HelperFetchRules.pickAt(from, to) - (walk + pick / 2)) < 1e-6).to.equal(
					true
				)
			end
		)

		it("carries the clean cat out and walks back empty", function()
			local from, to = Vector3.new(0, 0, 0), Vector3.new(9, 0, 0)
			local walk = HelperFetchRules.walkSeconds(from, to)
			expect(HelperFetchRules.pose("return", from, to, walk / 2).holding).to.equal(true)
			expect(
				HelperFetchRules.pose(
					"return",
					from,
					to,
					walk + HelperFetchRules.PICK_SECONDS + 0.1
				).holding
			).to.equal(false)
		end)

		it("keeps every walk between its bounds", function()
			local here = Vector3.new(1, 0, 1)
			expect(HelperFetchRules.walkSeconds(here, here)).to.equal(HelperFetchRules.MIN_WALK)
			expect(HelperFetchRules.walkSeconds(here, Vector3.new(500, 0, 0))).to.equal(
				HelperFetchRules.MAX_WALK
			)
			expect(HelperFetchRules.pose("fetch", here, Vector3.new(5, 0, 1), 0 / 0).done).to.equal(
				false
			)
		end)
		it(
			"keeps to the aisles on the big spa, never the straight line through the tubs",
			function()
				-- the big plot's own spots (SpaLayout.BIG_SPOTS): Jo's stand, the tub, station 4, counter cat 1
				local aisle = HelperFetchRules.aisle(
					Vector3.new(-17.5, 0.5, 12.5),
					Vector3.new(5, 0.5, 1),
					Vector3.new(21.2, 0.5, 1),
					Vector3.new(3.4, 3.38, -14.9)
				)
				-- half way between the stands and the tub, which stands 3 studs further back since issue 1527
				expect(math.abs(aisle.front - 6.75) < 1e-6).to.equal(true)
				expect(math.abs(aisle.lane - 13.1) < 1e-6).to.equal(true)
				expect(math.abs(aisle.counter - (-14.9 + HelperFetchRules.COUNTER_GAP)) < 1e-6).to.equal(
					true
				)
				local from = Vector3.new(-20.1, 0.5, 12.9)
				local via, stop = HelperFetchRules.route(from, Vector3.new(6.6, 3.38, -14.9), aisle)
				expect(#via).to.equal(3)
				expect(math.abs(stop.X - 6.6) < 1e-6 and math.abs(stop.Z - aisle.counter) < 1e-6).to.equal(
					true
				)
				expect(math.abs(stop.Y - from.Y) < 1e-6).to.equal(true)
				-- down the lane on the open side of the tub, clear of the Tools board at X -2.9 to 0.9 (Sync on 49f4f89)
				expect(math.abs(via[2].X - 13.1) < 1e-6 and math.abs(via[3].X - 13.1) < 1e-6).to.equal(
					true
				)
				-- 1.3 studs clear of the counter's edge for a helper 2 studs wide
				expect(HelperFetchRules.COUNTER_GAP - 1.3 >= 1.2).to.equal(true)
				-- a cat at the door line (no counter): the straight line, as before
				local none, straight =
					HelperFetchRules.route(from, Vector3.new(-5, 0.5, -21), aisle)
				expect(#none).to.equal(0)
				expect(straight).to.equal(HelperFetchRules.stopFor(from, Vector3.new(-5, 0.5, -21)))
				local plain = HelperFetchRules.route(from, Vector3.new(13, 3.38, -14.9), nil)
				expect(#plain).to.equal(0)
			end
		)

		it(
			"walks in front of the tub row when the stands stand in it (helperRow, issue 2839)",
			function()
				local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)
				expect(HelperFetchRules.ROW_FRONT).to.equal(SpaLayout.ROW_FRONT)
				-- the walk-in plot: Jo's row stand, the tub, station 4, the wall counter's first cat
				local tub = Vector3.new(5, 0.5, 17)
				local stand = Vector3.new(-11, 0.5, 17)
				local aisle = HelperFetchRules.aisle(
					stand,
					tub,
					Vector3.new(21.2, 0.5, 17),
					Vector3.new(17.7, 3.38, 1.1)
				)
				expect(math.abs(aisle.front - (17 - HelperFetchRules.ROW_FRONT)) < 1e-6).to.equal(
					true
				)
				-- in front of every row stand's front edge (3.4 before its spot) and the tub's (2.35)
				expect(aisle.front < 17 - 3.4).to.equal(true)
				local from = stand + Vector3.new(-2.6, 0, 0.4)
				local via = HelperFetchRules.route(from, Vector3.new(13.5, 3.38, 1.1), aisle)
				expect(#via).to.equal(3)
				for _, corner in via do
					expect(corner.Z <= 17 - 3.4).to.equal(true)
				end
				-- a stand behind the tub keeps the half way aisle
				local back = HelperFetchRules.aisle(
					Vector3.new(-16, 0.5, 27.8),
					tub,
					Vector3.new(21.2, 0.5, 17),
					Vector3.new(17.7, 3.38, 1.1)
				)
				expect(math.abs(back.front - 22.4) < 1e-6).to.equal(true)
			end
		)

		it("gives a turned town ring spa the same walk, turned with it (issue 2844)", function()
			local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)
			-- the walk-in plot's own spots: Jo's row stand, the tub, station 4, the wall counter's first cat
			local standLocal = Vector3.new(-11, 0.5, 17)
			local tubLocal = Vector3.new(5, 0.5, 17)
			local farLocal = Vector3.new(21.2, 0.5, 17)
			local catLocal = Vector3.new(17.7, 3.38, 1.1)
			local fromLocal = standLocal + Vector3.new(-2.6, 0, 0.4)
			local plainVia, plainStop = HelperFetchRules.route(
				fromLocal,
				catLocal,
				HelperFetchRules.aisle(standLocal, tubLocal, farLocal, catLocal)
			)
			expect(#plainVia).to.equal(3)
			for slot = 1, SpaLayout.PLOT_COUNT do
				local pivot, yaw = SpaLayout.slotPose(slot, true)
				local frame: HelperFetchRules.Frame = { pivot = pivot, yaw = yaw }
				local function world(v: Vector3): Vector3
					return pivot + SpaLayout.turn(v, yaw)
				end
				-- world spots back into the plot's frame
				expect(
					(HelperFetchRules.toPlot(frame, world(tubLocal)) - tubLocal).Magnitude < 1e-6
				).to.equal(true)
				local aisle = HelperFetchRules.aisle(
					HelperFetchRules.toPlot(frame, world(standLocal)),
					HelperFetchRules.toPlot(frame, world(tubLocal)),
					HelperFetchRules.toPlot(frame, world(farLocal)),
					HelperFetchRules.toPlot(frame, world(catLocal))
				)
				local via, stop =
					HelperFetchRules.routeOn(frame, world(fromLocal), world(catLocal), aisle)
				expect(#via).to.equal(#plainVia)
				for i, corner in via do
					expect((corner - world(plainVia[i])).Magnitude < 1e-4).to.equal(true)
				end
				expect((stop - world(plainStop)).Magnitude < 1e-4).to.equal(true)
			end
			-- no frame: the route as it is
			local via = HelperFetchRules.routeOn(
				nil,
				fromLocal,
				catLocal,
				HelperFetchRules.aisle(standLocal, tubLocal, farLocal, catLocal)
			)
			expect(#via).to.equal(3)
		end)

		it("writes the corners as text and reads them back, and bad text as none", function()
			local corners = { Vector3.new(-20.1, 0.25, 2.75), Vector3.new(-1, 0.25, -15.9) }
			local back = HelperFetchRules.decode(HelperFetchRules.encode(corners))
			expect(#back).to.equal(2)
			expect((back[2] - corners[2]).Magnitude < 0.01).to.equal(true)
			expect(#HelperFetchRules.decode("")).to.equal(0)
			expect(#HelperFetchRules.decode("1,2;x")).to.equal(0)
			expect(#HelperFetchRules.decode(nil)).to.equal(0)
		end)

		it("walks the corners out and back, facing each stretch", function()
			local from, to = Vector3.new(0, 0, 0), Vector3.new(10, 0, -10)
			local via = { Vector3.new(0, 0, -10) }
			local walk = HelperFetchRules.walkSeconds(from, to, via)
			expect(math.abs(walk - 20 / HelperFetchRules.SPEED) < 1e-6).to.equal(true)
			local early = HelperFetchRules.pose("fetch", from, to, walk / 4, via)
			expect(math.abs(early.position.Z - -5) < 1e-6 and math.abs(early.position.X) < 1e-6).to.equal(
				true
			)
			expect(early.facing.Z < -0.99).to.equal(true)
			local late = HelperFetchRules.pose("fetch", from, to, walk * 0.75, via)
			expect(math.abs(late.position.X - 5) < 1e-6 and math.abs(late.position.Z - -10) < 1e-6).to.equal(
				true
			)
			expect(late.facing.X > 0.99).to.equal(true)
			local pick = HelperFetchRules.PICK_SECONDS
			local back = HelperFetchRules.pose("fetch", from, to, walk + pick + walk * 0.75, via)
			expect(math.abs(back.position.Z - -5) < 1e-6).to.equal(true)
			expect(back.facing.Z > 0.99).to.equal(true)
			expect(back.holding).to.equal(true)
			expect(
				math.abs(HelperFetchRules.totalSeconds(from, to, via) - (2 * walk + pick)) < 1e-6
			).to.equal(true)
		end)
	end)
end
