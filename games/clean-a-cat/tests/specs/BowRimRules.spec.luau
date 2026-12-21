--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BowRimRules = require(Shared:WaitForChild("BowRimRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("BowRimRules (bowRim, issue 3499)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BowRimRules.FLAG]).to.equal(true)
		end)
		it("is bigger than the bow, but only a rim", function()
			expect(BowRimRules.SCALE > 1.15).to.equal(true)
			expect(BowRimRules.SCALE < 1.6).to.equal(true)
		end)
		it("pushes the rim behind the bow's front, by more than it grew", function()
			for _, extent in { 0.2, 0.36, 1, 3 } do
				local push = BowRimRules.push(extent)
				expect(push > extent * (BowRimRules.SCALE - 1) / 2).to.equal(true)
				expect(push < extent).to.equal(true)
			end
		end)
		it("never pushes by a bad number", function()
			expect(BowRimRules.push(0)).to.equal(0)
			expect(BowRimRules.push(-1)).to.equal(0)
			expect(BowRimRules.push(0 / 0)).to.equal(0)
			expect(BowRimRules.push(math.huge)).to.equal(0)
		end)
		it("is gone while the bow is held", function()
			for step = 0, 10 do
				expect(BowRimRules.look(step / 7, true, false)).to.equal(1)
				expect(BowRimRules.look(step / 7, true, true)).to.equal(1)
			end
		end)
		it("stays easy to see through the whole pulse", function()
			for step = 0, 40 do
				local t = step / 20
				local look = BowRimRules.look(t, false, false)
				expect(look >= BowRimRules.SOLID).to.equal(true)
				expect(look <= BowRimRules.SOFT).to.equal(true)
				expect(look <= 0.35).to.equal(true)
			end
		end)
		it("holds solid with Reduced Motion and on a bad time", function()
			expect(BowRimRules.look(0.37, false, true)).to.equal(BowRimRules.SOLID)
			expect(BowRimRules.look(0 / 0, false, false)).to.equal(BowRimRules.SOLID)
			expect(BowRimRules.look(math.huge, false, false)).to.equal(BowRimRules.SOLID)
		end)
		it("pulses no more than once a second", function()
			expect(BowRimRules.PERIOD >= 1).to.equal(true)
		end)
	end)
	describe("BowRimRules bowPoint (issue 3736)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags = require(
				game:GetService("ReplicatedStorage")
					:WaitForChild("Shared")
					:WaitForChild("LiveFlags")
			) :: any
			expect(LiveFlags.OFF_BY_DEFAULT[BowRimRules.POINT_FLAG]).to.equal(true)
		end)
		it("grows the rim and the arrow only with the switch on", function()
			expect(BowRimRules.scale(false)).to.equal(BowRimRules.SCALE)
			expect(BowRimRules.scale(true) > BowRimRules.SCALE).to.equal(true)
			expect(BowRimRules.POINT_ARROW_PX > 34).to.equal(true)
			expect(BowRimRules.POINT_LIFT > 0).to.equal(true)
		end)
		it("pushes a bigger rim further back, and the old push stays as it was", function()
			expect(BowRimRules.push(1, BowRimRules.POINT_SCALE) > BowRimRules.push(1)).to.equal(
				true
			)
			expect(BowRimRules.push(1)).to.equal(BowRimRules.push(1, BowRimRules.SCALE))
			expect(BowRimRules.push(0 / 0, BowRimRules.POINT_SCALE)).to.equal(0)
		end)
	end)
end
