--!strict
return function()
	local WaitAreaRules = require(game:GetService("ReplicatedStorage").Shared.WaitAreaRules)

	describe("WaitAreaRules", function()
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
		local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)

		-- an owner at the counter's third place, facing the spa (+Z), and the first waiting spot
		local counter = Vector3.new(9.8, 0.5, -19.4)
		local inward = Vector3.new(0, 0, 1)
		local wait1 = Vector3.new(-13.5, 0.5, -22.3)

		it("is behind its own switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WaitAreaRules.FLAG]).to.equal(true)
		end)

		it("has its spots on the big plot only", function()
			for index = 1, WaitAreaRules.SPOTS do
				local name = WaitAreaRules.spotName(index)
				expect(SpaLayout.plotSpotFor(name, true) ~= nil).to.equal(true)
				expect(SpaLayout.plotSpotFor(name, false)).to.equal(nil)
			end
			expect(SpaLayout.plotSpotFor(WaitAreaRules.PICKUP_SPOT, true) ~= nil).to.equal(true)
			expect(WaitAreaRules.spotName(0)).to.equal("SpotWait1")
			expect(WaitAreaRules.spotName(99)).to.equal(`SpotWait{WaitAreaRules.SPOTS}`)
			expect(WaitAreaRules.spotName(0 / 0)).to.equal("SpotWait1")
		end)

		it(
			"stands the waiting owners clear of the counter's customers and of each other",
			function()
				local first = SpaLayout.plotSpotFor("SpotCounter1", true) :: any
				local last: Vector3? = nil
				for index = 1, WaitAreaRules.SPOTS do
					local spot = (SpaLayout.plotSpotFor(WaitAreaRules.spotName(index), true) :: any).position
					-- left of the entrance (x -9 to -1) and of the pot beside it, and in front of the Front Garden (z -21)
					expect(spot.X < -11.55).to.equal(true)
					expect(spot.Z < -21).to.equal(true)
					expect(first.position.X - spot.X > 10).to.equal(true)
					if last then
						expect((spot - last).Magnitude >= 2.4).to.equal(true)
					end
					last = spot
				end
			end
		)

		it("gives the lowest free spot", function()
			expect(WaitAreaRules.freeSpot({})).to.equal(1)
			expect(WaitAreaRules.freeSpot({ [1] = true })).to.equal(2)
			expect(WaitAreaRules.freeSpot({ [1] = true, [3] = true })).to.equal(2)
			expect(WaitAreaRules.freeSpot({ [2] = true })).to.equal(1)
			expect(WaitAreaRules.freeSpot({ [1] = true, [2] = true, [3] = true })).to.equal(nil)
		end)

		it("moves the tip jar only with the switch on, on the big plot", function()
			expect(WaitAreaRules.jarShift("SpotTipJar", true, true)).to.equal(
				WaitAreaRules.JAR_SHIFT
			)
			expect(WaitAreaRules.jarShift("SpotTipJar", false, true)).to.equal(Vector3.zero)
			expect(WaitAreaRules.jarShift("SpotTipJar", true, false)).to.equal(Vector3.zero)
			expect(WaitAreaRules.jarShift("SpotTub", true, true)).to.equal(Vector3.zero)
			-- the far end: past the sixth counter cat
			local jar = (SpaLayout.plotSpotFor("SpotTipJar", true) :: any).position
			local sixth = (SpaLayout.plotSpotFor("SpotCounterCat6", true) :: any).position
			local moved = jar + WaitAreaRules.JAR_SHIFT
			expect(moved.X > sixth.X + 1).to.equal(true)
			-- and still on the counter top (x 0.79 to 21.61, z -17.7 to -13.6), the jar being 1.04 wide
			expect(moved.X + 0.52 <= 21.61).to.equal(true)
			expect(moved.Z - 0.52 >= -17.7 and moved.Z + 0.52 <= -13.6).to.equal(true)
			expect(moved.Y).to.be.near(jar.Y, 1e-9)
		end)

		it("walks back from the counter, along the front, then in", function()
			local points = WaitAreaRules.path(counter, inward, wait1)
			expect(#points).to.equal(3)
			-- back: straight away from the counter, no step sideways
			expect(points[1].X).to.be.near(9.8, 1e-6)
			expect(points[1].Z).to.be.near(-19.4 - WaitAreaRules.BACK, 1e-6)
			-- along: on the same lane, level with the spot
			expect(points[2].X).to.be.near(wait1.X, 1e-6)
			expect(points[2].Z).to.be.near(points[1].Z, 1e-6)
			-- then on to the spot itself
			expect((points[3] - wait1).Magnitude).to.be.near(0, 1e-6)
			-- the lane is behind every customer standing at the counter
			expect(points[1].Z < -19.4 - 2).to.equal(true)
		end)

		it("drops a leg with no length", function()
			local onLane = Vector3.new(-13.5, 0.5, -19.4 - WaitAreaRules.BACK)
			expect(#WaitAreaRules.path(counter, inward, onLane)).to.equal(2)
			local behind = Vector3.new(9.8, 0.5, -19.4 - WaitAreaRules.BACK)
			expect(#WaitAreaRules.path(counter, inward, behind)).to.equal(1)
		end)

		it("walks at a steady pace and ends on the spot", function()
			local start = counter
			local points = WaitAreaRules.path(counter, inward, wait1)
			local length = WaitAreaRules.length(start, points)
			expect(length).to.be.near(WaitAreaRules.BACK + 23.3 + 0.3, 1e-6)
			local seconds = WaitAreaRules.seconds(start, points)
			expect(seconds).to.be.near(length / WaitAreaRules.SPEED, 1e-9)
			local at0 = WaitAreaRules.at(start, points, 0)
			expect((at0 - start).Magnitude).to.be.near(0, 1e-6)
			local half, facing = WaitAreaRules.at(start, points, seconds / 2)
			expect(half.Z).to.be.near(points[1].Z, 1e-6) -- on the lane
			expect((facing :: Vector3).X).to.be.near(-1, 1e-6) -- walking left
			local last, lastFacing = WaitAreaRules.at(start, points, seconds + 5)
			expect((last - wait1).Magnitude).to.be.near(0, 1e-6)
			expect(math.abs((lastFacing :: Vector3).Z)).to.be.near(1, 1e-6) -- the last leg is straight on to the spot
			local odd = WaitAreaRules.at(start, points, 0 / 0)
			expect((odd - wait1).Magnitude).to.be.near(0, 1e-6)
		end)

		it("never snaps a short walk, and stands still with no walk at all", function()
			local start = Vector3.new(0, 0.5, 0)
			expect(WaitAreaRules.seconds(start, { Vector3.new(0.1, 0.5, 0) })).to.equal(
				WaitAreaRules.LEAST_SECONDS
			)
			local spot, facing = WaitAreaRules.at(start, {}, 1)
			expect((spot - start).Magnitude).to.equal(0)
			expect(facing).to.equal(nil)
		end)
	end)
end
