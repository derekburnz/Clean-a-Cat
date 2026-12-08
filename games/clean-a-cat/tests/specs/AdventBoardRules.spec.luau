--!strict
return function()
	local AdventBoardRules = require(game:GetService("ReplicatedStorage").Shared.AdventBoardRules)
	local TownPropRules = require(game:GetService("ReplicatedStorage").Shared.TownPropRules)

	local R = AdventBoardRules.RADIUS
	local LEAVE = R + AdventBoardRules.LEAVE_EXTRA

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

		it("opens on a step into the ring, only when free", function()
			local step = AdventBoardRules.step(R - 1, false, true)
			expect(step.inside).to.equal(true)
			expect(step.open).to.equal(true)
			local busy = AdventBoardRules.step(R - 1, false, false)
			expect(busy.inside).to.equal(true)
			expect(busy.open).to.equal(false)
		end)

		it(
			"never opens again while the player stays inside, so a card closed by hand stays shut",
			function()
				local stay = AdventBoardRules.step(R - 1, true, true)
				expect(stay.inside).to.equal(true)
				expect(stay.open).to.equal(false)
				expect(stay.close).to.equal(false)
			end
		)

		it("closes only past the leave edge, so the edge never flickers", function()
			local edge = AdventBoardRules.step(R + 1, true, true)
			expect(edge.inside).to.equal(true)
			expect(edge.close).to.equal(false)
			local out = AdventBoardRules.step(LEAVE + 0.1, true, true)
			expect(out.inside).to.equal(false)
			expect(out.close).to.equal(true)
			-- coming back, the edge band does not count until the ring itself
			expect(AdventBoardRules.step(R + 1, false, true).open).to.equal(false)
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
