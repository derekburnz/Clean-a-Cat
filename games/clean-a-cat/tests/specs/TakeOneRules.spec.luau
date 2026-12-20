--!strict
return function()
	local TakeOneRules = require(game:GetService("ReplicatedStorage").Shared.TakeOneRules)
	local TakeSteadyRules = require(game:GetService("ReplicatedStorage").Shared.TakeSteadyRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("TakeOneRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TakeOneRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TakeOneRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, TakeOneRules.NEEDS)).to.be.ok()
		end)

		it("aims the guide at the cat the Take button takes (Studio check 2026-12-20)", function()
			-- three counter cats, the player about 5 studs from the middle one
			local order: { string } = { "front", "middle", "back" }
			local away: { [string]: number } = { front = 8, middle = 5, back = 9 }
			local picked = TakeSteadyRules.pick(away, order, nil, nil, TakeSteadyRules.MARGIN)
			expect(picked).to.equal("middle")
			expect(TakeOneRules.aim(true, picked, "front")).to.equal("middle")
		end)

		it("keeps the front cat with the switch off or no cat picked", function()
			expect(TakeOneRules.aim(false, "middle", "front")).to.equal("front")
			expect(TakeOneRules.aim(true, nil, "front")).to.equal("front")
			expect(TakeOneRules.aim(true, nil, nil)).to.equal(nil)
		end)
	end)
end
