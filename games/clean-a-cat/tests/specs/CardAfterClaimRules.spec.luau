--!strict
-- CardAfterClaimRules (issue 4483, switch cardAfterClaim): Suds's guide cards wait for the first quest's Claim.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("CardAfterClaimRules"))
	local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
	local GuideRules = require(Shared:WaitForChild("GuideRules"))

	local FIRST = GuideRules.PATH_BASE + 1

	local function flags(off: string?): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off
		end
	end

	describe("CardAfterClaimRules.waits", function()
		it("holds a guide card while the first quest shows its Claim", function()
			expect(Rules.waits("build", FIRST, true, flags())).to.equal(true)
			expect(Rules.waits("special", FIRST, true, flags())).to.equal(true)
		end)
		it("lets it go once Claim is tapped", function()
			expect(Rules.waits("build", FIRST, false, flags())).to.equal(false)
			expect(Rules.waits("build", FIRST + 1, false, flags())).to.equal(false)
		end)
		it("holds nothing for a later quest's Claim or before the save loads", function()
			expect(Rules.waits("build", FIRST + 1, true, flags())).to.equal(false)
			expect(Rules.waits("build", nil, true, flags())).to.equal(false)
		end)
		it("never holds the opening's own cards", function()
			for id in BubbleRules.OPENING do
				expect(Rules.waits(id, FIRST, true, flags())).to.equal(false)
			end
		end)
		it("does nothing with the switch or calmCards off", function()
			expect(Rules.waits("build", FIRST, true, flags(Rules.FLAG))).to.equal(false)
			expect(Rules.waits("build", FIRST, true, flags("calmCards"))).to.equal(false)
		end)
	end)
end
