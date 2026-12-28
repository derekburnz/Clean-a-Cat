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

	describe("deep brown on brown fur (deepBrown)", function()
		-- CIE76, the colour difference issue 4899 measured: under about 10 two browns read as one
		local function lab(c: Color3): (number, number, number)
			local function lin(v: number): number
				return if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
			end
			local r, g, b = lin(c.R), lin(c.G), lin(c.B)
			local function f(t: number): number
				return if t > 0.008856 then t ^ (1 / 3) else 7.787 * t + 16 / 116
			end
			local x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047)
			local y = f(0.2126 * r + 0.7152 * g + 0.0722 * b)
			local z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883)
			return 116 * y - 16, 500 * (x - y), 200 * (y - z)
		end
		local function apart(a: Color3, b: Color3): number
			local l1, a1, b1 = lab(a)
			local l2, a2, b2 = lab(b)
			return math.sqrt((l1 - l2) ^ 2 + (a1 - a2) ^ 2 + (b1 - b2) ^ 2)
		end

		-- Every dirty cat the game has, from its model file: its main fur and the shades its mud is built in. A
		-- .model.json file is a ModuleScript returning its table in cloudcheck; in Studio it is a Model, and there the
		-- cases that need the files have nothing to read.
		type Cat = { name: string, fur: Color3, mud: { [string]: Color3 } }
		local NOT_FUR = {
			"_Mud%d+$",
			"_Tangle%d*$",
			"_Fluff%d*$",
			"_Claw%d*$",
			"_Lather%d*$",
			"_Eye%d*$",
			"_Prop",
		}
		local function catOf(name: string, data: any): Cat
			local coat: { any } = {}
			local mud: { [string]: Color3 } = {}
			local function walk(node: any, muddy: boolean, fur: boolean)
				local props = node.properties or {}
				if props.Size and props.Color then
					local c, size = props.Color, props.Size
					local color = Color3.new(c[1], c[2], c[3])
					if muddy then
						mud[color:ToHex()] = color
					elseif fur then
						table.insert(coat, { color = color, fill = size[1] * size[2] * size[3] })
					end
				end
				for _, child in node.children or {} do
					local childFur = fur
					if child.className == "Model" then
						for _, pattern in NOT_FUR do
							childFur = childFur and string.find(child.name, pattern) == nil
						end
					end
					local childMud = child.className == "Model"
						and string.find(child.name, "_Mud%d+$") ~= nil
					walk(child, muddy or childMud, childFur)
				end
			end
			walk(data, false, true)
			return { name = name, fur = GrimeCoat.mainFur(coat), mud = mud }
		end
		local cats: { Cat } = {}
		local assets: any = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
		for _, file in if assets then assets:GetChildren() else {} do
			local name = string.match(file.Name, "^CleanACat_Cat_(%a+)_Dirty_Sit%.model$")
			if name and file:IsA("ModuleScript") then
				table.insert(cats, catOf(name, require(file) :: any))
			end
		end
		local models = assets and assets:FindFirstChild("CleanACat_Cat_Cocoa_Dirty_Sit") ~= nil

		-- the names of the cats with a mud piece nearer than `least` to their fur as `look` shows it
		local function hidden(least: number, on: boolean, look: (Color3) -> Color3): string
			local names: { string } = {}
			for _, cat in cats do
				local deep = on and GrimeCoat.brownFur(cat.fur)
				local near = math.huge
				for _, shade in cat.mud do
					local brown = GrimeCoat.pieceBrown(shade, deep) or shade
					near = math.min(near, apart(look(cat.fur), brown))
				end
				if near < least then
					table.insert(names, cat.name)
				end
			end
			table.sort(names)
			return table.concat(names, " ")
		end
		local function bare(fur: Color3): Color3
			return fur
		end
		local function filmedAt(level: number): (Color3) -> Color3
			return function(fur: Color3): Color3
				return GrimeCoat.filmed(
					fur,
					GrimeCoat.amount(level, 0.3, 0.5, false, true),
					false,
					true
				)
			end
		end

		if not models then
			it("finds every cat's main fur and mud", function()
				expect(#cats > 100).to.equal(true)
				for _, cat in cats do
					expect(cat.fur).to.be.ok()
					expect(next(cat.mud)).to.be.ok()
				end
			end)
			it("shows every mud piece on every cat's own fur, by 15 or more", function()
				expect(hidden(15, true, bare)).to.equal("")
				expect(hidden(15, false, bare)).to.equal("Acorn Bean Bramble Cocoa Fudge Hazel")
			end)
			it("shows it under the film too at levels 1 to 3", function()
				for level = 1, 3 do
					expect(hidden(13, true, filmedAt(level))).to.equal("")
				end
				expect(hidden(13, false, filmedAt(1))).to.equal(
					"Acorn Bean Bramble Cocoa Fudge Hazel Waffle"
				)
			end)
			it("changes only the seven brown cats", function()
				local names: { string } = {}
				for _, cat in cats do
					if GrimeCoat.brownFur(cat.fur) then
						table.insert(names, cat.name)
					end
				end
				table.sort(names)
				expect(table.concat(names, " ")).to.equal(
					"Acorn Bean Bramble Cocoa Fudge Hazel Waffle"
				)
			end)
		end
		it("is a true brown, never grey, for every shade the mud is built in", function()
			for _, pair in GrimeCoat.PIECE_BROWN do
				local to = GrimeCoat.pieceBrown(pair.from, true)
				expect(to).to.be.ok()
				local _, saturation = to:ToHSV()
				expect(to.R > to.G and to.G > to.B and saturation >= 0.55).to.equal(true)
				expect(GrimeCoat.pieceBrown(to)).to.equal(nil) -- a second pass changes nothing
				expect(GrimeCoat.pieceBrown(to, true)).to.equal(nil)
			end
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
