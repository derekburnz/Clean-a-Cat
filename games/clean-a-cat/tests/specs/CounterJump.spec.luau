--!strict
return function()
	local CounterRules = require(game:GetService("ReplicatedStorage").Shared.CounterRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("CounterRules.isBarrier (counterJump, issue 3771)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.JUMP_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.JUMP_FLAG]).to.equal(true)
		end)

		it("knows the counter's invisible boxes and nothing else", function()
			for _, plot in { "CleanACat_Area_SpaPlotInside", "CleanACat_Area_SpaCounterWall" } do
				expect(CounterRules.isBarrier(`{plot}_Counter_Barrier`)).to.equal(true)
				expect(CounterRules.isBarrier(`{plot}_CounterPlace1_Barrier`)).to.equal(true)
				expect(CounterRules.isBarrier(`{plot}_CounterPlace6_Barrier`)).to.equal(true)
				-- the counter's body, top and mats stay solid
				expect(CounterRules.isBarrier(`{plot}_Counter`)).to.equal(false)
				expect(CounterRules.isBarrier(`{plot}_CounterPlace3`)).to.equal(false)
				expect(CounterRules.isBarrier(`{plot}_CounterMat2`)).to.equal(false)
			end
			-- the wall counter's pickup end is the model's own box
			expect(CounterRules.isBarrier("CleanACat_Area_SpaCounterWall_Barrier")).to.equal(true)
			-- other stands' boxes and the room's barriers are not the counter's
			expect(CounterRules.isBarrier("CleanACat_Prop_CodesStand_Barrier")).to.equal(false)
			expect(CounterRules.isBarrier("CleanACat_Area_BackDoorBuilding_Barrier")).to.equal(
				false
			)
			expect(CounterRules.isBarrier("")).to.equal(false)
		end)
	end)
end
