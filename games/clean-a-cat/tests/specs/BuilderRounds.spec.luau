--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BuilderRounds =
		require(Client:WaitForChild("Effects"):WaitForChild("BuilderRounds")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("BuilderRounds (builderRounds, issue 1739)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BuilderRounds.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuilderRounds.FLAG]).to.equal(true)
		end)
		it("works round the box, outside it, on the floor, starting on the near side", function()
			local center = Vector3.new(10, 2, 0)
			local size = Vector3.new(4, 4, 6)
			local from = Vector3.new(10, 0, 20)
			local spots = BuilderRounds.spots(center, size, from)
			expect(#spots).to.equal(BuilderRounds.SPOTS)
			for _, spot in spots do
				expect(spot.Y).to.be.near(0, 1e-6)
				local flat = Vector3.new(spot.X - center.X, 0, spot.Z - center.Z).Magnitude
				expect(flat >= 3).to.equal(true)
			end
			local nearest = spots[1]
			for i = 2, #spots do
				expect((spots[i] - from).Magnitude >= (nearest - from).Magnitude).to.equal(true)
			end
		end)
		it("walks, stands, then hammers on each leg", function()
			local walk = BuilderRounds.walkSeconds(5)
			local a, hammering = BuilderRounds.leg(0, walk)
			expect(a).to.equal(0)
			expect(hammering).to.equal(false)
			local done, still = BuilderRounds.leg(walk + 0.01, walk)
			expect(done).to.equal(1)
			expect(still).to.equal(false)
			local _, working = BuilderRounds.leg(walk + BuilderRounds.STAND + 0.01, walk)
			expect(working).to.equal(true)
			expect(BuilderRounds.walkSeconds(0)).to.equal(BuilderRounds.MIN_WALK)
		end)
	end)
end
