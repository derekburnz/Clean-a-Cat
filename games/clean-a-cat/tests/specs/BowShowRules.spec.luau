--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BowShowRules = require(Shared:WaitForChild("BowShowRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("BowShowRules (bowShow, issue 3326)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BowShowRules.FLAG]).to.equal(true)
		end)
		it("before the grab the bow is the bold one and the spot is faint", function()
			for step = 0, 10 do
				local wave = step / 10
				local bow = BowShowRules.bow(false, wave)
				local spot = BowShowRules.spot(false, false, wave)
				expect(bow.edge).to.equal(0)
				expect(bow.mark).to.equal(true)
				expect(bow.fill <= 0.7).to.equal(true)
				expect(spot.mark).to.equal(false)
				expect(spot.fill > bow.fill).to.equal(true)
				expect(spot.edge > bow.edge).to.equal(true)
			end
		end)
		it("while the bow is held the spot is the bold one and the bow's mark is gone", function()
			for step = 0, 10 do
				local wave = step / 10
				local bow = BowShowRules.bow(true, wave)
				local spot = BowShowRules.spot(true, false, wave)
				expect(bow.mark).to.equal(false)
				expect(bow.edge).to.equal(1)
				expect(spot.mark).to.equal(true)
				expect(spot.edge).to.equal(0)
				expect(spot.fill <= 0.6).to.equal(true)
				expect(spot.ghost < BowShowRules.spot(false, false, wave).ghost).to.equal(true)
			end
		end)
		it("is brightest with the bow over the spot", function()
			local over = BowShowRules.spot(true, true, 0.5)
			for step = 0, 10 do
				expect(over.fill <= BowShowRules.spot(true, false, step / 10).fill).to.equal(true)
			end
		end)
		it("pulses once a second at most, and holds still for Reduced Motion", function()
			expect(BowShowRules.PERIOD >= 1 / 3).to.equal(true)
			expect(BowShowRules.wave(0, false)).to.be.near(0, 1e-9)
			expect(BowShowRules.wave(BowShowRules.PERIOD / 2, false)).to.be.near(1, 1e-9)
			expect(BowShowRules.wave(0.3, true)).to.equal(0.5)
			expect(BowShowRules.wave(0 / 0, false)).to.equal(0.5)
			for step = 0, 40 do
				local wave = BowShowRules.wave(step * 0.05, false)
				expect(wave >= 0 and wave <= 1).to.equal(true)
			end
		end)
	end)
end
