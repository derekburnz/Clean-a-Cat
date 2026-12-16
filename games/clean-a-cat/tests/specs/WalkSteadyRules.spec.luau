--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local WalkSteadyRules = require(Shared:WaitForChild("WalkSteadyRules")) :: any
	local CarryRules = require(Shared:WaitForChild("CarryRules")) :: any
	local TakeSteadyRules = require(Shared:WaitForChild("TakeSteadyRules")) :: any

	describe("WalkSteadyRules (walkSteady, issue 3213)", function()
		it("off stops a walk as before: any move, a jump or a window", function()
			expect(WalkSteadyRules.stops(false, Vector3.zero, 0, false, true)).to.equal(false)
			expect(WalkSteadyRules.stops(false, Vector3.new(0.2, 0, 0), 0, false, true)).to.equal(
				true
			)
			expect(WalkSteadyRules.stops(false, Vector3.zero, 0, true, true)).to.equal(true)
			expect(WalkSteadyRules.stops(false, Vector3.zero, 0, false, false)).to.equal(true)
			expect(WalkSteadyRules.again(false, 10, 0.1, 0)).to.equal(false)
			expect(WalkSteadyRules.resend(false, 1, 1)).to.equal(1)
			expect(WalkSteadyRules.placeWait(false, 0.42)).to.equal(nil)
		end)

		it("a jump never ends the walk: touch auto jump is not the player's", function()
			expect(WalkSteadyRules.stops(true, Vector3.zero, 0, true, true)).to.equal(false)
		end)

		it("a brush of the stick does not end the walk, a real move does", function()
			local full = Vector3.new(0, 0, -1)
			expect(WalkSteadyRules.stops(true, full, 0.05, false, true)).to.equal(false)
			expect(WalkSteadyRules.stops(true, full, WalkSteadyRules.MOVE_SECONDS, false, true)).to.equal(
				true
			)
			-- a soft push counts once it is held
			local soft = Vector3.new(0.2, 0, 0)
			expect(WalkSteadyRules.stops(true, soft, 0.2, false, true)).to.equal(false)
			expect(WalkSteadyRules.stops(true, soft, WalkSteadyRules.SLOW_SECONDS, false, true)).to.equal(
				true
			)
			-- at rest nothing counts, however long
			expect(WalkSteadyRules.stops(true, Vector3.new(0.05, 0, 0), 9, false, true)).to.equal(
				false
			)
		end)

		it("a window still ends the walk", function()
			expect(WalkSteadyRules.stops(true, Vector3.zero, 0, false, false)).to.equal(true)
		end)

		it("counts the time off rest and clears it at rest", function()
			local held = WalkSteadyRules.held(Vector3.new(1, 0, 0), 0, 0.05)
			held = WalkSteadyRules.held(Vector3.new(1, 0, 0), held, 0.05)
			expect(math.abs(held - 0.1) < 1e-6).to.equal(true)
			expect(WalkSteadyRules.held(Vector3.zero, held, 0.05)).to.equal(0)
			expect(WalkSteadyRules.held(Vector3.new(CarryRules.MOVE_DEAD, 0, 0), held, 0.05)).to.equal(
				0
			)
			expect(WalkSteadyRules.held(Vector3.new(1, 0, 0), 0 / 0, 0.05)).to.equal(0.05)
		end)

		it("sends a lost leg again, but not one reached, blocked or tried too often", function()
			expect(WalkSteadyRules.again(true, 6, 0.4, 0)).to.equal(true)
			expect(WalkSteadyRules.again(true, WalkSteadyRules.NEAR, 0.4, 0)).to.equal(false)
			expect(WalkSteadyRules.again(true, 6, 8, 0)).to.equal(false)
			expect(WalkSteadyRules.again(true, 6, 0.4, WalkSteadyRules.RETRIES)).to.equal(false)
		end)

		it("asks the take a second time quickly, inside the server's burst of 2", function()
			expect(WalkSteadyRules.resend(true, 1, TakeSteadyRules.RESEND_SECONDS)).to.equal(
				WalkSteadyRules.QUICK_RESEND
			)
			expect(WalkSteadyRules.resend(true, 2, TakeSteadyRules.RESEND_SECONDS)).to.equal(
				TakeSteadyRules.RESEND_SECONDS
			)
			expect(WalkSteadyRules.resend(true, 1, 0.1)).to.equal(0.1)
			-- 1 ask a second with a burst of 2: asks at 0, QUICK_RESEND, then every RESEND_SECONDS never run dry
			local tokens, at = 2, 0
			for sent = 1, TakeSteadyRules.RESENDS + 1 do
				tokens -= 1
				expect(tokens >= 0).to.equal(true)
				local wait = WalkSteadyRules.resend(true, sent, TakeSteadyRules.RESEND_SECONDS)
				at += wait
				tokens = math.min(2, tokens + wait)
			end
			expect(at > 0).to.equal(true)
		end)

		it("asks the tub a little before the hop lands, never before it starts", function()
			expect(math.abs(WalkSteadyRules.placeWait(true, 0.42) - 0.22) < 1e-6).to.equal(true)
			expect(WalkSteadyRules.placeWait(true, 0.1)).to.equal(0)
		end)
	end)
end
