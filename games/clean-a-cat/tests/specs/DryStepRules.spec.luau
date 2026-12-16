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

		describe("the player's own dry (dryHold, issue 3327)", function()
			it("ships behind its own switch, off by default, and needs the hand dryer", function()
				expect(LiveFlags.OFF_BY_DEFAULT[DryStepRules.HOLD_FLAG]).to.equal(true)
				expect(DryStepRules.held(true, true)).to.equal(true)
				expect(DryStepRules.held(false, true)).to.equal(false)
				expect(DryStepRules.held(true, false)).to.equal(false)
			end)
			it("fills in HOLD_SECONDS of blowing, never back and never past full", function()
				local blown = 0
				local frames = 0
				while not DryStepRules.done(blown) do
					local after = DryStepRules.blow(blown, 1 / 60)
					expect(after >= blown).to.equal(true)
					blown = after
					frames += 1
					expect(frames < 1000).to.equal(true)
				end
				expect(frames / 60).to.be.near(DryStepRules.HOLD_SECONDS, 0.05)
				expect(DryStepRules.fill(blown)).to.be.near(1, 1e-6)
				expect(DryStepRules.blow(blown, 1)).to.equal(DryStepRules.HOLD_SECONDS)
				expect(DryStepRules.fill(0)).to.equal(0)
			end)
			it("a frozen frame or a bad number never finishes the dry", function()
				expect(DryStepRules.blow(0, 5)).to.be.near(0.1, 1e-9)
				expect(DryStepRules.blow(0.5, 0 / 0)).to.equal(0.5)
				expect(DryStepRules.blow(0.5, -1)).to.equal(0.5)
				expect(DryStepRules.blow(0 / 0, 0.05)).to.be.near(0.05, 1e-9)
				expect(DryStepRules.done(0 / 0)).to.equal(false)
			end)
			it("a short sensible hold: between one and two seconds", function()
				expect(DryStepRules.HOLD_SECONDS >= 1).to.equal(true)
				expect(DryStepRules.HOLD_SECONDS <= 2).to.equal(true)
			end)
			it("blows on the cat or close beside him, not across the screen", function()
				expect(DryStepRules.blows(true, 99, 3)).to.equal(true)
				expect(DryStepRules.blows(false, 3 * DryStepRules.NEAR - 0.01, 3)).to.equal(true)
				expect(DryStepRules.blows(false, 3 * DryStepRules.NEAR + 0.01, 3)).to.equal(false)
				expect(DryStepRules.blows(false, 0 / 0, 3)).to.equal(false)
				expect(DryStepRules.blows(false, 1, 0)).to.equal(false)
			end)
			it(
				"never leaves a wash waiting: the dryer helps after HELP_AFTER with no press",
				function()
					expect(DryStepRules.helps(DryStepRules.HELP_AFTER - 0.01)).to.equal(false)
					expect(DryStepRules.helps(DryStepRules.HELP_AFTER)).to.equal(true)
					expect(DryStepRules.helps(0 / 0)).to.equal(false)
					expect(DryStepRules.HELP_AFTER <= 4).to.equal(true)
				end
			)
			it("holds the blowing nozzle beside the press, on the camera's side", function()
				local spot = Vector3.new(2, 3, 4)
				local at = DryStepRules.blowMouth(spot, 2, Vector3.xAxis, -Vector3.zAxis)
				expect(at.X > spot.X).to.equal(true)
				expect(at.Y > spot.Y).to.equal(true)
				expect(at.Z < spot.Z).to.equal(true)
				expect((at - spot).Magnitude > 1).to.equal(true)
			end)
		end)
	end)
end
