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
		describe("only the player dries him (dryOwn, issue 4284)", function()
			-- plays the step at 60 frames a second as ScrubController's Heartbeat does; `press(t)` is the finger
			local function play(
				own: boolean,
				slow: boolean,
				seconds: number,
				press: (number) -> boolean
			): number
				local blown = 0
				local since: number? = 0
				for frame = 1, seconds * 60 do
					local t = frame / 60
					local pressed = press(t)
					local waited = if since then t - since else nil
					if DryStepRules.blowing(pressed, waited, slow, own) then
						since = if pressed then t else nil
						blown = DryStepRules.blowFor(blown, 1 / 60, slow)
					end
				end
				return blown
			end
			local function never(): boolean
				return false
			end
			it("the switch is off by default", function()
				expect(LiveFlags.OFF_BY_DEFAULT[DryStepRules.OWN_FLAG]).to.equal(true)
			end)
			it("with the switch off the wait finished the dry by itself (the report)", function()
				for _, slow in { false, true } do
					expect(DryStepRules.doneFor(play(false, slow, 20, never), slow)).to.equal(true)
				end
			end)
			it("with the switch on a long wait never moves the bar", function()
				for _, slow in { false, true } do
					expect(play(true, slow, 300, never)).to.equal(0)
				end
			end)
			it("a dry let go halfway stays there until the next press", function()
				local function firstSecond(t: number): boolean
					return t <= 1
				end
				expect(play(true, true, 120, firstSecond)).to.be.near(1, 0.02)
				expect(DryStepRules.doneFor(play(false, true, 120, firstSecond), true)).to.equal(
					true
				)
			end)
			it("a held press still dries him in the same time", function()
				local function held(): boolean
					return true
				end
				for _, slow in { false, true } do
					local hold = DryStepRules.holdSeconds(slow)
					expect(DryStepRules.doneFor(play(true, slow, hold + 0.1, held), slow)).to.equal(
						true
					)
					expect(DryStepRules.doneFor(play(true, slow, hold - 0.1, held), slow)).to.equal(
						false
					)
				end
			end)
			it("switched on while the help runs, the help stops", function()
				expect(DryStepRules.blowing(false, nil, true, false)).to.equal(true)
				expect(DryStepRules.blowing(false, nil, true, true)).to.equal(false)
			end)
		end)
		describe("drySlow (issue 3495)", function()
			it("the switch is off by default", function()
				expect(LiveFlags.OFF_BY_DEFAULT[DryStepRules.SLOW_FLAG]).to.equal(true)
			end)
			it("holds longer and waits longer before helping, but never drags", function()
				expect(DryStepRules.holdSeconds(false)).to.equal(DryStepRules.HOLD_SECONDS)
				expect(DryStepRules.holdSeconds(true) > DryStepRules.HOLD_SECONDS * 2).to.equal(
					true
				)
				expect(DryStepRules.holdSeconds(true) <= 5).to.equal(true)
				expect(DryStepRules.helpAfter(false)).to.equal(DryStepRules.HELP_AFTER)
				expect(DryStepRules.helpAfter(true) > DryStepRules.HELP_AFTER).to.equal(true)
				expect(DryStepRules.helpsFor(DryStepRules.SLOW_HELP_AFTER - 0.01, true)).to.equal(
					false
				)
				expect(DryStepRules.helpsFor(DryStepRules.SLOW_HELP_AFTER, true)).to.equal(true)
				expect(DryStepRules.helpsFor(0 / 0, true)).to.equal(false)
			end)
			it("fills over the slow hold and is done only at its end", function()
				local blown = 0
				local frames = 0
				while not DryStepRules.doneFor(blown, true) and frames < 1000 do
					blown = DryStepRules.blowFor(blown, 1 / 60, true)
					frames += 1
				end
				expect(frames / 60).to.be.near(DryStepRules.SLOW_HOLD_SECONDS, 0.05)
				expect(DryStepRules.fillFor(DryStepRules.SLOW_HOLD_SECONDS / 2, true)).to.be.near(
					0.5,
					1e-9
				)
				expect(DryStepRules.blowFor(DryStepRules.SLOW_HOLD_SECONDS, 1, true)).to.equal(
					DryStepRules.SLOW_HOLD_SECONDS
				)
				expect(DryStepRules.blowFor(1, 5, true)).to.be.near(1.1, 1e-9)
				expect(DryStepRules.doneFor(DryStepRules.HOLD_SECONDS, false)).to.equal(true)
				expect(DryStepRules.doneFor(DryStepRules.HOLD_SECONDS, true)).to.equal(false)
			end)
			it(
				"dries in 3.5, 2.5 and 1.6 s at levels 1, 2 and 3 (dryerLevels, issue 4729)",
				function()
					local ToolRules = require(Shared:WaitForChild("ToolRules")) :: any
					local WashTimingRules = require(Shared:WaitForChild("WashTimingRules")) :: any
					local function seconds(owned: { string }, frame: number, on: boolean): number
						local times = ToolRules.times("dryTimes", function(id: string): boolean
							return table.find(owned, id) ~= nil
						end, function(flag: string): boolean
							return flag ~= ToolRules.DRYER_FLAG or on
						end)
						local blown, frames = 0, 0
						while not DryStepRules.doneFor(blown, true) and frames < 1000 do
							blown = DryStepRules.blowFor(blown, frame, true, times)
							frames += 1
						end
						return frames * frame
					end
					-- the same on a fast phone and on a slow one
					for _, frame in { 1 / 60, 1 / 15 } do
						expect(seconds({}, frame, true)).to.be.near(3.5, frame + 1e-6)
						expect(seconds({ "DryerL2" }, frame, true)).to.be.near(2.5, frame + 1e-6)
						expect(seconds({ "DryerL2", "DryerL3" }, frame, true)).to.be.near(
							1.6,
							frame + 1e-6
						)
						expect(seconds({ "DryerL2", "DryerL3" }, frame, false)).to.be.near(
							3.5,
							frame + 1e-6
						)
					end
					-- the server's least time a step still takes the quickest dry as a hand wash
					expect(seconds({ "DryerL3" }, 1 / 60, true) > WashTimingRules.STEP_FLOOR).to.equal(
						true
					)
					expect(DryStepRules.blowFor(0, 0.1, true, 0 / 0)).to.be.near(0.1, 1e-9)
				end
			)
			it("the brush leaves the coat damp and the dryer dries it as the bar fills", function()
				expect(DryStepRules.brushWet(0, 6, true)).to.be.near(1, 1e-9)
				expect(DryStepRules.brushWet(6, 6, true)).to.be.near(DryStepRules.DAMP, 1e-9)
				expect(DryStepRules.brushWet(6, 6, false)).to.be.near(0, 1e-9)
				expect(DryStepRules.brushWet(3, 6, false)).to.be.near(0.5, 1e-9)
				expect(DryStepRules.brushWet(1, 0, false)).to.be.near(0, 1e-9)
				expect(DryStepRules.dryWet(0)).to.be.near(DryStepRules.DAMP, 1e-9)
				expect(DryStepRules.dryWet(DryStepRules.SLOW_HOLD_SECONDS)).to.be.near(0, 1e-9)
				local last = DryStepRules.dryWet(0)
				for step = 1, 10 do
					local now = DryStepRules.dryWet(step * DryStepRules.SLOW_HOLD_SECONDS / 10)
					expect(now < last).to.equal(true)
					last = now
				end
			end)
			it("puffs once each PUFF_EVERY seconds blown", function()
				local puffs = 0
				local blown = 0
				while blown < DryStepRules.SLOW_HOLD_SECONDS do
					local had = blown
					blown = DryStepRules.blowFor(blown, 1 / 60, true)
					if DryStepRules.puffDue(had, blown) then
						puffs += 1
					end
				end
				expect(puffs).to.equal(
					math.floor(DryStepRules.SLOW_HOLD_SECONDS / DryStepRules.PUFF_EVERY)
				)
			end)
			it("the hand wobbles a little and holds still for Reduced Motion", function()
				local side, up = DryStepRules.wobble(0.1, true)
				expect(side).to.equal(0)
				expect(up).to.equal(0)
				for step = 0, 20 do
					local x, y = DryStepRules.wobble(step * 0.05, false)
					expect(math.sqrt(x * x + y * y)).to.be.near(DryStepRules.WOBBLE, 1e-9)
				end
			end)
		end)
	end)
end
