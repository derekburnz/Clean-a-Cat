--!strict
-- The tip jar is gone (issue 2311); what a save still holds in it is paid once on load (JarRules.leftover).
return function()
	local JarRules = require(game:GetService("ReplicatedStorage").Shared.JarRules)
	local SaveSchema = require(game:GetService("ReplicatedStorage").Shared.SaveSchema)

	describe("JarRules.leftover (issue 2311)", function()
		it("pays the helpers' coins and the tips that wait in the jar", function()
			expect(JarRules.leftover(240, nil)).to.equal(240)
			expect(JarRules.leftover(0, { count = 2, coins = 14 })).to.equal(14)
			expect(JarRules.leftover(120, { count = 3, coins = 21 })).to.equal(141)
		end)

		it("pays a full jar's bonus, as a tap on it did", function()
			-- five tips of 7: 35 and twice that again
			expect(JarRules.leftover(0, { count = 5, coins = 35 })).to.equal(105)
			-- never under the full jar's floor
			expect(JarRules.leftover(0, { count = 5, coins = 5 })).to.equal(JarRules.FULL_FLOOR)
			expect(JarRules.leftover(100, { count = 5, coins = 35 })).to.equal(205)
		end)

		it("pays nothing for an empty jar or a broken value", function()
			expect(JarRules.leftover(0, nil)).to.equal(0)
			expect(JarRules.leftover(nil, nil)).to.equal(0)
			expect(JarRules.leftover(-50, nil)).to.equal(0)
			expect(JarRules.leftover(0 / 0, nil)).to.equal(0)
			expect(JarRules.leftover("90", "x")).to.equal(0)
			expect(JarRules.leftover(0, { count = 5, coins = 0 })).to.equal(0)
			expect(JarRules.leftover(0, { count = "5", coins = 0 / 0 })).to.equal(0)
		end)

		it("pays whole coins and never more than its guard", function()
			expect(JarRules.leftover(12.9, nil)).to.equal(12)
			expect(JarRules.leftover(math.huge, nil)).to.equal(JarRules.MOST)
			expect(JarRules.leftover(JarRules.MOST, { count = 1, coins = JarRules.MOST })).to.equal(
				JarRules.MOST
			)
		end)

		it(
			"pays nothing for a new save, which still has the jar's fields so old saves load",
			function()
				local save = SaveSchema.template(1000) :: any
				expect(save.jarCoins).to.equal(0)
				expect(JarRules.leftover(save.jarCoins, save.jarTips)).to.equal(0)
				-- an old save with coins in its jar keeps them through a load
				save.jarCoins = 90
				save.jarTips = { count = 2, coins = 10 }
				local loaded = SaveSchema.migrate(save, 2000) :: any
				expect(loaded).never.to.equal(nil)
				expect(JarRules.leftover(loaded.jarCoins, loaded.jarTips)).to.equal(100)
			end
		)
	end)
end
