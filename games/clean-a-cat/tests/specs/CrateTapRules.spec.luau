--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateTapRules = require(Shared:WaitForChild("CrateTapRules")) :: any

	describe("CrateTapRules (crateOneTap, issue 4430)", function()
		it("takes the first tap and not the second before the answer", function()
			expect(CrateTapRules.may(nil, 10, false)).to.equal(true)
			expect(CrateTapRules.may(10, 10.15, false)).to.equal(false)
			expect(CrateTapRules.may(10, 11, false)).to.equal(false)
		end)

		it("takes no tap while a roll plays", function()
			expect(CrateTapRules.may(nil, 10, true)).to.equal(false)
		end)

		it("never stays stuck on an ask with no answer", function()
			expect(CrateTapRules.may(10, 10 + CrateTapRules.WAIT, false)).to.equal(true)
		end)

		it("lets decor crates open one after another, but not on a double tap", function()
			expect(CrateTapRules.may(10, 10.3, false, CrateTapRules.DECOR_GAP)).to.equal(false)
			expect(CrateTapRules.may(10, 10.7, false, CrateTapRules.DECOR_GAP)).to.equal(true)
		end)
	end)
end
