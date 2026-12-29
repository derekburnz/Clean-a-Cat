--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
	local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
	local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
	local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
	local ThemeInsideRules = require(Shared:WaitForChild("ThemeInsideRules"))
	local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))

	describe("PatternLookRules (patternLooks, issue 2997)", function()
		it(
			"gives every solid wall look a sign skin of its own, kept apart from the pattern skins (frontLooks, issue 3033)",
			function()
				for item, sign in PatternLookRules.FRONT_SIGNS do
					expect(PassWearRules.known(PassWearRules.THEME, item)).to.equal(true)
					expect(ThemeOutsideRules.palette(item) ~= nil).to.equal(true)
					expect(PatternLookRules.SIGNS[item]).to.equal(nil)
					expect(sign.kind).to.equal("dots")
					expect(PatternLookRules.anySign(item, true)).to.equal(sign)
					expect(PatternLookRules.anySign(item, false)).to.equal(nil)
				end
				expect(PatternLookRules.anySign("CandyStripes", false)).to.equal(
					PatternLookRules.SIGNS.CandyStripes
				)
				expect(PatternLookRules.anySign(nil, true)).to.equal(nil)
				expect(PatternLookRules.anySign("Wreath", true)).to.equal(nil)
			end
		)
		it(
			"lists each look once, with a letter of its own, a name, a paper, a palette and a sign skin",
			function()
				local codes: { [string]: boolean } = {}
				for _, look in PatternLookRules.LOOKS do
					expect(codes[look.code]).to.equal(nil)
					codes[look.code] = true
					expect(#look.code).to.equal(1)
					expect(look.price > 0).to.equal(true)
					expect(PassWearRules.known(PassWearRules.THEME, look.id)).to.equal(true)
					expect(PassWearRules.isPattern(PassWearRules.THEME, look.id)).to.equal(true)
					expect(PassWearRules.NAMES[look.id]).to.equal(look.name)
					expect(ThemeInsideRules.wallColor(look.id) ~= nil).to.equal(true)
					expect(ThemeInsideRules.decor(look.id)).to.equal("pattern")
					expect(ThemeOutsideRules.palette(look.id) ~= nil).to.equal(true)
					expect(PatternLookRules.sign(look.id) ~= nil).to.equal(true)
				end
				expect(PatternLookRules.sign("BubbleWallpaper") ~= nil).to.equal(true)
				expect(PatternLookRules.sign("Mint")).to.equal(nil)
				expect(PatternLookRules.sign(nil)).to.equal(nil)
				expect(PassWearRules.isPattern(PassWearRules.THEME, "Mint")).to.equal(false)
			end
		)

		it(
			"keeps bought looks as letters, never twice, and keeps letters it does not know",
			function()
				local wear: { [string]: string } = { theme = "Mint", patOwn = "Z" }
				expect(#PatternLookRules.owned(wear)).to.equal(0)
				expect(PatternLookRules.give(wear, "Diamonds")).to.equal(true)
				expect(PatternLookRules.give(wear, "Diamonds")).to.equal(false)
				expect(PatternLookRules.give(wear, "Nope")).to.equal(false)
				expect(PatternLookRules.give(wear, "CandyStripes")).to.equal(true)
				expect(wear.patOwn).to.equal("ZDS")
				expect(table.concat(PatternLookRules.owned(wear), ",")).to.equal(
					"CandyStripes,Diamonds"
				)
				expect(wear.theme).to.equal("Mint")
				expect(#PatternLookRules.owned(nil)).to.equal(0)
				expect(#PatternLookRules.owned({ patOwn = 5 })).to.equal(0)
			end
		)

		it("sells only a known look not owned yet, for enough coins", function()
			local wear: { [string]: string } = {}
			expect(PatternLookRules.canBuy(wear, 999, "CandyStripes")).to.equal(
				"1 more coins for the Candy stripes"
			)
			expect(PatternLookRules.canBuy(wear, 1000, "CandyStripes")).to.equal(nil)
			expect(PatternLookRules.canBuy(wear, "lots", "CandyStripes")).to.equal(
				"1000 more coins for the Candy stripes"
			)
			expect(PatternLookRules.within(999)).to.equal(0)
			expect(PatternLookRules.within(2500)).to.equal(6)
			expect(PatternLookRules.within(nil)).to.equal(0)
			expect(PatternLookRules.canBuy(wear, 1e9, "Mint")).to.equal("Can't buy that")
			PatternLookRules.give(wear, "CandyStripes")
			expect(PatternLookRules.canBuy(wear, 1e9, "CandyStripes")).to.equal(
				"You have it already"
			)
		end)

		it("sells the six of moreWalls only while that switch is on (issue 5199)", function()
			local function off(_flag: string): boolean
				return false
			end
			local function more(flag: string): boolean
				return flag == PatternLookRules.MORE_FLAG
			end
			local six = 0
			for _, look in PatternLookRules.LOOKS do
				if look.flag ~= nil then
					six += 1
					expect(PatternLookRules.sold(look.id, off)).to.equal(false)
				else
					expect(PatternLookRules.sold(look.id, off)).to.equal(true)
				end
				expect(PatternLookRules.sold(look.id, more)).to.equal(true)
			end
			expect(six).to.equal(6)
			expect(PatternLookRules.sold("Mint", more)).to.equal(false)
			expect(PatternLookRules.sold(nil, more)).to.equal(false)
			-- with the switch off a locked one is not listed, and one a player has still is, to wear
			local function states(patOwn: string): { [string]: string }
				local pass =
					PassWearRules.withPatterns({ items = {}, wear = { patOwn = patOwn } } :: any)
				local out: { [string]: string } = {}
				for _, tile in
					CosmeticsViewRules.tiles("theme", PassWearRules.state(pass), false, nil, true)
				do
					out[tile.id] = tile.state
				end
				return out
			end
			expect(states("").Hearts).to.equal(nil)
			expect(states("").Diamonds).to.equal("locked")
			expect(states("H").Hearts).to.equal("owned")
			expect(states("H").Fish).to.equal(nil)
		end)

		it("keeps every letter through the save's own cleaning, as an older server does", function()
			local wear: { [string]: string } = { theme = "Hearts" }
			for _, look in PatternLookRules.LOOKS do
				expect(PatternLookRules.give(wear, look.id)).to.equal(true)
			end
			local pass = CatPassRules.clean({ wear = wear })
			expect(pass.wear.patOwn).to.equal(wear.patOwn)
			expect(pass.wear.theme).to.equal("Hearts")
			-- a look this build does not know: plain walls, and the pick stays saved
			pass.wear.theme = "NotYet"
			local view = PassWearRules.withPatterns(pass)
			expect(PassWearRules.worn(view, PassWearRules.THEME, true)).to.equal(nil)
			expect(pass.wear.theme).to.equal("NotYet")
		end)

		it("lets a bought look be worn only through the pattern view", function()
			local pass = { items = {}, wear = { patOwn = "W" } } :: any
			expect(PassWearRules.set(pass, PassWearRules.THEME, "PawPrints")).to.equal(false)
			local view = PassWearRules.withPatterns(pass)
			expect(PassWearRules.set(view, PassWearRules.THEME, "PawPrints")).to.equal(true)
			expect(pass.wear.theme).to.equal("PawPrints") -- the view's wear is the pass's own
			expect(PassWearRules.set(view, PassWearRules.THEME, "Diamonds")).to.equal(false) -- not bought
			expect(pass.items["theme:PawPrints"]).to.equal(nil) -- the record never gets it
		end)

		it(
			"shows locked looks with their coin price only with the switch on, and asks to buy them",
			function()
				local function find(
					tiles: { CosmeticsViewRules.Tile },
					id: string
				): CosmeticsViewRules.Tile?
					for _, tile in tiles do
						if tile.id == id then
							return tile
						end
					end
					return nil
				end
				expect(find(CosmeticsViewRules.tiles("theme", nil, false), "CandyStripes")).to.equal(
					nil
				)
				local tile =
					find(CosmeticsViewRules.tiles("theme", nil, false, nil, true), "CandyStripes")
				expect(tile ~= nil).to.equal(true)
				local t = tile :: CosmeticsViewRules.Tile
				expect(t.state).to.equal("locked")
				expect(t.from).to.equal(PatternLookRules.COIN_ICON)
				expect(t.fromText).to.equal("1000")
				expect(CosmeticsViewRules.buy(t)).to.equal("CandyStripes")
				expect(CosmeticsViewRules.ask(t)).to.equal(nil)
				expect(string.find(CosmeticsViewRules.says(t), "1000 coins", 1, true) ~= nil).to.equal(
					true
				)
				-- an owned one is worn, never bought again
				local pass =
					PassWearRules.withPatterns({ items = {}, wear = { patOwn = "S" } } :: any)
				local owned = find(
					CosmeticsViewRules.tiles("theme", PassWearRules.state(pass), false, nil, true),
					"CandyStripes"
				) :: CosmeticsViewRules.Tile
				expect(owned.state).to.equal("owned")
				expect(CosmeticsViewRules.buy(owned)).to.equal(nil)
				expect(CosmeticsViewRules.ask(owned)).to.equal("CandyStripes")
				-- a CatPass look stays a CatPass look
				local mint = find(
					CosmeticsViewRules.tiles(
						"theme",
						nil,
						false,
						nil,
						true,
						CatPassRules.SEASONS[1].startsAt
					),
					"Mint"
				) :: CosmeticsViewRules.Tile
				expect(CosmeticsViewRules.buy(mint)).to.equal(nil)
			end
		)
	end)
end
