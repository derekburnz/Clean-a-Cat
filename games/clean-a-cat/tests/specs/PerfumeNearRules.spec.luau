--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PerfumeNearRules = require(Shared:WaitForChild("PerfumeNearRules")) :: any
	local LaterStepRules = require(Shared:WaitForChild("LaterStepRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	-- a × b spelled out: the runner's Vector3 has no Cross
	local function cross(a: Vector3, b: Vector3): Vector3
		return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
	end

	describe("PerfumeNearRules (perfumeNear, issue 3328)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PerfumeNearRules.FLAG]).to.equal(true)
		end)
		it("sprays on the cat and close beside him, and nowhere else", function()
			expect(PerfumeNearRules.sprays(true, 50, 3)).to.equal(true)
			expect(PerfumeNearRules.sprays(false, 3 * PerfumeNearRules.NEAR - 0.01, 3)).to.equal(
				true
			)
			expect(PerfumeNearRules.sprays(false, 3 * PerfumeNearRules.NEAR + 0.01, 3)).to.equal(
				false
			)
			expect(PerfumeNearRules.sprays(false, 0 / 0, 3)).to.equal(false)
			expect(PerfumeNearRules.sprays(false, 1, 0 / 0)).to.equal(false)
			expect(PerfumeNearRules.sprays(false, 0, 0)).to.equal(false)
		end)
		it("is closer than perfumeAim's reach, and still past his box's edge", function()
			expect(PerfumeNearRules.NEAR < LaterStepRules.PERFUME_NEAR).to.equal(true)
			expect(PerfumeNearRules.NEAR > 0.5).to.equal(true)
		end)
		it("stands the bottle upright with its nozzle at the spot, from any camera", function()
			local cameras = {
				{ Vector3.new(0, 0, -1), Vector3.new(1, 0, 0) },
				{ Vector3.new(0, -0.5, -0.86).Unit, Vector3.new(1, 0, 0) },
				{ Vector3.new(0.7, -0.3, 0.64).Unit, Vector3.new(0.67, 0, -0.74).Unit },
				{ Vector3.new(0, -1, 0), Vector3.new(1, 0, 0) }, -- straight down: no flat look to go by
			}
			for _, pair in cameras do
				local spot = Vector3.new(3, 2, -5)
				local pose = PerfumeNearRules.pose(spot, pair[1], pair[2])
				expect(pose.x.Magnitude).to.be.near(1, 1e-6)
				expect(pose.y.Magnitude).to.be.near(1, 1e-6)
				expect(pose.z.Magnitude).to.be.near(1, 1e-6)
				expect((cross(pose.x, pose.y) - pose.z).Magnitude).to.be.near(0, 1e-6)
				-- the spray (+Y) runs from the nozzle to the spot
				expect((pose.y - (spot - pose.at).Unit).Magnitude).to.be.near(0, 1e-6)
				-- the bottle's up (+Z) is nearly world up: it never lies on its side
				expect(pose.z.Y > 0.9).to.equal(true)
				expect(math.abs(pose.x.Y) < 1e-6).to.equal(true)
				-- beside the spot on the camera's side, not on it
				expect((pose.at - spot).Magnitude > 1).to.equal(true)
			end
		end)
	end)
end
