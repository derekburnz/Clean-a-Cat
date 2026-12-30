--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CalmTipsRules = require(Shared:WaitForChild("CalmTipsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("CalmTipsRules (calmTips, issue 5341)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CalmTipsRules.FLAG]).to.equal(true)
		end)

		it("shows the tip from 5 seconds with no progress", function()
			expect(CalmTipsRules.due(4.9)).to.equal(false)
			expect(CalmTipsRules.due(5)).to.equal(true)
			expect(CalmTipsRules.due(0 / 0)).to.equal(false)
		end)

		it("counts only a bar that rose as progress", function()
			expect(CalmTipsRules.gainAt(10, 0.2, 0.3, 14)).to.equal(14)
			expect(CalmTipsRules.gainAt(10, 0.3, 0.3, 14)).to.equal(10)
			expect(CalmTipsRules.gainAt(10, 0.3, 0.1, 14)).to.equal(10)
		end)
	end)
end
