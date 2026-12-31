--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BowEasyRules = require(Shared:WaitForChild("BowEasyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("BowEasyRules (bowEasy, issue 5397)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BowEasyRules.FLAG]).to.equal(true)
		end)

		it("hops twice, the second lower, then rests", function()
			local half = BowEasyRules.HOPS / 2
			expect(BowEasyRules.hop(half / 2, false)).to.be.near(1, 0.001)
			expect(BowEasyRules.hop(half * 1.5, false)).to.be.near(0.5, 0.001)
			expect(BowEasyRules.hop(BowEasyRules.HOPS + 0.1, false)).to.equal(0)
			expect(BowEasyRules.hop(BowEasyRules.PERIOD + half / 2, false)).to.be.near(1, 0.001)
		end)

		it("holds still for Reduced Motion and a bad time", function()
			expect(BowEasyRules.hop(0.17, true)).to.equal(0)
			expect(BowEasyRules.hop(0 / 0, false)).to.equal(0)
			expect(BowEasyRules.hop(math.huge, false)).to.equal(0)
		end)

		it("tells a tap from a drag", function()
			expect(BowEasyRules.tapped(0)).to.equal(true)
			expect(BowEasyRules.tapped(math.rad(5))).to.equal(false)
			expect(BowEasyRules.tapped(0 / 0)).to.equal(false)
		end)

		it("waits a second before a tap on the cat counts", function()
			expect(BowEasyRules.ready(0.9)).to.equal(false)
			expect(BowEasyRules.ready(1)).to.equal(true)
		end)
	end)
end
