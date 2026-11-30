--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuyGuardRules = require(Shared:WaitForChild("BuyGuardRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("BuyGuardRules (issue 1234)", function()
		it("takes the first tap, ignores a double tap, takes a later one", function()
			expect(BuyGuardRules.allow(nil, 10)).to.equal(true)
			expect(BuyGuardRules.allow(10, 10.04)).to.equal(false)
			expect(BuyGuardRules.allow(10, 10 + BuyGuardRules.GUARD)).to.equal(true)
		end)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BuyGuardRules.FLAG]).to.equal(true)
		end)
	end)
end
