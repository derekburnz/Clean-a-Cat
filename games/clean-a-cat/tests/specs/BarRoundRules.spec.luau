--!strict
return function()
	local BarRoundRules = require(game:GetService("ReplicatedStorage").Shared.BarRoundRules)

	describe("BarRoundRules (barRound)", function()
		it("keeps the old fill with the switch off", function()
			local width, shown = BarRoundRules.width(0.1, 0.14, false)
			expect(width).to.equal(0.1)
			expect(shown).to.equal(true)
		end)

		it("is never narrower than the bar is tall once started", function()
			-- a 100 x 14 bar: one step of ten is 0.14 + 0.1 x 0.86 = 0.226, never under the 0.14 circle
			local width, shown = BarRoundRules.width(0.1, 0.14, true)
			expect(shown).to.equal(true)
			expect(math.abs(width - 0.226) < 1e-9).to.equal(true)
			expect(BarRoundRules.width(0.001, 0.14, true) >= 0.14).to.equal(true)
		end)

		it("fills the whole bar at 100% and hides at 0 or a broken share", function()
			expect(BarRoundRules.width(1, 0.14, true)).to.equal(1)
			local _, zero = BarRoundRules.width(0, 0.14, true)
			expect(zero).to.equal(false)
			local _, nan = BarRoundRules.width(0 / 0, 0.14, true)
			expect(nan).to.equal(false)
			expect(BarRoundRules.width(0.5, 0 / 0, true)).to.equal(0.5)
		end)
	end)
end
