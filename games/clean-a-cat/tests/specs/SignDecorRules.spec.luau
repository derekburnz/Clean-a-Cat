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
				local ids = SignDecorRules.decor(
					{ SpaSign1 = true },
					{
						"LitTree",
						"SantaHat",
						"Wreath",
						"GingerbreadCounter",
						"Jingle",
						"StringLights",
						"SnowyRoof",
					}
				)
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
	end)
end
