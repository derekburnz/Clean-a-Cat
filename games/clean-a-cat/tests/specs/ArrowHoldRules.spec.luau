--!strict
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Rules = require(ReplicatedStorage.Shared.ArrowHoldRules)

	describe("ArrowHoldRules (arrowHold)", function()
		it("lets a guide clear only its own arrow", function()
			expect(Rules.may("trip", "goal", true)).to.equal(false)
			expect(Rules.may("trip", "bubble", true)).to.equal(false)
			expect(Rules.may("best", "goal", true)).to.equal(false)
			expect(Rules.may("goal", "goal", true)).to.equal(true)
			expect(Rules.may(nil, "goal", true)).to.equal(true)
		end)

		it("lets two guides that both want the arrow settle on one", function()
			for a in Rules.ORDER do
				for b in Rules.ORDER do
					if a ~= b then
						local first = Rules.may(b :: any, a :: any, false)
						local second = Rules.may(a :: any, b :: any, false)
						expect(first ~= second).to.equal(true)
					end
				end
			end
		end)

		it("puts the tutorial and the goals before the lessons", function()
			expect(Rules.may("trip", "goal", false)).to.equal(true)
			expect(Rules.may("goal", "bubble", false)).to.equal(true)
			expect(Rules.may("goal", "trip", false)).to.equal(false)
			expect(Rules.may(nil, "trip", false)).to.equal(true)
		end)
	end)
end
