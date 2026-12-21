--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local CrateFlowRules = require(Shared:WaitForChild("CrateFlowRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RollRules = require(Shared:WaitForChild("RollRules"))

return function()
	describe("CrateFlowRules (crateFlow, issue 3741)", function()
		it("is a switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, CrateFlowRules.FLAG) ~= nil).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[CrateFlowRules.FLAG]).to.equal(true)
		end)
		it("starts from still, ends at the stop, and keeps the roll's length", function()
			local seconds = RollRules.SECONDS
			expect(CrateFlowRules.at(0, seconds)).to.equal(0)
			expect(math.abs(CrateFlowRules.at(seconds, seconds) - 1) < 1e-9).to.equal(true)
			expect(CrateFlowRules.at(seconds + 1, seconds)).to.equal(1)
			-- slower than the old curve in its first frames: no jump at top speed
			expect(CrateFlowRules.at(1 / 60, seconds) < RollRules.at(1 / 60) / 4).to.equal(true)
		end)
		it("never goes back and has no jump where its two parts meet", function()
			local seconds = RollRules.SECONDS
			local last = 0
			for i = 1, 480 do
				local now = CrateFlowRules.at(seconds * i / 480, seconds)
				expect(now >= last - 1e-12).to.equal(true)
				expect(now - last < 0.012).to.equal(true)
				last = now
			end
			local p = CrateFlowRules.ACCEL * seconds
			local d = 1e-4
			local before = (CrateFlowRules.at(p, seconds) - CrateFlowRules.at(p - d, seconds)) / d
			local after = (CrateFlowRules.at(p + d, seconds) - CrateFlowRules.at(p, seconds)) / d
			expect(math.abs(before - after) / after < 0.01).to.equal(true)
		end)
		it("holds a slow frame's step", function()
			expect(CrateFlowRules.step(0.5)).to.equal(CrateFlowRules.MAX_STEP)
			expect(CrateFlowRules.step(0.01)).to.equal(0.01)
			expect(CrateFlowRules.step(-1)).to.equal(0)
		end)
		it("names the card under the marker", function()
			expect(CrateFlowRules.cardAt(3.4)).to.equal(3)
			expect(CrateFlowRules.cardAt(3.6)).to.equal(4)
		end)
		it("lands bigger for a rarer pet", function()
			local last = nil
			for _, rarity in CatRules.RARITIES do
				local burst = CrateFlowRules.burst(rarity)
				if last then
					expect(burst.rays > last.rays).to.equal(true)
					expect(burst.reach > last.reach).to.equal(true)
					expect(burst.sparkles > last.sparkles).to.equal(true)
					expect(burst.pitch > last.pitch).to.equal(true)
				end
				last = burst
			end
			expect(CrateFlowRules.burst("Common").flash).to.equal(false)
			expect(CrateFlowRules.burst("Epic").flash).to.equal(true)
			expect(CrateFlowRules.burst("Epic").shake).to.equal(false)
			expect(CrateFlowRules.burst("Legendary").shake).to.equal(true)
			expect(CrateFlowRules.burst("Common").chime).to.equal("revealChime")
			expect(CrateFlowRules.burst("Rare").chime).to.equal("petReveal")
			expect(CrateFlowRules.burst(nil).rays).to.equal(CrateFlowRules.burst("Common").rays)
			expect(CrateFlowRules.burstAt(99).rays).to.equal(CrateFlowRules.burst("Legendary").rays)
		end)
		it("flashes once and shakes briefly, both gone after", function()
			expect(CrateFlowRules.flash(0.05) > 0).to.equal(true)
			expect(CrateFlowRules.flash(CrateFlowRules.FLASH)).to.equal(0)
			expect(CrateFlowRules.FLASH <= 1 / 3).to.equal(true) -- never more than three flashes a second
			expect(CrateFlowRules.shake(CrateFlowRules.SHAKE)).to.equal(0)
			expect(math.abs(CrateFlowRules.shake(0.01)) <= CrateFlowRules.SHAKE_PX).to.equal(true)
		end)
		it("hands off to the card before the burst would end on its own", function()
			expect(CrateFlowRules.HOLD + CrateFlowRules.FADE < 1.2).to.equal(true)
			expect(CrateFlowRules.ROLLED_FOR > CrateFlowRules.HOLD + CrateFlowRules.FADE).to.equal(
				true
			)
		end)
	end)
end
