--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("FoamStick (foamStick, issue 1245)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, "foamStick")).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT.foamStick).to.equal(true)
		end)
	end)
end
