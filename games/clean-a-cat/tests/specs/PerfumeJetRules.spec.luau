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
			expect(math.abs(Rules.speed(2) * Rules.reach(Rules.FLIGHT) - 2) < 1e-6).to.equal(true)
			expect(Rules.speed(0)).to.equal(Rules.LEAST)
			expect(Rules.speed(1000)).to.equal(Rules.MOST)
			expect(Rules.speed(0 / 0)).to.equal(Rules.LEAST)
		end)

		-- (issue 5355) on a phone it was some 10 px wide, gone under the circle and its word
		it(
			"is wide, in front of the cat, stays past the circle's pop and stops by the circle, on both tiers",
			function()
				local Client = game:GetService("StarterPlayer")
					:WaitForChild("StarterPlayerScripts")
					:WaitForChild("Client")
				local emitters = (
					require(Client:WaitForChild("Effects"):WaitForChild("Presets")) :: any
				).emitters
				for _, presets in emitters do
					local jet = presets.perfumeJet
					expect(jet.drag).to.equal(Rules.DRAG)
					expect(jet.size[#jet.size] >= 0.9).to.equal(true)
					expect(jet.zOffset >= 1).to.equal(true) -- the cat hid it before it reached most circles
					expect(jet.lifetime[1] > 0.22).to.equal(true) -- BeatCircles' SHRINK
					local past = Rules.reach(jet.lifetime[2]) / Rules.reach(Rules.FLIGHT)
					expect(past >= 1 and past < 1.35).to.equal(true)
				end
			end
		)
	end)
end
