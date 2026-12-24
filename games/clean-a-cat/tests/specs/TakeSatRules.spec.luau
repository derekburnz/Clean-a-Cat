--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local TakeSatRules = require(Shared:WaitForChild("TakeSatRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("TakeSatRules (issue 4277)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TakeSatRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TakeSatRules.FLAG]).to.equal(true)
		end)

		it("does not point at a cat in its crate (Derek 2026-12-24)", function()
			-- the customer still walks in: the cat is ready at 110, and it is 100
			expect(TakeSatRules.points(false, false, 110, 100)).to.equal(true) -- off: the bug
			expect(TakeSatRules.points(true, false, 110, 100)).to.equal(false)
			-- the server's time has come but this device still shows the crate
			expect(TakeSatRules.points(true, false, 110, 111)).to.equal(false)
		end)

		it("points once the cat is out on the counter", function()
			expect(TakeSatRules.points(true, true, 110, 109.5)).to.equal(true)
			expect(TakeSatRules.points(true, false, nil, 100)).to.equal(true) -- no crate plays
		end)

		it("never leaves the player with no guide for good", function()
			local latest = TakeSatRules.LATEST
			expect(TakeSatRules.points(true, false, 110, 110 + latest)).to.equal(true)
			expect(TakeSatRules.pointsAtNone(true, true, latest)).to.equal(true)
		end)

		it("waits for the cat with none drawn on the counter yet", function()
			expect(TakeSatRules.pointsAtNone(false, true, 0)).to.equal(true)
			expect(TakeSatRules.pointsAtNone(true, true, 0)).to.equal(false)
			expect(TakeSatRules.pointsAtNone(true, false, 0)).to.equal(true) -- a spa with no counter
		end)
	end)
end
