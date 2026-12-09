--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BrushShine = require(Client:WaitForChild("Effects"):WaitForChild("BrushShine")) :: any

	describe("shine", function()
		it("crosses the whole coat from top to bottom", function()
			-- at the start it is above the coat, at the end below it
			expect(BrushShine.band(1, 0)).to.equal(0)
			expect(BrushShine.band(0, 1)).to.equal(0)
			-- the top lights before the bottom
			expect(BrushShine.band(0.9, 0.25) > BrushShine.band(0.1, 0.25)).to.equal(true)
			expect(BrushShine.band(0.1, 0.75) > BrushShine.band(0.9, 0.75)).to.equal(true)
			-- every height is lit at some point of the sweep
			for h = 0, 1, 0.1 do
				local best = 0
				for u = 0, 1, 0.02 do
					best = math.max(best, BrushShine.band(h, u))
				end
				expect(best > 0.8).to.equal(true)
			end
		end)
		it("lifts a part toward the shine colour, and leaves it as it was without shine", function()
			local dry = Color3.fromRGB(200, 150, 100)
			local plain = BrushShine.tint(dry, 1, 0)
			expect(plain).to.equal(Color3.new(dry.R, dry.G, dry.B))
			local lit = BrushShine.tint(dry, 1, 1)
			expect(lit.B > dry.B).to.equal(true)
		end)
	end)

	describe("colour change", function()
		it(
			"keeps a cream coat near its card colour when wet with wetShade, and darkens a black one (issue 2489)",
			function()
				local cream = Color3.new(0.9843, 0.9412, 0.8235) -- Marshmallow's fur
				local black = Color3.new(0.1686, 0.1686, 0.2078)
				local mud = Color3.new(0.4196, 0.3843, 0.3216) -- her mud spots
				-- the old look, the same for every part
				expect(BrushShine.wetDarken(cream, 0.3, false)).to.be.near(0.3, 1e-9)
				-- by shade: the cream coat darkens a little, the black coat almost the whole way
				local creamDarken = BrushShine.wetDarken(cream, 0.3, true)
				expect(creamDarken < 0.03).to.equal(true)
				expect(BrushShine.wetDarken(black, 0.3, true) > 0.24).to.equal(true)
				-- fully wet, the cream coat stays far brighter than the mud on it
				local wet = BrushShine.tint(cream, 1 - creamDarken, 0)
				expect(wet.R > 0.95 and wet.G > 0.9 and wet.B > 0.79).to.equal(true)
				expect(wet.G > mud.G + 0.4).to.equal(true)
			end
		)
		it("goes gradually from the wet look to dry", function()
			local dry = Color3.fromRGB(200, 150, 100)
			local darken = 0.3
			local last = -1
			for strokes = 0, 4 do
				local wet = 1 - strokes / 4
				local c = BrushShine.tint(dry, 1 - darken * wet, 0)
				expect(c.R > last).to.equal(true)
				last = c.R
			end
			expect(math.abs(last - dry.R) < 1e-6).to.equal(true)
		end)
		it(
			"glimmers the parts to brush between low and high, steady with Reduced Motion (issue 1731)",
			function()
				expect(BrushShine.pulse(0, false)).to.be.near(BrushShine.CUE.low, 1e-9)
				expect(BrushShine.pulse(BrushShine.CUE.seconds / 2, false)).to.be.near(
					BrushShine.CUE.high,
					1e-9
				)
				expect(BrushShine.pulse(0.37, true)).to.equal(BrushShine.CUE.still)
			end
		)
		it(
			"flashes a brushed part and leaves a gleam brighter than the glimmer's low (issue 1731)",
			function()
				expect(BrushShine.flash(0)).to.be.near(BrushShine.DONE.flash, 1e-9)
				expect(BrushShine.flash(BrushShine.DONE.seconds)).to.equal(BrushShine.DONE.gleam)
				expect(BrushShine.flash(BrushShine.DONE.seconds / 2) < BrushShine.DONE.flash).to.equal(
					true
				)
				expect(BrushShine.DONE.gleam > BrushShine.CUE.low).to.equal(true)
			end
		)
	end)
end
