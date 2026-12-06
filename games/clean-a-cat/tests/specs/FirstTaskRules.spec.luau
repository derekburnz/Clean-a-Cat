--!strict
return function()
	local FirstTaskRules = require(game:GetService("ReplicatedStorage").Shared.FirstTaskRules)
	local ShowHowRules = require(game:GetService("ReplicatedStorage").Shared.ShowHowRules)

	describe("FirstTaskRules.waiting", function()
		it("names one task at a time: the tub, then the take, then the tips", function()
			expect(FirstTaskRules.waiting("arms", 90, true)).to.equal("tubCat")
			expect(FirstTaskRules.waiting("door", 90, true)).to.equal("takeCat")
			expect(FirstTaskRules.waiting(nil, 90, true)).to.equal("tip")
			expect(FirstTaskRules.waiting(nil, 0, true)).to.equal(nil)
		end)

		it("never names the tips with the jar off or a bad count", function()
			expect(FirstTaskRules.waiting(nil, 90, false)).to.equal(nil)
			expect(FirstTaskRules.waiting(nil, "90", true)).to.equal(nil)
			expect(FirstTaskRules.waiting(nil, 0 / 0, true)).to.equal(nil)
			expect(FirstTaskRules.waiting(7, nil, nil)).to.equal(nil)
		end)

		it("only uses ids the pointer has words for", function()
			for _, id in { FirstTaskRules.TAKE, FirstTaskRules.TUB, FirstTaskRules.TIP } do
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

	describe("FirstTaskRules.collected", function()
		it("is a jar that held coins and now holds none", function()
			expect(FirstTaskRules.collected(90, 0)).to.equal(true)
			expect(FirstTaskRules.collected(0, 0)).to.equal(false)
			expect(FirstTaskRules.collected(90, 120)).to.equal(false)
			expect(FirstTaskRules.collected(nil, 0)).to.equal(false)
			expect(FirstTaskRules.collected(nil, nil)).to.equal(false)
			-- the server clears the attribute for an empty jar (issue 1871)
			expect(FirstTaskRules.collected(90, nil)).to.equal(true)
			expect(FirstTaskRules.collected(90, "x")).to.equal(false)
		end)
	end)
end
