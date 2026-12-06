--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local CrateReveal = require(Client:WaitForChild("Effects"):WaitForChild("CrateReveal")) :: any

	describe("CrateReveal", function()
		it("shakes a rarer pet's crate longer and harder, and stops still", function()
			local common, legendary = CrateReveal.tier("Common"), CrateReveal.tier("Legendary")
			expect(common).to.equal(1)
			expect(legendary > common).to.equal(true)
			expect(CrateReveal.tier("Nope")).to.equal(1)
			expect(CrateReveal.shakeSeconds(legendary) > CrateReveal.shakeSeconds(common)).to.equal(
				true
			)
			local s = CrateReveal.shakeSeconds(common)
			expect(CrateReveal.shake(0, s, common)).to.equal(0)
			expect(CrateReveal.shake(s, s, common)).to.equal(0)
			local function most(tier: number, from: number, to: number): number
				local best = 0
				for t = from, to, 0.005 do
					best = math.max(
						best,
						math.abs(CrateReveal.shake(t, CrateReveal.shakeSeconds(tier), tier))
					)
				end
				return best
			end
			local secs = CrateReveal.shakeSeconds(common)
			expect(most(common, secs * 0.7, secs * 0.99) > most(common, 0, secs * 0.3)).to.equal(
				true
			)
			expect(most(legendary, 0, 2) > most(common, 0, 2)).to.equal(true)
		end)
		it("bursts bigger for a rarer pet", function()
			expect(CrateReveal.burstSize(5) > CrateReveal.burstSize(1)).to.equal(true)
			expect(CrateReveal.burstSize(1) > 1).to.equal(true)
		end)
		it("slams the word in from big to its size, then a short wobble", function()
			expect(CrateReveal.slam(0)).to.equal(CrateReveal.SLAM)
			expect(CrateReveal.slam(1)).to.equal(1)
			expect(CrateReveal.slam(0.5) < CrateReveal.SLAM and CrateReveal.slam(0.5) > 1).to.equal(
				true
			)
			expect(CrateReveal.jolt(0)).to.equal(0)
			expect(CrateReveal.jolt(CrateReveal.JOLT)).to.equal(0)
			expect(math.abs(CrateReveal.jolt(0.02)) > 0).to.equal(true)
		end)
	end)
end
