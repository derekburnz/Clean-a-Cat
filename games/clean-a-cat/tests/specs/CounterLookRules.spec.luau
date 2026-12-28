--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CounterLookRules = require(Shared:WaitForChild("CounterLookRules"))

	local WALL = "CleanACat_Area_SpaCounterWall"

	describe("CounterLookRules (counterLooks, issue 3769)", function()
		it("knows the Gingerbread counter as a counter look, and no other look", function()
			expect(CounterLookRules.look("GingerbreadCounter") ~= nil).to.equal(true)
			expect(CounterLookRules.look("Mint")).to.equal(nil)
			expect(CounterLookRules.look(nil)).to.equal(nil)
		end)

		it("finds the wall counter, the plot's own counter and built Counter tiers", function()
			expect(CounterLookRules.isCounter(WALL, WALL)).to.equal(true)
			expect(CounterLookRules.isCounter("Counter2_SpotCounterWall2", WALL)).to.equal(true)
			expect(CounterLookRules.isCounter("CleanACat_Area_SpaPlotInside_Counter", WALL)).to.equal(
				true
			)
			expect(CounterLookRules.isCounter("CleanACat_Area_SpaPlotInside_CounterPlace3", WALL)).to.equal(
				true
			)
			expect(CounterLookRules.isCounter("Tub2_SpotTub", WALL)).to.equal(false)
			expect(CounterLookRules.isCounter("PassTheme", WALL)).to.equal(false)
			expect(CounterLookRules.isCounter("CleanACat_Area_SpaPlotInside_Counter_Decor", WALL)).to.equal(
				false
			)
		end)

		it("leaves barriers, mats and the bell alone", function()
			expect(CounterLookRules.skipped("CleanACat_Area_SpaCounterWall_CounterPlace1_Barrier")).to.equal(
				true
			)
			expect(CounterLookRules.skipped("CleanACat_Area_SpaCounterWall_CounterMat4")).to.equal(
				true
			)
			expect(CounterLookRules.skipped("CleanACat_Area_SpaCounterWall_Decor")).to.equal(true)
			expect(CounterLookRules.skipped("CleanACat_Build_CounterWall2_Decor")).to.equal(false)
			expect(CounterLookRules.skipped("CleanACat_Area_SpaCounterWall_CounterPlace1")).to.equal(
				false
			)
		end)

		it(
			"paints the blue body and mint trim biscuit, the cream top and panels icing, keeps metal",
			function()
				local look = CounterLookRules.look("GingerbreadCounter") :: CounterLookRules.Look
				local blue = Color3.fromRGB(143, 211, 254)
				local mint = Color3.fromRGB(168, 230, 207)
				local pink = Color3.fromRGB(255, 179, 199)
				local cream = Color3.fromRGB(255, 246, 236)
				local smooth = Enum.Material.SmoothPlastic
				expect(CounterLookRules.colorFor(look, blue, smooth)).to.equal(look.body)
				expect(CounterLookRules.colorFor(look, mint, smooth)).to.equal(look.body)
				expect(CounterLookRules.colorFor(look, pink, smooth)).to.equal(look.body)
				expect(CounterLookRules.colorFor(look, cream, smooth)).to.equal(look.icing)
				expect(CounterLookRules.colorFor(look, cream, Enum.Material.Metal)).to.equal(nil)
				expect(CounterLookRules.colorFor(look, cream, Enum.Material.Neon)).to.equal(nil)
			end
		)
	end)
end
