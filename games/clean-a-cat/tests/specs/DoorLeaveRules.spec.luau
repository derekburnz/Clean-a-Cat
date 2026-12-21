--!strict
return function()
	local DoorLeaveRules = require(game:GetService("ReplicatedStorage").Shared.DoorLeaveRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)

	describe("DoorLeaveRules", function()
		-- the walk-in room's doorway: z -17, facing into the room (+Z)
		local door = Vector3.new(-5, 0.5, -17)
		local into = Vector3.new(0, 0, 1)

		it("is behind its own switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[DoorLeaveRules.FLAG]).to.equal(true)
		end)

		it(
			"walks a seated owner out along the lane, through the doorway and onto the street",
			function()
				local seat = Vector3.new(12, 0.5, -12.8) -- in front of the lobby seats, near the front wall
				local points = DoorLeaveRules.path(seat, door, into)
				expect(#points).to.equal(4)
				-- out from the wall to the lane first, then along it, never closer to the wall than the lane
				expect(math.abs(points[1].Z - (-17 + DoorLeaveRules.LANE)) < 1e-3).to.equal(true)
				expect(math.abs(points[1].X - 12) < 1e-3).to.equal(true)
				expect(math.abs(points[2].X - -5) < 1e-3).to.equal(true)
				expect(math.abs(points[2].Z - points[1].Z) < 1e-3).to.equal(true)
				-- the doorway, then OUT studs outside
				expect((points[3] - Vector3.new(-5, 0.5, -17)).Magnitude < 1e-3).to.equal(true)
				expect(
					(points[4] - Vector3.new(-5, 0.5, -17 - DoorLeaveRules.OUT)).Magnitude < 1e-3
				).to.equal(true)
				for _, point in points do
					expect(point.Y).to.equal(0.5)
				end
			end
		)

		it("keeps the depth of an owner deeper in the room", function()
			local stand = Vector3.new(-12, 0.5, -9.5)
			local points = DoorLeaveRules.path(stand, door, into)
			expect(math.abs(points[1].Z - -9.5) < 1e-3).to.equal(true)
			expect(math.abs(points[1].X - -5) < 1e-3).to.equal(true)
			expect(#points).to.equal(3)
		end)

		it("fades only past the doorway and is gone at the end", function()
			local from = Vector3.new(12, 0.5, -12.8)
			local points = DoorLeaveRules.path(from, door, into)
			local seconds = DoorLeaveRules.seconds(from, points)
			local _, _, seenStart = DoorLeaveRules.at(from, points, 0)
			expect(seenStart).to.equal(0)
			local fadeAt = seconds - DoorLeaveRules.OUT / DoorLeaveRules.SPEED
			local spot, _, seenDoor = DoorLeaveRules.at(from, points, fadeAt - 0.05)
			expect(seenDoor).to.equal(0)
			expect(spot.Z > -17).to.equal(true)
			local _, facing, seenMid =
				DoorLeaveRules.at(from, points, fadeAt + (seconds - fadeAt) / 2)
			expect(math.abs(seenMid - 0.5) < 0.02).to.equal(true)
			expect(facing ~= nil and (facing :: Vector3).Z < -0.99).to.equal(true)
			local last, _, seenEnd = DoorLeaveRules.at(from, points, seconds)
			expect(seenEnd).to.equal(1)
			expect((last - points[#points]).Magnitude < 1e-3).to.equal(true)
		end)

		it("goes through the walk-in room's real doorway spot", function()
			local spot = SpaLayout.plotSpotFor(SpaLayout.DOOR_SPOT, true, true)
			expect(spot ~= nil).to.equal(true)
		end)
	end)
end
