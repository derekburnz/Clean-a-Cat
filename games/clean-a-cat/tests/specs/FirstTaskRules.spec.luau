--!strict
return function()
	local FirstTaskRules = require(game:GetService("ReplicatedStorage").Shared.FirstTaskRules)
	local ShowHowRules = require(game:GetService("ReplicatedStorage").Shared.ShowHowRules)

	describe("FirstTaskRules.waiting", function()
		it("names one task at a time: the tub, then the take", function()
			expect(FirstTaskRules.waiting("arms")).to.equal("tubCat")
			expect(FirstTaskRules.waiting("door")).to.equal("takeCat")
		end)

		it("names nothing else, now the tip jar is gone (issue 2311)", function()
			expect(FirstTaskRules.waiting(nil)).to.equal(nil)
			expect(FirstTaskRules.waiting(7)).to.equal(nil)
			expect((FirstTaskRules :: any).TIP).to.equal(nil)
		end)

		it("only uses ids the pointer has words for", function()
			for _, id in { FirstTaskRules.TAKE, FirstTaskRules.TUB } do
				expect(type(ShowHowRules.TASK_SAY[id])).to.equal("string")
			end
		end)
	end)

	describe("FirstTaskRules.carried", function()
		it("says the take is done when the cat reaches the arms", function()
			expect(FirstTaskRules.carried("door", "arms")).to.equal("takeCat")
			expect(FirstTaskRules.carried(nil, "arms")).to.equal("takeCat")
		end)

		it("says the tub is done when the cat leaves the arms because the player asked", function()
			expect(FirstTaskRules.carried("arms", nil, true)).to.equal("tubCat")
		end)

		it("says nothing when the cat left the arms without the player asking", function()
			expect(FirstTaskRules.carried("arms", nil)).to.equal(nil)
			expect(FirstTaskRules.carried("arms", nil, false)).to.equal(nil)
			expect(FirstTaskRules.carried("door", nil, true)).to.equal(nil)
		end)

		it("says nothing for a new cat at the door or no change", function()
			expect(FirstTaskRules.carried("arms", "door")).to.equal(nil)
			expect(FirstTaskRules.carried(nil, "door")).to.equal(nil)
			expect(FirstTaskRules.carried("arms", "arms")).to.equal(nil)
			expect(FirstTaskRules.carried("door", nil)).to.equal(nil)
		end)
	end)
end
