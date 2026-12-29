--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local RecapHireRules = require(Shared:WaitForChild("RecapHireRules"))
	local RecapPickRules = require(Shared:WaitForChild("RecapPickRules"))

	local function on(_flag: string): boolean
		return true
	end
	local function off(flag: string): boolean
		return flag ~= RecapHireRules.FLAG
	end

	describe("RecapHireRules (recapHire, issue 5168)", function()
		it("shows Jo on the card while he can be hired", function()
			expect(RecapHireRules.wanted("hireJo", nil, false, on)).to.equal(true)
			expect(RecapHireRules.wanted("hireJo", false, false, on)).to.equal(true)
		end)

		it(
			"does not with too few coins, once he is hired, on another quest or with the switch off",
			function()
				expect(RecapHireRules.wanted("hireJo", nil, true, on)).to.equal(false)
				expect(RecapHireRules.wanted("hireJo", true, false, on)).to.equal(false)
				expect(RecapHireRules.wanted("wash1", nil, false, on)).to.equal(false)
				expect(RecapHireRules.wanted("shampooUse", nil, false, on)).to.equal(false)
				expect(RecapHireRules.wanted(nil, nil, false, on)).to.equal(false)
				expect(RecapHireRules.wanted("hireJo", nil, false, off)).to.equal(false)
			end
		)

		it("tells Jo from a waiting cat", function()
			expect(RecapHireRules.isJo(RecapHireRules.FACE)).to.equal(true)
			local cat: RecapPickRules.Face =
				{ place = 2, cat = "Jo", rarity = "Common", isNew = false }
			expect(RecapHireRules.isJo(cat)).to.equal(false)
		end)

		it("keeps the words where they fit, then the picture, then nothing", function()
			expect(RecapHireRules.inside(200, 170, 60)).to.equal(170)
			expect(RecapHireRules.inside(170, 170, 60)).to.equal(170)
			expect(RecapHireRules.inside(169, 170, 60)).to.equal(60)
			expect(RecapHireRules.inside(59, 170, 60)).to.equal(nil)
		end)
	end)
end
