--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RinseRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RinseRules"))

return function()
	describe("RinseRules", function()
		it("wets the aim most and nothing past the reach", function()
			expect(RinseRules.weight(0, 2)).to.equal(1)
			expect(RinseRules.weight(1, 2) < 1).to.equal(true)
			expect(RinseRules.weight(1, 2) > RinseRules.weight(1.5, 2)).to.equal(true)
			expect(math.abs(RinseRules.weight(2, 2) - RinseRules.EDGE) < 1e-9).to.equal(true)
			expect(RinseRules.weight(2.01, 2)).to.equal(0)
			expect(RinseRules.weight(1, 0)).to.equal(0)
			expect(RinseRules.weight(0 / 0, 2)).to.equal(0)
		end)
		it("shares one spray's water, the nearest getting most", function()
			local s = RinseRules.shares({ 0.2, 1.5, 5 }, 2)
			expect(math.abs(s[1] + s[2] + s[3] - 1) < 1e-9).to.equal(true)
			expect(s[1] > s[2]).to.equal(true)
			expect(s[3]).to.equal(0)
			local none = RinseRules.shares({ 5, 6 }, 2)
			expect(none[1]).to.equal(0)
			expect(none[2]).to.equal(0)
		end)
		it("pops the leftover foam outward from the aim, one at a time", function()
			local o = RinseRules.order({ 3, 1, 2, 1 })
			expect(o[1]).to.equal(2)
			expect(o[2]).to.equal(4)
			expect(o[3]).to.equal(3)
			expect(o[4]).to.equal(1)
			expect(RinseRules.delay(1)).to.equal(0)
			expect(RinseRules.delay(3) > RinseRules.delay(2)).to.equal(true)
			expect(RinseRules.delay(14) < 1).to.equal(true)
		end)
		-- a puff the aim can never get near left the rinse bar stuck one puff short of full (92% on a special
		-- visitor, Sync-Agent 2026-12-07)
		it("reaches the nearest foam when not one puff is in reach", function()
			expect(RinseRules.reachFor(2, { 0.5, 3 })).to.equal(2)
			expect(RinseRules.reachFor(2, { 4, 3 })).to.equal(3)
			expect(RinseRules.reachFor(2, {})).to.equal(2)
			expect(RinseRules.reachFor(2, { 2 })).to.equal(2)
			expect(RinseRules.reachFor(0 / 0, { 3 })).to.equal(0)
			expect(RinseRules.reachFor(-1, { 3 })).to.equal(0)
			expect(RinseRules.reachFor(2, { 0 / 0, 5 })).to.equal(5)
		end)
		-- (rinseNow, issue 3305) a playtester on live: "Shower doesnt work right away"
		describe("rinseNow", function()
			-- seven puffs in the foamTidy reach (sponge 1.4 x 1.6), the water held on one spot at 60 frames a second:
			-- the seconds until the first puff pops, which is when the foam coat and the old bar first move
			local DISTS = { 0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.1 }
			local REACH = 1.4 * RinseRules.TIDY_REACH
			local function firstPop(on: boolean): number
				local shares = RinseRules.shares(DISTS, REACH)
				if on then
					shares = RinseRules.focus(shares)
				end
				local need = RinseRules.need(on, 0, RinseRules.TIDY_SOAK)
				local wet, t, first = 0, 0, true
				while wet < need and t < 10 do
					wet += RinseRules.firstSpray(on, first, if first then 0 else 1 / 60) * shares[1]
					first = false
					t += 1 / 60
				end
				return t
			end
			it("shows the fault with the switch off: over a second before any foam goes", function()
				expect(firstPop(false) > 1.2).to.equal(true)
			end)
			it("pops the first foam within a fifth of a second", function()
				expect(firstPop(true) <= 0.2).to.equal(true)
			end)
			it("gives the nearest puff most of the water and keeps the total", function()
				local shares = RinseRules.shares(DISTS, REACH)
				local focused = RinseRules.focus(shares)
				local sum = 0
				for _, share in focused do
					sum += share
				end
				expect(math.abs(sum - 1) < 1e-9).to.equal(true)
				expect(math.abs(focused[1] - RinseRules.FOCUS) < 1e-9).to.equal(true)
				expect(focused[2] > focused[3]).to.equal(true)
				expect(shares[1] < 0.25).to.equal(true) -- unchanged input
			end)
			it(
				"leaves alone shares already focused, one puff, none in reach and bad numbers",
				function()
					local one = RinseRules.focus({ 1 })
					expect(one[1]).to.equal(1)
					local two = RinseRules.focus({ 0.9, 0.1 })
					expect(two[1]).to.equal(0.9)
					local none = RinseRules.focus({ 0, 0 })
					expect(none[1]).to.equal(0)
					expect(none[2]).to.equal(0)
					expect(#RinseRules.focus({})).to.equal(0)
					local bad = RinseRules.focus({ 0 / 0, 0.5, 0.5 })
					expect(bad[1]).to.equal(0)
					expect(math.abs(bad[2] - 0.6) < 1e-9).to.equal(true)
				end
			)
			it("shortens only the first puff, and only with the switch", function()
				expect(RinseRules.need(true, 0, 0.32)).to.equal(RinseRules.FIRST_SOAK)
				expect(RinseRules.need(true, 1, 0.32)).to.equal(0.32)
				expect(RinseRules.need(false, 0, 0.32)).to.equal(0.32)
				expect(RinseRules.need(true, 0, 0.05)).to.equal(0.05)
				expect(RinseRules.firstSpray(false, true, 0)).to.equal(0)
				expect(RinseRules.firstSpray(true, true, 0)).to.equal(RinseRules.FIRST_SPRAY)
				expect(RinseRules.firstSpray(true, false, 0.01)).to.equal(0.01)
			end)
			it(
				"moves the bar with the soaking, never back and never full before the puffs are",
				function()
					expect(RinseRules.fill(false, 0, 0, 0.5, 13)).to.equal(0)
					expect(RinseRules.fill(true, 0, 0, 0.5, 13) > 0).to.equal(true)
					expect(RinseRules.fill(true, 1 / 13, 1, 0, 13)).to.equal(1 / 13)
					expect(RinseRules.fill(true, 1 / 13, 1, 0.5, 13) > 1 / 13).to.equal(true)
					expect(RinseRules.fill(true, 12 / 13, 12, 5, 13)).to.equal(0.98)
					expect(RinseRules.fill(true, 1, 13, 0, 13)).to.equal(1)
					expect(RinseRules.fill(true, 0.5, 0 / 0, 1, 13)).to.equal(0.5)
					expect(RinseRules.fill(true, 0.5, 1, 0 / 0, 13)).to.equal(0.5)
					expect(RinseRules.fill(true, 0.5, 1, 1, 0)).to.equal(0.5)
					expect(RinseRules.fill(true, 0.25, 1, -3, 13)).to.equal(0.25)
				end
			)
		end)
	end)
	describe("RinseRules rinseSnap (issue 3736)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags =
				require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any
			expect(LiveFlags.OFF_BY_DEFAULT[RinseRules.SNAP_FLAG]).to.equal(true)
		end)
		it("pops the aimed puff far sooner than a shared soak", function()
			expect(RinseRules.SNAP_SOAK < RinseRules.TIDY_SOAK / 2).to.equal(true)
			expect(RinseRules.SNAP_SOAK > 0).to.equal(true)
		end)
	end)
end
