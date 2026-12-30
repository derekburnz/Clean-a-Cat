--!strict
return function()
	local MoreBelowRules = require(game:GetService("ReplicatedStorage").Shared.MoreBelowRules)

	describe("MoreBelowRules.more", function()
		it("shows while the list goes on past what shows", function()
			expect(MoreBelowRules.more(150, 250)).to.equal(true)
			expect(MoreBelowRules.more(150, 50)).to.equal(true)
		end)

		it("hides at the end and within the slack of it", function()
			expect(MoreBelowRules.more(150, 0)).to.equal(false)
			expect(MoreBelowRules.more(150, 3)).to.equal(false)
		end)

		it("hides when everything fits or nothing is laid out yet", function()
			expect(MoreBelowRules.more(150, -40)).to.equal(false)
			expect(MoreBelowRules.more(150, -math.huge)).to.equal(false)
			expect(MoreBelowRules.more(0, 80)).to.equal(false)
		end)
	end)
end
