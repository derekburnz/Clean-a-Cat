--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CounterRules = require(Shared:WaitForChild("CounterRules")) :: any
	local TakeSteadyRules = require(Shared:WaitForChild("TakeSteadyRules")) :: any

	describe("CounterRules.takeable (takeOnSit, issue 3217)", function()
		it("off is the settled rule", function()
			expect(CounterRules.takeable(112.4, 112)).to.equal(false)
			expect(CounterRules.takeable(112.4, 112, false)).to.equal(false)
			expect(CounterRules.takeable(112.4, 112.4, false)).to.equal(true)
			expect(CounterRules.takeable(nil, 0, false)).to.equal(true)
			expect(CounterRules.takeAt(112.4, false)).to.equal(112.4)
			expect(CounterRules.takeAt(nil, false)).to.equal(nil)
		end)

		it("on lets the player take the cat once it sits, before the crate has faded", function()
			local ready = 100 + CounterRules.SETTLE_SECONDS
			expect(CounterRules.takeable(ready, ready - CounterRules.TAKE_EARLY - 0.01, true)).to.equal(
				false
			)
			expect(CounterRules.takeable(ready, ready - CounterRules.TAKE_EARLY, true)).to.equal(
				true
			)
			expect(CounterRules.takeable(nil, 0, true)).to.equal(true)
			expect(CounterRules.takeable("soon", 0, true)).to.equal(true)
		end)

		it("never before the cat is out of its crate (1.85 s of the 2.4 with crateTrot)", function()
			expect(CounterRules.SETTLE_SECONDS - CounterRules.TAKE_EARLY >= 1.85).to.equal(true)
		end)

		it("the take's wait ends at the same moment the server allows it", function()
			local ready = 50
			local at = CounterRules.takeAt(ready, true)
			expect(at).to.equal(ready - CounterRules.TAKE_EARLY)
			local now = 49
			local left = TakeSteadyRules.settleWait(at, now)
			expect(math.abs(left - 0.5) < 1e-6).to.equal(true)
			expect(CounterRules.takeable(ready, now + left, true)).to.equal(true)
			expect(CounterRules.takeAt("soon", true)).to.equal("soon")
		end)
	end)
end
