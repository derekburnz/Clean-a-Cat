--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LegendPillRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LegendPillRules")) :: any

return function()
	describe("LegendPillRules (issue 3513)", function()
		it("is behind its own switch", function()
			expect(LegendPillRules.FLAG).to.equal("legendPolish")
		end)

		it("leaves room for the red mark beside the name", function()
			expect(LegendPillRules.nameRoom(140, false)).to.equal(119)
			expect(LegendPillRules.nameRoom(140, true) < 119).to.equal(true)
			expect(LegendPillRules.nameRoom(10, true)).to.equal(0)
		end)

		it("keeps every part inside the pill, the count right of the bar", function()
			for _, width in { 104, 116, 132, 142 } do
				local l = LegendPillRules.layout(width, 48, 44)
				expect(l.count.x + l.count.w <= width).to.equal(true)
				expect(l.name.y >= 0 and l.count.y + l.count.h <= 48).to.equal(true)
				if l.bar.w > 0 then
					expect(l.bar.x + l.bar.w + LegendPillRules.BAR_GAP <= l.count.x).to.equal(true)
					expect(l.bar.w >= LegendPillRules.BAR_LEAST).to.equal(true)
				end
			end
		end)

		it("drops the bar where a pill is too narrow for one", function()
			expect(LegendPillRules.layout(70, 48, 44).bar.w).to.equal(0)
			expect(LegendPillRules.layout(142, 48, 44).bar.w > 0).to.equal(true)
		end)

		it("fills the bar to the share found, a sliver for one cat", function()
			expect(LegendPillRules.fillShare(0)).to.equal(0)
			expect(LegendPillRules.fillShare(0.01)).to.equal(0.08)
			expect(LegendPillRules.fillShare(0.5)).to.equal(0.5)
			expect(LegendPillRules.fillShare(2)).to.equal(1)
		end)
	end)
end
