--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local DryStepRules = require(Shared:WaitForChild("DryStepRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("DryStepRules (handDryer, issue 3177)", function()
		it("the switch is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[DryStepRules.FLAG]).to.equal(true)
		end)
		it(
			"the hand dryer runs only with the switch on, no station and not for the opening's kitten",
			function()
				expect(DryStepRules.hand(false, true, false)).to.equal(true)
				expect(DryStepRules.hand(false, false, false)).to.equal(false)
				expect(DryStepRules.hand(true, true, false)).to.equal(false)
				expect(DryStepRules.hand(false, true, true)).to.equal(false)
			end
		)
		it("waves within its sway and holds still for Reduced Motion", function()
			expect(DryStepRules.wave(0, false)).to.be.near(1, 1e-9)
			local quarter = DryStepRules.SWAY_SECONDS / 4
			expect(DryStepRules.wave(quarter, false)).to.be.near(1 + DryStepRules.SWAY, 1e-9)
			expect(DryStepRules.wave(3 * quarter, false)).to.be.near(1 - DryStepRules.SWAY, 1e-9)
			expect(DryStepRules.wave(quarter, true)).to.equal(1)
			expect(DryStepRules.wave(0 / 0, false)).to.be.near(1, 1e-9)
			for step = 0, 40 do
				local wave = DryStepRules.wave(step * 0.05, false)
				expect(wave >= 1 - DryStepRules.SWAY - 1e-9).to.equal(true)
				expect(wave <= 1 + DryStepRules.SWAY + 1e-9).to.equal(true)
			end
		end)
		it(
			"holds the nozzle beside and over the cat, on the camera's side, clear of his fur",
			function()
				local middle = Vector3.new(10, 3, -4)
				local right = Vector3.new(1, 0, 0)
				local toCamera = Vector3.new(0, 0, -1)
				for step = 0, 20 do
					local at = DryStepRules.mouth(middle, 2, right, toCamera, step * 0.05, false)
					local off = at - middle
					expect(off.X).to.be.near(2 * DryStepRules.SIDE, 1e-9)
					expect(off.Z).to.be.near(-2 * DryStepRules.FRONT, 1e-9)
					expect(off.Y > 0).to.equal(true)
					-- outside the ball his longest side fits in, so it never sinks into him
					expect(off.Magnitude > 2).to.equal(true)
					-- and close enough to stay in the wash room's kept ring with him (WashScreenRules.KEEP is 4.5)
					expect(off.Magnitude < 4.5).to.equal(true)
				end
			end
		)
		it("a cat measured too small or not a number is held at the least half size", function()
			local right = Vector3.new(1, 0, 0)
			local toCamera = Vector3.new(0, 0, -1)
			local least =
				DryStepRules.mouth(Vector3.zero, DryStepRules.MIN_HALF, right, toCamera, 0, true)
			for _, half in { 0, -3, 0 / 0, math.huge } do
				local at = DryStepRules.mouth(Vector3.zero, half, right, toCamera, 0, true)
				expect((at - least).Magnitude).to.be.near(0, 1e-9)
			end
		end)
	end)
end
