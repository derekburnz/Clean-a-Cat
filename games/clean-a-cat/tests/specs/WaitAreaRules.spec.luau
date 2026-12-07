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

		it(
			"keeps the seat builds behind their own switch, with a place and a picture each",
			function()
				local BuildRules = require(game:GetService("ReplicatedStorage").Shared.BuildRules)
				local CatalogueRules =
					require(game:GetService("ReplicatedStorage").Shared.CatalogueRules)
				expect(LiveFlags.OFF_BY_DEFAULT[WaitAreaRules.SEATS_FLAG]).to.equal(true)
				local tips = { 0.1, 0.15, 0.2 }
				for tier = 1, 3 do
					local id = `WaitSeats{tier}`
					expect(BuildRules.ITEMS[id] ~= nil).to.equal(true)
					local place = CatalogueRules.PLACES[id]
					expect(place.model).to.equal(`CleanACat_Build_WaitSeats{tier}`)
					expect(SpaLayout.plotSpotFor(place.spots[1], true) ~= nil).to.equal(true)
					-- the placed build's name starts with SEATS_MODEL, which is how the owners find its seats
					expect(string.sub(id, 1, #WaitAreaRules.SEATS_MODEL)).to.equal(
						WaitAreaRules.SEATS_MODEL
					)
					-- with bigSteps every one gives 10% or more, on top of the cap
					local big = CatalogueRules.perk(id, true) :: any
					expect(big.tips).to.equal(tips[tier])
					expect(big.onTop).to.equal(true)
				end
				-- only the best seat built counts
				local function shown(_id: string): boolean
					return true
				end
				local both =
					CatalogueRules.perks({ WaitSeats1 = true, WaitSeats3 = true }, shown, nil, true)
				expect(both).to.be.near(0.2, 1e-9)
				local old = CatalogueRules.perks(
					{ WaitSeats1 = true, WaitSeats2 = true },
					shown,
					nil,
					false
				)
				expect(old).to.be.near(0.05, 1e-9)
			end
		)

		it(
			"stands an owner in front of each seat, and never fewer wait than without seats",
			function()
				expect(WaitAreaRules.most(0)).to.equal(WaitAreaRules.SPOTS)
				expect(WaitAreaRules.most(2)).to.equal(WaitAreaRules.SPOTS)
				expect(WaitAreaRules.most(4)).to.equal(math.max(WaitAreaRules.SPOTS, 4))
				expect(WaitAreaRules.most(0 / 0)).to.equal(WaitAreaRules.SPOTS)
				expect(WaitAreaRules.seatIndex("Seat3")).to.equal(3)
				expect(WaitAreaRules.seatIndex("Seat")).to.equal(nil)
				expect(WaitAreaRules.seatIndex("Seat1b")).to.equal(nil)
				expect(WaitAreaRules.seatIndex("RootAttachment")).to.equal(nil)
				expect(#WaitAreaRules.seatSpots({}, Vector3.new(0, 0, -1), 0.5)).to.equal(0)
				-- two chairs facing the street (-Z): an owner in front of each on the floor, the next one beside them
				local seats = { Vector3.new(-15, 1.6, -22), Vector3.new(-17, 1.6, -22) }
				local spots = WaitAreaRules.seatSpots(seats, Vector3.new(0, 0.3, -1), 0.5)
				expect(#spots).to.equal(WaitAreaRules.most(2))
				expect(
					(spots[1] - Vector3.new(-15, 0.5, -22 - WaitAreaRules.SEAT_FRONT)).Magnitude
						< 1e-6
				).to.equal(true)
				expect(
					(spots[2] - Vector3.new(-17, 0.5, -22 - WaitAreaRules.SEAT_FRONT)).Magnitude
						< 1e-6
				).to.equal(true)
				if #spots > 2 then
					expect(
						(spots[3] - Vector3.new(-19, 0.5, -22 - WaitAreaRules.SEAT_FRONT)).Magnitude
							< 1e-6
					).to.equal(true)
				end
				-- one seat alone: the row goes on to its side, never on top of it
				local one = WaitAreaRules.seatSpots({ seats[1] }, Vector3.new(0, 0, -1), 0.5)
				expect(#one).to.equal(WaitAreaRules.most(1))
				for index = 2, #one do
					expect((one[index] - one[index - 1]).Magnitude > 2).to.equal(true)
				end
			end
		)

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
			-- the walk-in room's jar stands by the pickup end already
			expect(WaitAreaRules.jarShift("SpotTipJar", true, true, true)).to.equal(Vector3.zero)
			expect(WaitAreaRules.jarShift("SpotTipJar", true, true, false)).to.equal(
				WaitAreaRules.JAR_SHIFT
			)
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

	describe("WaitAreaRules spaInside (issue 1890)", function()
		it("waits in the lobby in the walk-in room, and outside without it", function()
			expect(WaitAreaRules.spotName(1, true)).to.equal(`{WaitAreaRules.INSIDE_PREFIX}1`)
			expect(WaitAreaRules.spotName(WaitAreaRules.SPOTS, true)).to.equal(
				`{WaitAreaRules.INSIDE_PREFIX}{WaitAreaRules.SPOTS}`
			)
			expect(WaitAreaRules.spotName(2, false)).to.equal(`{WaitAreaRules.SPOT_PREFIX}2`)
			expect(WaitAreaRules.spotName(2)).to.equal(`{WaitAreaRules.SPOT_PREFIX}2`)
		end)

		it("keeps the same number of places inside, however it is asked", function()
			expect(WaitAreaRules.spotName(0, true)).to.equal(`{WaitAreaRules.INSIDE_PREFIX}1`)
			expect(WaitAreaRules.spotName(WaitAreaRules.SPOTS + 4, true)).to.equal(
				`{WaitAreaRules.INSIDE_PREFIX}{WaitAreaRules.SPOTS}`
			)
		end)
	end)
end
