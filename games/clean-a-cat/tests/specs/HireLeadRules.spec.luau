--!strict
return function()
	local HireLeadRules = require(game:GetService("ReplicatedStorage").Shared.HireLeadRules)

	local function on(_flag: string): boolean
		return true
	end
	local function off(flag: string): boolean
		return flag ~= HireLeadRules.FLAG
	end

	describe("HireLeadRules (hireLead, issue 3798)", function()
		it("leads on the hire steps", function()
			expect(HireLeadRules.leads("hireJo", false, on)).to.equal(true)
			expect(HireLeadRules.leads("hireSam", nil, on)).to.equal(true)
		end)

		it("does not lead on other steps, while Claim waits, or with the switch off", function()
			expect(HireLeadRules.leads("joLevel2", false, on)).to.equal(false)
			expect(HireLeadRules.leads("wash3", false, on)).to.equal(false)
			expect(HireLeadRules.leads(nil, false, on)).to.equal(false)
			expect(HireLeadRules.leads("hireJo", true, on)).to.equal(false)
			expect(HireLeadRules.leads("hireJo", false, off)).to.equal(false)
		end)
	end)
end
