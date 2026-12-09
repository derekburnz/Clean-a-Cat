--!strict
return function()
	local SignDecorRules = require(game:GetService("ReplicatedStorage").Shared.SignDecorRules)

	describe("SignDecorRules (signDecor, issue 2580)", function()
		it("reads the Spa Sign tier from the finished stations", function()
			expect(SignDecorRules.tier(nil)).to.equal(0)
			expect(SignDecorRules.tier("x")).to.equal(0)
			expect(SignDecorRules.tier({})).to.equal(0)
			expect(SignDecorRules.tier({ SpaSign1 = true })).to.equal(1)
			expect(SignDecorRules.tier({ SpaSign1 = true, SpaSign2 = true })).to.equal(2)
			expect(SignDecorRules.tier({ SpaSign1 = true, SpaSign2 = true, SpaSign3 = true })).to.equal(
				3
			)
			expect(SignDecorRules.tier({ SpaSign3 = "yes" })).to.equal(0)
		end)

		it("gives flowers for any tier, neon for tier 2 and gold for tier 3, never both", function()
			expect(#SignDecorRules.decor({}, {})).to.equal(0)
			expect(table.concat(SignDecorRules.decor({ SpaSign1 = true }, {}), ",")).to.equal(
				"Flowers"
			)
			expect(
				table.concat(SignDecorRules.decor({ SpaSign1 = true, SpaSign2 = true }, {}), ",")
			).to.equal("Flowers,Neon")
			expect(
				table.concat(
					SignDecorRules.decor({ SpaSign1 = true, SpaSign2 = true, SpaSign3 = true }, {}),
					","
				)
			).to.equal("Flowers,Gold")
		end)

		it(
			"adds a trim for each owned Winter Bells look, in the fixed order, and ignores the rest",
			function()
				local ids = SignDecorRules.decor({ SpaSign1 = true }, {
					"LitTree",
					"SantaHat",
					"Wreath",
					"GingerbreadCounter",
					"Jingle",
					"StringLights",
					"SnowyRoof",
				})
				expect(table.concat(ids, ",")).to.equal("Flowers,Wreath,Lights,Icicles,Pine")
			end
		)

		it("encodes none as nil and round trips through parse", function()
			expect(SignDecorRules.encode({})).to.equal(nil)
			local ids = { "Neon", "Wreath" }
			expect(table.concat(SignDecorRules.parse(SignDecorRules.encode(ids)), ",")).to.equal(
				"Neon,Wreath"
			)
		end)

		it("parses only known ids, each once, in order, from a string", function()
			expect(table.concat(SignDecorRules.parse("Pine,Bogus,Wreath,Pine"), ",")).to.equal(
				"Wreath,Pine"
			)
			expect(#SignDecorRules.parse(nil)).to.equal(0)
			expect(#SignDecorRules.parse(5)).to.equal(0)
			expect(#SignDecorRules.parse(string.rep("Pine,", 100))).to.equal(0)
		end)

		it("names a model only for a known trim", function()
			expect(SignDecorRules.asset("Gold")).to.equal("CleanACat_Decor_SignGold")
			expect(SignDecorRules.asset("Crown")).to.equal(nil)
		end)
		it(
			"keeps the trims turned off as letters in the wear table and shows the rest (issue 2611)",
			function()
				local owned = { "Flowers", "Neon", "Wreath" }
				local wear: { [string]: string } = { theme = "Mint" }
				expect(SignDecorRules.set(wear, owned, "Wreath", false)).to.equal(true)
				expect(wear[SignDecorRules.OFF_KEY]).to.equal("W")
				expect(wear.theme).to.equal("Mint")
				expect(SignDecorRules.set(wear, owned, "Wreath", false)).to.equal(false) -- no change
				expect(SignDecorRules.set(wear, owned, "Flowers", false)).to.equal(true)
				expect(wear[SignDecorRules.OFF_KEY]).to.equal("FW")
				local shown = SignDecorRules.shown(owned, SignDecorRules.offOf(wear))
				expect(table.concat(shown, ",")).to.equal("Neon")
				expect(SignDecorRules.set(wear, owned, "Flowers", true)).to.equal(true)
				expect(SignDecorRules.set(wear, owned, "Wreath", true)).to.equal(true)
				expect(wear[SignDecorRules.OFF_KEY]).to.equal(nil)
			end
		)

		it("never toggles a trim the save does not own, and reads junk as nothing off", function()
			local wear: { [string]: string } = {}
			expect(SignDecorRules.set(wear, { "Flowers" }, "Gold", false)).to.equal(false)
			expect(wear[SignDecorRules.OFF_KEY]).to.equal(nil)
			expect(next(SignDecorRules.offOf(nil))).to.equal(nil)
			expect(next(SignDecorRules.offOf({ signOff = 5 }))).to.equal(nil)
			expect(SignDecorRules.offOf({ signOff = "PZ" }).Pine).to.equal(true)
		end)

		it("gives one tile per owned trim, on while shown, never locked, no luck chip", function()
			local tiles = SignDecorRules.tiles({ "Flowers", "Pine" }, { "Pine" })
			expect(#tiles).to.equal(2)
			expect(tiles[1].kind).to.equal("sign:Flowers")
			expect(tiles[1].state).to.equal("owned")
			expect(tiles[1].icon).to.equal("ShopBuildSpaSign1")
			expect(tiles[2].state).to.equal("on")
			expect(tiles[2].luck).to.equal(nil)
			expect(SignDecorRules.trimOfKind("sign:Pine")).to.equal("Pine")
			expect(SignDecorRules.trimOfKind("sign:Crown")).to.equal(nil)
			expect(SignDecorRules.trimOfKind("theme")).to.equal(nil)
		end)
	end)
end
