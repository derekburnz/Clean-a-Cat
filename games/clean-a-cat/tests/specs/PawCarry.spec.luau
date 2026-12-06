--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("pawCarry (issue 1719)", function()
		it("ships behind a switch that starts off, as every first-session change does", function()
			expect(table.find(LiveFlags.KEYS, "pawCarry")).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT.pawCarry).to.equal(true)
		end)
	end)
end
