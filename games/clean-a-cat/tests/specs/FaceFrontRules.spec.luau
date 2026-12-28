--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local FaceFrontRules = require(Shared:WaitForChild("FaceFrontRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	-- As CFrame.Angles(0, yaw, 0) turns a direction (the test runner has no CFrame).
	local function turned(look: Vector3, yaw: number): Vector3
		local c, s = math.cos(yaw), math.sin(yaw)
		return Vector3.new(c * look.X + s * look.Z, look.Y, c * look.Z - s * look.X)
	end

	describe("FaceFrontRules (faceFront, issue 4695)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FaceFrontRules.FLAG]).to.equal(true)
		end)

		it("turns him from any angle back to the way his seat faces", function()
			for _, front in
				{ Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(-0.6, 0, 0.8) }
			do
				for degrees = -180, 180, 15 do
					local look = turned(front, math.rad(degrees))
					local back = turned(look, FaceFrontRules.yawTo(look, front))
					expect(back:Dot(front) > 0.9998).to.equal(true)
				end
			end
		end)

		it("takes the short way round", function()
			local front = Vector3.new(0, 0, -1)
			-- the foam's three quarter turns: one more quarter the same way, not three back
			local yaw = FaceFrontRules.yawTo(turned(front, 3 * math.pi / 2), front)
			expect(math.abs(yaw - math.pi / 2) < 1e-3).to.equal(true)
			for degrees = -180, 180, 15 do
				local turn = FaceFrontRules.yawTo(turned(front, math.rad(degrees)), front)
				expect(math.abs(turn) <= math.pi + 1e-6).to.equal(true)
			end
		end)

		it("leaves him alone when he faces it, or when there is no way to tell", function()
			local front = Vector3.new(0, 0, -1)
			expect(FaceFrontRules.yawTo(front, front)).to.equal(0)
			expect(FaceFrontRules.yawTo(turned(front, math.rad(0.5)), front)).to.equal(0)
			expect(FaceFrontRules.yawTo(Vector3.yAxis, front)).to.equal(0)
			expect(FaceFrontRules.yawTo(front, Vector3.zero)).to.equal(0)
			expect(FaceFrontRules.yawTo(Vector3.new(0 / 0, 0, 0), front)).to.equal(0)
		end)

		it("acts at every stage with a cat to wash or to photograph", function()
			for _, stage in { "dirty", "clean", "fluffed", "styled" } do
				expect(FaceFrontRules.at(stage)).to.equal(true)
			end
			expect(FaceFrontRules.at("waiting")).to.equal(false)
			expect(FaceFrontRules.at("done")).to.equal(false)
		end)
	end)
end
