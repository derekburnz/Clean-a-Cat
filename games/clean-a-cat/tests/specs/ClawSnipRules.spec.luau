--!strict
return function()
	local ClawSnipRules = require(game:GetService("ReplicatedStorage").Shared.ClawSnipRules)

	describe("ClawSnipRules.nearest", function()
		local points = { Vector2.new(100, 100), Vector2.new(160, 100), Vector2.new(400, 300) }

		it("picks the claw under the tap", function()
			local index =
				ClawSnipRules.nearest(points, Vector2.new(150, 104), ClawSnipRules.TAP_RADIUS)
			expect(index).to.equal(2)
		end)

		it(
			"misses when no claw is within the radius, but still names the nearest for the wobble",
			function()
				local hit =
					ClawSnipRules.nearest(points, Vector2.new(250, 200), ClawSnipRules.TAP_RADIUS)
				expect(hit).to.equal(nil)
				local near, distance = ClawSnipRules.nearest(points, Vector2.new(250, 200))
				expect(near).to.equal(2)
				expect(distance > ClawSnipRules.TAP_RADIUS).to.equal(true)
			end
		)

		it("finds nothing with no claws left", function()
			expect(ClawSnipRules.nearest({}, Vector2.new(0, 0))).to.equal(nil)
		end)
	end)

	describe("ClawSnipRules.closeAim", function()
		it("looks a little above the claw tips, straight up", function()
			local aim = ClawSnipRules.closeAim(Vector3.new(3, 1, -2))
			expect(aim.X).to.be.near(3, 1e-6)
			expect(aim.Y).to.be.near(1 + ClawSnipRules.CLOSE_AIM_UP, 1e-6)
			expect(aim.Z).to.be.near(-2, 1e-6)
			expect(ClawSnipRules.CLOSE_AIM_UP > 0).to.equal(true)
		end)
	end)

	describe("ClawSnipRules.closeEye", function()
		it("stands in front of the paw on the wide shot's side, a little above", function()
			local eye = ClawSnipRules.closeEye(Vector3.new(0, 2, 0), Vector3.new(0, 5, 20))
			expect(eye.X).to.be.near(0, 1e-6)
			expect(eye.Z).to.be.near(ClawSnipRules.CLOSE_DISTANCE, 1e-6)
			expect(eye.Y).to.be.near(2 + ClawSnipRules.CLOSE_LIFT, 1e-6)
		end)

		it("looks from +Z when the wide shot is straight above", function()
			local eye = ClawSnipRules.closeEye(Vector3.new(1, 0, 1), Vector3.new(1, 9, 1))
			expect(eye.Z).to.be.near(1 + ClawSnipRules.CLOSE_DISTANCE, 1e-6)
		end)
	end)

	describe("ClawSnipRules.hintDue", function()
		it("waits HINT_AFTER seconds", function()
			expect(ClawSnipRules.hintDue(ClawSnipRules.HINT_AFTER - 0.1)).to.equal(false)
			expect(ClawSnipRules.hintDue(ClawSnipRules.HINT_AFTER)).to.equal(true)
			expect(ClawSnipRules.hintDue(0 / 0)).to.equal(false)
		end)
	end)
end
