--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GiftOnceRules = require(Shared:WaitForChild("GiftOnceRules")) :: any

	describe("GiftOnceRules (giftOnce, issue 4145)", function()
		it("the first crate line stays away for a crate a gift just gave", function()
			expect(GiftOnceRules.holds(true, 0)).to.equal(true)
			expect(GiftOnceRules.holds(true, GiftOnceRules.WAIT)).to.equal(true)
			expect(GiftOnceRules.holds(true, GiftOnceRules.NEAR)).to.equal(true)
		end)

		it("a crate from anywhere else still gets its line", function()
			expect(GiftOnceRules.holds(true, nil)).to.equal(false)
			expect(GiftOnceRules.holds(true, GiftOnceRules.NEAR + 1)).to.equal(false)
			expect(GiftOnceRules.holds(true, -1)).to.equal(false)
		end)

		it("the line waits less long than a gift's crate counts as near", function()
			expect(GiftOnceRules.WAIT < GiftOnceRules.NEAR).to.equal(true)
		end)

		it("with the switch off the line shows as before", function()
			expect(GiftOnceRules.holds(false, 0)).to.equal(false)
		end)
	end)
end
