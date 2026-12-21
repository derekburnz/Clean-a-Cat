--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local DirtStepRules = require(Shared:WaitForChild("DirtStepRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("DirtStepRules (dirtSteps, issue 3804)", function()
		it("the switch is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[DirtStepRules.FLAG]).to.equal(true)
		end)
		it("with the switch off every wash dries and only a rare cat gets the perfume", function()
			for level = 1, 4 do
				expect(DirtStepRules.dries(level, false)).to.equal(true)
				expect(DirtStepRules.perfumes(level, false, false, false)).to.equal(false)
				expect(DirtStepRules.perfumes(level, true, false, false)).to.equal(true)
			end
		end)
		it("dries from level 2 and gives the perfume at level 4", function()
			expect(DirtStepRules.dries(1, true)).to.equal(false)
			expect(DirtStepRules.dries(2, true)).to.equal(true)
			expect(DirtStepRules.dries(3, true)).to.equal(true)
			expect(DirtStepRules.dries(4, true)).to.equal(true)
			expect(DirtStepRules.perfumes(1, false, false, true)).to.equal(false)
			expect(DirtStepRules.perfumes(3, false, false, true)).to.equal(false)
			expect(DirtStepRules.perfumes(4, false, false, true)).to.equal(true)
		end)
		it("a rare cat keeps its perfume and the kitten never gets one for dirt", function()
			expect(DirtStepRules.perfumes(1, true, false, true)).to.equal(true)
			expect(DirtStepRules.perfumes(4, false, true, true)).to.equal(false)
		end)
		it("a cat with no level, or a bad one, keeps today's steps", function()
			expect(DirtStepRules.dries(nil, true)).to.equal(true)
			expect(DirtStepRules.perfumes(nil, false, false, true)).to.equal(false)
			for _, bad in { 0, 5, 2.5, 0 / 0, "3" } :: { any } do
				expect(DirtStepRules.dries(bad, true)).to.equal(true)
				expect(DirtStepRules.perfumes(bad, false, false, true)).to.equal(false)
			end
		end)
	end)
end
