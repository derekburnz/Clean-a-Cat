--!strict
return function()
	local AdventBoardRules = require(game:GetService("ReplicatedStorage").Shared.AdventBoardRules)
	local TownPropRules = require(game:GetService("ReplicatedStorage").Shared.TownPropRules)

	describe("AdventBoardRules (advent board, issue 2376)", function()
		it("is the Advent station of the town's props", function()
			local found = false
			for _, prop in TownPropRules.PROPS do
				if prop.station == AdventBoardRules.STATION then
					found = true
				end
			end
			expect(found).to.equal(true)
		end)

		it("turns only the player's opened doors, by the board's angle", function()
			expect(AdventBoardRules.angle(12, { 12, 13 }, -100)).to.equal(-100)
			expect(AdventBoardRules.angle(14, { 12, 13 }, -100)).to.equal(0)
			expect(AdventBoardRules.angle(12, { 12 }, nil)).to.equal(AdventBoardRules.DEFAULT_ANGLE)
			expect(AdventBoardRules.angle(12, { 12 }, 9000)).to.equal(
				AdventBoardRules.DEFAULT_ANGLE
			)
		end)

		it("hangs the red ! only while the calendar runs and today's door waits", function()
			expect(AdventBoardRules.bang(true, 15)).to.equal(true)
			expect(AdventBoardRules.bang(true, nil)).to.equal(false)
			expect(AdventBoardRules.bang(false, 15)).to.equal(false)
		end)
	end)
end
