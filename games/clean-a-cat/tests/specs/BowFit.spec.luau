--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("BowFit (bowAtRest, issue 1605)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, "bowAtRest")).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT.bowAtRest).to.equal(true)
		end)

		it("leans on catRest, which is a switch too", function()
			expect(table.find(LiveFlags.KEYS, "catRest")).to.be.ok()
		end)
	end)
end
