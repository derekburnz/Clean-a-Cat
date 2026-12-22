--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local TierClearRules = require(Shared:WaitForChild("TierClearRules")) :: any

	describe("TierClearRules (issue 3358)", function()
		it("says Level for a tier", function()
			expect(TierClearRules.level("Spa Tier 2")).to.equal("Spa Level 2")
			expect(TierClearRules.level("Tier 2 to 3 · 150 coins")).to.equal(
				"Level 2 to 3 · 150 coins"
			)
			expect(TierClearRules.level("Frontier 2")).to.equal("Frontier 2")
		end)
		it("names the step from the level the player has (issue 3890)", function()
			expect(TierClearRules.step("Spa Level 2")).to.equal("Spa Level 1 → 2")
			expect(TierClearRules.step("Spa Tier 3")).to.equal("Spa Tier 2 → 3")
			expect(TierClearRules.step("Garden")).to.equal("Garden")
		end)
		it("counts and names the next piece", function()
			expect(TierClearRules.count(1, 3)).to.equal("1/3 built")
			local pieces =
				{ { done = true, name = "Second Tub" }, { done = false, name = "Wood Counter" } }
			expect(TierClearRules.nextLine(pieces)).to.equal("Next: Wood Counter")
			expect(TierClearRules.nextLine({ { done = true } })).to.equal(nil)
			expect(TierClearRules.nextLine(nil)).to.equal(nil)
		end)
	end)
end
