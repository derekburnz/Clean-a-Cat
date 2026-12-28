--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local EquipNowRules = require(Shared:WaitForChild("EquipNowRules")) :: any
	local PassWearRules = require(Shared:WaitForChild("PassWearRules")) :: any

	local function state(outfits: { string }, themes: { string }, wear: { [string]: string }?)
		return PassWearRules.cleanState({
			owned = { outfit = outfits, theme = themes },
			wear = wear or {},
		})
	end

	local function ids(looks: any): string
		local out = {}
		for _, look in looks do
			table.insert(out, look.id)
		end
		return table.concat(out, ",")
	end

	describe("EquipNowRules (equipNow, issue 4186)", function()
		it("a look owned now and not before is new while it is not on", function()
			local before = state({ "Crown" }, {}, { outfit = "Crown" })
			local after = state({ "Crown", "TopHat" }, {}, { outfit = "Crown" })
			local fresh = EquipNowRules.fresh(before, after, 10)
			expect(ids(fresh)).to.equal("TopHat")
			expect(fresh[1].kind).to.equal("outfit")
			expect(fresh[1].at).to.equal(10)
		end)

		it("a look that went on by itself is not offered", function()
			local before = state({}, {}, {})
			local after = state({ "Crown" }, {}, { outfit = "Crown" })
			expect(#EquipNowRules.fresh(before, after, 0)).to.equal(0)
		end)

		it("the join's first state and a duplicate give nothing", function()
			local owned = state({ "Crown", "TopHat" }, { "Mint" }, { outfit = "Crown" })
			expect(#EquipNowRules.fresh(nil, owned, 0)).to.equal(0)
			expect(#EquipNowRules.fresh(owned, owned, 0)).to.equal(0)
			expect(#EquipNowRules.fresh(owned, nil, 0)).to.equal(0)
		end)

		it("a switch that lists many looks at once is not a prize", function()
			local all = table.clone(PassWearRules.ITEMS.outfit)
			expect(#all > EquipNowRules.BULK).to.equal(true)
			local before = state({}, { "Mint" }, { theme = "Mint" })
			local after = state(all, { "Mint" }, { outfit = all[1], theme = "Mint" })
			expect(#EquipNowRules.fresh(before, after, 0)).to.equal(0)
		end)

		it("an offer lasts the window and ends when the look is put on or gone", function()
			local worn = state({ "Crown", "TopHat" }, {}, { outfit = "Crown" })
			local looks = { { kind = "outfit", id = "TopHat", at = 10 } }
			local W = EquipNowRules.WINDOW
			expect(ids(EquipNowRules.offer(looks, worn, 10, W))).to.equal("TopHat")
			expect(ids(EquipNowRules.offer(looks, worn, 10 + W, W))).to.equal("TopHat")
			expect(#EquipNowRules.offer(looks, worn, 10 + W + 0.1, W)).to.equal(0)
			local on = state({ "Crown", "TopHat" }, {}, { outfit = "TopHat" })
			expect(#EquipNowRules.offer(looks, on, 10, W)).to.equal(0)
			expect(#EquipNowRules.offer(looks, state({ "Crown" }, {}, {}), 10, W)).to.equal(0)
			expect(#EquipNowRules.offer(looks, nil, 10, W)).to.equal(0)
		end)

		it("one tap puts on one look per slot, the newest", function()
			local worn = state(
				{ "Crown", "TopHat", "SailorHat", "Scarf" },
				{ "Mint", "Peach" },
				{ outfit = "Crown", theme = "Mint" }
			)
			local looks = {
				{ kind = "outfit", id = "TopHat", at = 1 },
				{ kind = "outfit", id = "SailorHat", at = 2 }, -- the same head slot, newer
				{ kind = "outfit", id = "Scarf", at = 3 }, -- the neck slot
				{ kind = "theme", id = "Peach", at = 4 },
			}
			local offer = EquipNowRules.offer(looks, worn, 5, 60)
			expect(ids(offer)).to.equal("SailorHat,Scarf,Peach")
			expect(#offer <= EquipNowRules.MOST).to.equal(true)
			-- the button shows the newest look itself
			expect(EquipNowRules.icon(offer)).to.equal("ThemePeach")
			expect(EquipNowRules.icon({})).to.equal(nil)
		end)

		it(
			"a spa look that comes with its roof look shows itself on the button (issue 4743)",
			function()
				local worn = state(
					{},
					{ "Wreath", "WreathRoof", "LitTree", "LitTreeRoof" },
					{ themeHoliday = "Wreath", themeRoof = "WreathRoof" }
				)
				local tree = { kind = "theme", id = "LitTree", at = 1 }
				local roof = { kind = "theme", id = "LitTreeRoof", at = 1 }
				local offer = EquipNowRules.offer({ tree, roof }, worn, 2, 60)
				expect(ids(offer)).to.equal("LitTree,LitTreeRoof")
				expect(EquipNowRules.icon(offer)).to.equal("BellsLitTree")
				-- the roof look alone is what goes on, so it shows itself
				expect(EquipNowRules.icon({ roof })).to.equal("RoofLitTree")
			end
		)

		it("a roll's reveal offers only that roll's looks", function()
			local looks = {
				{ kind = "outfit", id = "TopHat", at = 1 },
				{ kind = "outfit", id = "Scarf", at = 2 },
			}
			expect(ids(EquipNowRules.among(looks, { "Scarf", "Jingle" }))).to.equal("Scarf")
			expect(#EquipNowRules.among(looks, {})).to.equal(0)
		end)

		it("worn or dropped looks leave the list", function()
			local looks = {
				{ kind = "outfit", id = "TopHat", at = 1 },
				{ kind = "outfit", id = "Scarf", at = 2 },
			}
			local left =
				EquipNowRules.without(looks, { { kind = "outfit", id = "TopHat", at = 9 } })
			expect(ids(left)).to.equal("Scarf")
		end)

		it("the button says its words and the looks' names", function()
			local says = EquipNowRules.says({ { kind = "outfit", id = "TopHat", at = 1 } })
			expect(says).to.equal("Equip now: Top hat")
		end)
	end)
end
