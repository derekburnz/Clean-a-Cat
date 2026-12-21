--!strict
return function()
	local BarRoundRules = require(game:GetService("ReplicatedStorage").Shared.BarRoundRules)

	describe("BarRoundRules (barRound)", function()
		it("keeps the old scale fill with the switch off", function()
			local size, shown = BarRoundRules.size(0.1, 14, false)
			expect(size).to.equal(UDim2.fromScale(0.1, 1))
			expect(shown).to.equal(true)
		end)

		it("is never narrower than the bar is tall once started", function()
			local size, shown = BarRoundRules.size(0.1, 14, true)
			expect(shown).to.equal(true)
			-- on a 100 px bar: 0.1 x 100 + 0.9 x 14 = 22.6, at least the 14 px circle
			expect(size.X.Scale * 100 + size.X.Offset >= 14).to.equal(true)
			local tiny = BarRoundRules.size(0.001, 14, true)
			expect(tiny.X.Scale * 100 + tiny.X.Offset >= 14).to.equal(true)
		end)

		it("fills the whole bar at 100% and hides at 0", function()
			local full = BarRoundRules.size(1, 14, true)
			expect(full.X.Scale).to.equal(1)
			expect(full.X.Offset).to.equal(0)
			local _, shown = BarRoundRules.size(0, 14, true)
			expect(shown).to.equal(false)
			local _, nan = BarRoundRules.size(0 / 0, 14, true)
			expect(nan).to.equal(false)
		end)
	end)
end
