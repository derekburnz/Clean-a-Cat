--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BowTableRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BowTableRules"))

return function()
	describe("BowTableRules.spot", function()
		it("puts three bows on a stand each, left to right (issue 1720)", function()
			expect(BowTableRules.spot(1, 3)).to.equal(1)
			expect(BowTableRules.spot(2, 3)).to.equal(2)
			expect(BowTableRules.spot(3, 3)).to.equal(3)
			expect(BowTableRules.spotName(3, 3)).to.equal("BowSpot3")
		end)

		it("puts one bow on the middle stand and two on the outer ones", function()
			expect(BowTableRules.spot(1, 1)).to.equal(2)
			expect(BowTableRules.spotName(1, 1)).to.equal("BowSpot2")
			expect(BowTableRules.spot(1, 2)).to.equal(1)
			expect(BowTableRules.spot(2, 2)).to.equal(3)
		end)

		it("keeps a bow on a real stand whatever it is handed", function()
			expect(BowTableRules.spot(9, 3)).to.equal(3)
			expect(BowTableRules.spot(0, 3)).to.equal(1)
			expect(BowTableRules.spot(2, 9)).to.equal(2)
			expect(BowTableRules.spot(2, 0)).to.equal(2)
			expect(BowTableRules.spot(0 / 0, 3)).to.equal(2)
			expect(BowTableRules.spot(1, 0 / 0)).to.equal(2)
		end)
	end)

	describe("BowTableRules.pulse", function()
		it("swings the ring between 0.8 and 1, and holds it still for Reduced Motion", function()
			expect(BowTableRules.pulse(0, false)).to.be.near(0.9, 1e-6)
			expect(BowTableRules.pulse(BowTableRules.RING_PULSE / 4, false)).to.be.near(1, 1e-6)
			expect(BowTableRules.pulse(BowTableRules.RING_PULSE * 3 / 4, false)).to.be.near(
				0.8,
				1e-6
			)
			expect(BowTableRules.pulse(0.3, true)).to.equal(1)
			expect(BowTableRules.pulse(0 / 0, false)).to.equal(1)
		end)
	end)
end
