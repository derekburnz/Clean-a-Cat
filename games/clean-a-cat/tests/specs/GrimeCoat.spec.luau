--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Effects = Client:WaitForChild("Effects")
	local GrimeCoat = require(Effects:WaitForChild("GrimeCoat")) :: any
	local BrushShine = require(Effects:WaitForChild("BrushShine")) :: any

	local MUD_AT = { 5, 8, 14, 20 }

	describe("level", function()
		it("takes the cat's own dirt level first", function()
			expect(GrimeCoat.levelFrom(3, 20, MUD_AT)).to.equal(3)
		end)
		it("reads the level from the mud pieces left", function()
			expect(GrimeCoat.levelFrom(nil, 5, MUD_AT)).to.equal(1)
			expect(GrimeCoat.levelFrom(nil, 8, MUD_AT)).to.equal(2)
			expect(GrimeCoat.levelFrom(nil, 9, MUD_AT)).to.equal(3)
			expect(GrimeCoat.levelFrom(nil, 20, MUD_AT)).to.equal(4)
		end)
		it("is clean with no mud left", function()
			expect(GrimeCoat.levelFrom(nil, 0, MUD_AT)).to.equal(0)
		end)
		it("shows the middle look on a model with no per-level counts", function()
			expect(GrimeCoat.levelFrom(nil, 6, {})).to.equal(2)
		end)
	end)

	describe("amount", function()
		it("is dirtier at higher levels", function()
			local last = 0
			for level = 1, 4 do
				local a = GrimeCoat.amount(level, 0.2, 0.5)
				expect(a > last).to.equal(true)
				last = a
			end
		end)
		it("is darkest at the paws and lighter on the head", function()
			expect(GrimeCoat.amount(3, 0, 0.5) > GrimeCoat.amount(3, 1, 0.5)).to.equal(true)
			expect(GrimeCoat.amount(3, 1, 0.5) > 0).to.equal(true)
		end)
		it("(lowDirt) gives levels 1 and 2 more film and keeps the order", function()
			local last = 0
			for level = 1, 4 do
				local a = GrimeCoat.amount(level, 0.2, 0.5, false, true)
				expect(a > last).to.equal(true)
				expect(a >= GrimeCoat.amount(level, 0.2, 0.5)).to.equal(true)
				last = a
			end
			expect(GrimeCoat.amount(1, 0.2, 0.5, false, true) > GrimeCoat.amount(1, 0.2, 0.5)).to.equal(
				true
			)
			expect(GrimeCoat.amount(2, 0.2, 0.5, false, true) > GrimeCoat.amount(2, 0.2, 0.5)).to.equal(
				true
			)
		end)
		it("is nothing at level 0 and never past the cap", function()
			expect(GrimeCoat.amount(0, 0, 0.5)).to.equal(0)
			expect(GrimeCoat.amount(4, 0, 1) <= GrimeCoat.MOST).to.equal(true)
		end)
	end)

	describe("colour", function()
		it("leaves a part as it was with no grime", function()
			local dry = Color3.fromRGB(230, 140, 60)
			expect(GrimeCoat.mix(dry, 0)).to.equal(dry)
		end)
		it("darkens light fur toward the mud", function()
			local dry = Color3.fromRGB(230, 140, 60)
			local grimy = GrimeCoat.mix(dry, 0.5)
			expect(grimy.R < dry.R).to.equal(true)
		end)
		it("dusts dark fur lighter, not darker", function()
			local dry = Color3.fromRGB(40, 40, 50)
			local mud, strength = GrimeCoat.target(dry)
			expect(mud).to.equal(GrimeCoat.DUST)
			expect(strength < 1).to.equal(true)
			expect(GrimeCoat.mix(dry, 0.5).R > dry.R).to.equal(true)
		end)
		it("uses the drab on pale fur", function()
			expect((GrimeCoat.target(Color3.fromRGB(250, 248, 240)))).to.equal(GrimeCoat.DRAB)
		end)
	end)

	describe("filthy film (filthyFilm)", function()
		it("only level 4 with the switch on wears it", function()
			expect(GrimeCoat.filthy(4, true)).to.equal(true)
			expect(GrimeCoat.filthy(4, false)).to.equal(false)
			expect(GrimeCoat.filthy(3, true)).to.equal(false)
		end)
		it("goes clearly further than level 3 and stays under its cap", function()
			local three = GrimeCoat.amount(3, 0, 0.5)
			local filthy = GrimeCoat.amount(4, 0, 0.5, true)
			expect(filthy - three > 0.2).to.equal(true)
			expect(GrimeCoat.amount(4, 0, 1, true) <= GrimeCoat.FILTHY_MOST).to.equal(true)
		end)
		it("leaves levels 1 to 3 and the switch-off look unchanged", function()
			expect(GrimeCoat.amount(4, 0.3, 0.4, false)).to.equal(GrimeCoat.amount(4, 0.3, 0.4))
			local dry = Color3.fromRGB(230, 140, 60)
			expect(GrimeCoat.mix(dry, 0.4, false)).to.equal(GrimeCoat.mix(dry, 0.4))
		end)
		it("uses darker mud on light fur and a stronger dust on dark fur", function()
			local orange = Color3.fromRGB(230, 140, 60)
			local heavy = GrimeCoat.mix(orange, 0.5, true)
			local plain = GrimeCoat.mix(orange, 0.5)
			expect(heavy.R + heavy.G + heavy.B < plain.R + plain.G + plain.B).to.equal(true)
			local _, normal = GrimeCoat.target(Color3.fromRGB(40, 40, 50))
			local mud, strength = GrimeCoat.target(Color3.fromRGB(40, 40, 50), true)
			expect(mud).to.equal(GrimeCoat.DUST)
			expect(strength > normal).to.equal(true)
		end)
		it("is gone with no grime left", function()
			local dry = Color3.fromRGB(250, 248, 240)
			expect(GrimeCoat.mix(dry, 0, true)).to.equal(dry)
		end)
	end)

	describe("true brown (trueBrown)", function()
		-- brown: red over green over blue, and well away from grey (the drab was 0.23 saturated, the dust 0.21)
		local function isBrown(c: Color3, least: number): boolean
			local _, saturation = c:ToHSV()
			return c.R > c.G and c.G > c.B and saturation >= least
		end
		local WHITE = Color3.fromRGB(250, 248, 240)
		local ORANGE = Color3.fromRGB(235, 167, 102)
		local GREY = Color3.fromRGB(163, 171, 182)
		local BLACK = Color3.fromRGB(46, 44, 54)

		it("gives every shade the mud is built in a true brown", function()
			for _, hex in { "5A4632", "735A43", "6B6252", "7E735F", "877B6A" } do
				local to = GrimeCoat.pieceBrown(Color3.fromHex(hex))
				expect(to).to.be.ok()
				expect(isBrown(to, 0.55)).to.equal(true)
				expect(GrimeCoat.pieceBrown(to)).to.equal(nil) -- a second pass changes nothing
			end
		end)
		it("finds a shade rounded as the model files store it", function()
			expect(GrimeCoat.pieceBrown(Color3.new(0.4196, 0.3843, 0.3216))).to.be.ok()
		end)
		it("leaves a colour that is not mud alone", function()
			expect(GrimeCoat.pieceBrown(ORANGE)).to.equal(nil)
		end)
		it("keeps orange fur a warm brown under the film, at every level", function()
			for level = 1, 4 do
				local amount = GrimeCoat.amount(level, 0, 0.5, level == 4, true)
				expect(isBrown(GrimeCoat.filmed(ORANGE, amount, level == 4, true), 0.22)).to.equal(
					true
				)
			end
		end)
		-- Cotton, Snowdrop, Domino and Seashell: at levels 1 to 3 a beige coat was 0.24 to 0.28 saturated (issue 4628)
		it("keeps white fur a dirty white, not beige, with a warm tint and never grey", function()
			for _, hex in { "FBF7F1", "EEF4F6", "F7F1E6", "F4EEF6" } do
				local dry = Color3.fromHex(hex)
				for level = 1, 4 do
					local amount = GrimeCoat.amount(level, 0, 0.5, level == 4, true)
					local c = GrimeCoat.filmed(dry, amount, level == 4, true)
					local _, saturation, value = c:ToHSV()
					expect(isBrown(c, 0.1)).to.equal(true)
					expect(saturation <= (if level == 4 then 0.22 else 0.16)).to.equal(true)
					expect(value >= (if level == 4 then 0.75 else 0.84)).to.equal(true)
				end
			end
		end)
		it("lets grey and black fur keep more of their own colour", function()
			for _, dry in { GREY, BLACK } do
				local before = GrimeCoat.filmed(dry, 0.5, false, false)
				local after = GrimeCoat.filmed(dry, 0.5, false, true)
				expect(math.abs(after.G - dry.G) < math.abs(before.G - dry.G)).to.equal(true)
			end
		end)
		it("keeps a pale mint and a pale lilac cat their own colour, not tan", function()
			local mint = GrimeCoat.filmed(Color3.fromRGB(168, 230, 207), 0.5, false, true)
			expect(mint.G > mint.R and mint.G > mint.B).to.equal(true)
			local lilac = GrimeCoat.filmed(Color3.fromRGB(222, 205, 240), 0.35, false, true)
			expect(lilac.B > lilac.G).to.equal(true)
		end)
		it("still darkens more the dirtier the cat", function()
			local last = math.huge
			for level = 1, 4 do
				local amount = GrimeCoat.amount(level, 0, 0.5, level == 4, true)
				local c = GrimeCoat.filmed(WHITE, amount, level == 4, true)
				expect(c.R + c.G + c.B < last).to.equal(true)
				last = c.R + c.G + c.B
			end
		end)
		it("changes nothing with the switch off or no film", function()
			expect(GrimeCoat.filmed(GREY, 0.5, true, false)).to.equal(
				GrimeCoat.mix(GREY, 0.5, true)
			)
			expect(GrimeCoat.filmed(WHITE, 0, false, true)).to.equal(WHITE)
		end)
	end)

	describe("fading", function()
		it("follows a helper's bar over the mud's stretch", function()
			expect(GrimeCoat.helperShare(0)).to.equal(1)
			expect(GrimeCoat.helperShare(1)).to.equal(0)
			local mid = GrimeCoat.helperShare(0.5)
			expect(mid > 0 and mid < 1).to.equal(true)
			expect(GrimeCoat.helperShare("bad")).to.equal(1)
		end)
		it("eases the tub film to its new share", function()
			expect(BrushShine.grimeAt(1, 0, 0)).to.equal(1)
			local mid = BrushShine.grimeAt(1, 0, BrushShine.GRIME_SECONDS / 2)
			expect(mid > 0 and mid < 1).to.equal(true)
			expect(BrushShine.grimeAt(1, 0, BrushShine.GRIME_SECONDS)).to.equal(0)
		end)
	end)
end
