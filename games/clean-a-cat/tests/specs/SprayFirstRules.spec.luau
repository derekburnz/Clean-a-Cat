--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LaterStepRules = require(Shared:WaitForChild("LaterStepRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SprayFirstRules = require(Shared:WaitForChild("SprayFirstRules"))

return function()
	local stages = { "dirty", "clean", "bath", "claws", "fluffed", "perfume", "styled" }
	local function named(order: { number }): string
		local out: { string } = {}
		for _, index in order do
			table.insert(out, stages[index])
		end
		return table.concat(out, ",")
	end

	describe("SprayFirstRules (sprayFirst, issue 3905)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[SprayFirstRules.FLAG]).to.equal(true)
		end)

		it("draws the perfume just before the bow, with the brush last too", function()
			local order = LaterStepRules.barOrder(stages, true)
			expect(named(SprayFirstRules.order(order, stages, true))).to.equal(
				"dirty,bath,claws,clean,perfume,fluffed,styled"
			)
			expect(named(SprayFirstRules.order(order, stages, false))).to.equal(named(order))
		end)

		it("moves nothing it does not know and never twice", function()
			local once = SprayFirstRules.order({ 1, 5, 6, 7 }, stages, true)
			expect(named(once)).to.equal("dirty,perfume,fluffed,styled")
			expect(named(SprayFirstRules.order(once, stages, true))).to.equal(named(once))
			expect(named(SprayFirstRules.order({ 1, 5, 7 }, stages, true))).to.equal(
				"dirty,fluffed,styled"
			)
		end)

		it("puffs as the step starts, then every PUFF_EVERY", function()
			expect(SprayFirstRules.puffDue(0, 0)).to.equal(true)
			expect(SprayFirstRules.puffDue(0.5, 1)).to.equal(false)
			expect(SprayFirstRules.puffDue(SprayFirstRules.PUFF_EVERY, 1)).to.equal(true)
			expect(SprayFirstRules.puffDue(0 / 0, 0)).to.equal(false)
		end)

		it("bobs a little, and not with Reduced Motion", function()
			local quarter = SprayFirstRules.BOB_SECONDS / 4
			expect(SprayFirstRules.bob(quarter, false)).to.be.near(SprayFirstRules.BOB, 1e-6)
			expect(SprayFirstRules.bob(quarter, true)).to.equal(0)
		end)

		it("aims at his front, to the right of his middle", function()
			local spot = SprayFirstRules.spot(
				Vector3.new(0, 2, 0),
				Vector3.new(2, 3, 2),
				Vector3.new(0, 0, -1),
				Vector3.new(1, 0, 0)
			)
			expect(spot.Z).to.be.near(1, 1e-6)
			expect(spot.X > 0).to.equal(true)
			expect(spot.Y).to.be.near(2, 1e-6)
		end)
	end)
end
