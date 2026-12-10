--!strict
return function()
	local MoreBelowRules = require(game:GetService("ReplicatedStorage").Shared.MoreBelowRules)

	describe("MoreBelowRules.more", function()
		it("shows while the list goes on past what shows", function()
			expect(MoreBelowRules.more(400, 150, 0, 1)).to.equal(true)
			expect(MoreBelowRules.more(400, 150, 200, 1)).to.equal(true)
		end)

		it("hides at the end and within the slack of it", function()
			expect(MoreBelowRules.more(400, 150, 250, 1)).to.equal(false)
			expect(MoreBelowRules.more(400, 150, 247, 1)).to.equal(false)
		end)

		it("hides when everything fits or nothing is laid out yet", function()
			expect(MoreBelowRules.more(150, 150, 0, 1)).to.equal(false)
			expect(MoreBelowRules.more(0, 0, 0, 1)).to.equal(false)
		end)

		it("scales the canvas position by the window's UIScale", function()
			-- 0.75 on-screen px per unscaled px: a position of 300 is 225 on screen, the end of a 375 canvas in 150
			expect(MoreBelowRules.more(375, 150, 300, 0.75)).to.equal(false)
			expect(MoreBelowRules.more(375, 150, 200, 0.75)).to.equal(true)
		end)
	end)
end
