--!strict
-- PerfumeJetRules (switch perfumeJet, issue 5213): how long the bottle stays on a tapped circle, its kick, and how fast
-- the mist flies.
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Rules = require(ReplicatedStorage.Shared.PerfumeJetRules)
	local Beat = require(ReplicatedStorage.Shared.PerfumeBeatRules)

	describe("PerfumeJetRules (perfumeJet)", function()
		it(
			"holds the bottle on the tapped circle, and is off it before the next one's moment",
			function()
				expect(Rules.holds(0)).to.equal(true)
				expect(Rules.holds(Rules.HOLD)).to.equal(false)
				expect(Rules.holds(-0.1)).to.equal(false)
				expect(Rules.HOLD < Beat.GAP - Beat.GOOD).to.equal(true)
				-- the last circle's jet is seen before the step goes
				expect(Rules.HOLD <= Beat.QUICK_TAIL).to.equal(true)
			end
		)

		it("kicks back and comes home, and stands still with Reduced Motion", function()
			expect(Rules.kick(0, false)).to.equal(0)
			expect(math.abs(Rules.kick(Rules.KICK_UP, false) - Rules.KICK) < 1e-6).to.equal(true)
			expect(Rules.kick(Rules.HOLD - 0.001, false) < 0.01).to.equal(true)
			expect(Rules.kick(5, false)).to.equal(0)
			expect(Rules.kick(Rules.KICK_UP, true)).to.equal(0)
		end)

		it("flies fast enough to reach the circle in its time", function()
			expect(math.abs(Rules.speed(2) * Rules.FLIGHT - 2) < 1e-6).to.equal(true)
			expect(Rules.speed(0)).to.equal(Rules.LEAST)
			expect(Rules.speed(1000)).to.equal(Rules.MOST)
			expect(Rules.speed(0 / 0)).to.equal(Rules.LEAST)
		end)
	end)
end
