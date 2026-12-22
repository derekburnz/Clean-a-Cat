--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local AdventRules = require(Shared:WaitForChild("AdventRules"))
	local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
	local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
	local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
	local RoofLookRules = require(Shared:WaitForChild("RoofLookRules"))
	local ThemeInsideRules = require(Shared:WaitForChild("ThemeInsideRules"))

	local THEME = PassWearRules.THEME

	-- a pass owning the spa looks `looks`, wearing `wear`, seen with the roofs
	local function view(looks: { string }, wear: { [string]: string }?): CatPassRules.Pass
		local pass = CatPassRules.clean(nil)
		for _, id in looks do
			pass.items[`theme:{id}`] = true
		end
		pass.wear = wear or {}
		return PassWearRules.withRoofs(pass, true)
	end
	local function worn(pass: CatPassRules.Pass): { [string]: string }
		return PassWearRules.wornAll(pass, THEME, true)
	end

	describe("RoofLookRules", function()
		it(
			"has a roof look for every look that hangs something, and an overhead or own pieces",
			function()
				for _, roof in RoofLookRules.ROOFS do
					expect(PassWearRules.known(THEME, roof.base)).to.equal(true)
					expect(PassWearRules.known(THEME, roof.id)).to.equal(true)
					expect(#roof.id <= 32).to.equal(true) -- CatPassRules keeps no longer text
					expect(PassWearRules.NAMES[roof.id]).to.equal(roof.name)
					expect(PassWearRules.slotOf(THEME, roof.id, true)).to.equal("themeRoof")
					expect(ThemeInsideRules.overhead(roof.base) ~= nil).to.equal(not roof.own)
					-- split: the look hangs nothing, its roof look does
					expect(ThemeInsideRules.overhead(roof.base, true)).to.equal(nil)
					expect(ThemeInsideRules.overhead(roof.id, true)).to.equal(
						ThemeInsideRules.overhead(roof.base)
					)
				end
				for base in ThemeInsideRules.OVERHEADS do
					expect(RoofLookRules.of(base) ~= nil).to.equal(true)
				end
				expect(RoofLookRules.get("SnowyRoof")).to.equal(nil)
			end
		)

		it("tells ceiling pieces from side banners, and the middle piece from the rail", function()
			expect(RoofLookRules.isCeiling(Vector3.new(-20.8, 15.5, 4.9))).to.equal(true)
			expect(RoofLookRules.isCeiling(Vector3.new(23.9, 8, 4.2))).to.equal(false)
			local ball = Vector3.new(2.3, 2.3, 2.3)
			expect(RoofLookRules.isCentre(Vector3.new(0, 13.9, 0), ball)).to.equal(true)
			expect(RoofLookRules.isCentre(Vector3.new(6.4, 14.4, 0), ball)).to.equal(false)
			expect(RoofLookRules.isCentre(Vector3.new(0, 16.2, 0), Vector3.new(47.6, 0.6, 0.34))).to.equal(
				false
			)
		end)
	end)

	describe("roofs worn on their own (roofSplit)", function()
		it("gives a look's owner its roof, and no one else", function()
			local pass = view({ "Diamonds" })
			expect(PassWearRules.owns(pass, THEME, "DiamondsRoof")).to.equal(true)
			expect(PassWearRules.owns(pass, THEME, "MintRoof")).to.equal(false)
			expect(PassWearRules.set(pass, THEME, "MintRoof", true)).to.equal(false)
			-- the save's own items never get one
			local plain = CatPassRules.clean(nil)
			plain.items["theme:Diamonds"] = true
			PassWearRules.withRoofs(plain, true)
			expect(plain.items["theme:DiamondsRoof"]).to.equal(nil)
			-- nothing to hang with overheadLooks off, but the CatPass looks keep theirs
			plain.items["theme:Mint"] = true
			local less = PassWearRules.withRoofs(plain, false)
			expect(PassWearRules.owns(less, THEME, "DiamondsRoof")).to.equal(false)
			expect(PassWearRules.owns(less, THEME, "MintRoof")).to.equal(true)
		end)

		it("hangs one set for an old save that wore several", function()
			local all = { "Diamonds", "LitTree", "SnowyRoof", "GingerbreadCounter" }
			local wear = { theme = "Diamonds", themeHoliday = "LitTree", themeRoof = "SnowyRoof" }
			expect(worn(view(all, wear)).themeRoof).to.equal("SnowyRoof")
			local walls = { theme = "Diamonds", themeHoliday = "LitTree" }
			expect(worn(view(all, walls)).themeRoof).to.equal("DiamondsRoof")
			expect(worn(view(all, { themeHoliday = "LitTree" })).themeRoof).to.equal("LitTreeRoof")
			expect(worn(view(all, { themeCounter = "GingerbreadCounter" })).themeRoof).to.equal(
				"GingerbreadCounterRoof"
			)
			-- an older save's one pick, kept under the kind's own key
			expect(worn(view(all, { theme = "SnowyRoof" })).themeRoof).to.equal("SnowyRoof")
		end)

		it("leaves the roof as it is when the wallpaper changes or comes off", function()
			local pass = view({ "Diamonds", "Mint" }, { theme = "Diamonds" })
			expect(PassWearRules.set(pass, THEME, "Mint", true)).to.equal(true)
			expect(worn(pass).theme).to.equal("Mint")
			expect(worn(pass).themeRoof).to.equal("DiamondsRoof")
			expect(PassWearRules.set(pass, THEME, PassWearRules.NONE, true)).to.equal(true)
			expect(worn(pass).theme).to.equal(nil)
			expect(worn(pass).themeRoof).to.equal("DiamondsRoof")
		end)

		it("takes a roof off for good, and swaps it with Snowy roof", function()
			local pass = view({ "Diamonds", "SnowyRoof" }, { theme = "Diamonds" })
			local off = PassWearRules.offAsk(THEME, "DiamondsRoof")
			expect(off).to.equal("none_roof")
			expect(PassWearRules.set(pass, THEME, off, true)).to.equal(true)
			expect(worn(pass).themeRoof).to.equal(nil)
			expect(worn(pass).theme).to.equal("Diamonds")
			expect(PassWearRules.set(pass, THEME, off, true)).to.equal(false)
			-- still off after a save and load
			local again = CatPassRules.clean(pass)
			expect(worn(PassWearRules.withRoofs(again, true)).themeRoof).to.equal(nil)
			expect(PassWearRules.set(pass, THEME, "SnowyRoof", true)).to.equal(true)
			expect(worn(pass).themeRoof).to.equal("SnowyRoof")
			expect(PassWearRules.set(pass, THEME, "DiamondsRoof", true)).to.equal(true)
			expect(worn(pass).themeRoof).to.equal("DiamondsRoof")
		end)

		it("changes nothing for a save seen with the switch off", function()
			local pass = CatPassRules.clean(nil)
			pass.items["theme:Diamonds"] = true
			pass.wear = { theme = "Diamonds", themeRoof = "DiamondsRoof" }
			expect(worn(pass).theme).to.equal("Diamonds")
			expect(worn(pass).themeRoof).to.equal(nil)
		end)

		it("shows owned roofs in the Roof tab, on or to use, and never a locked one", function()
			local pass = view({ "Diamonds", "Mint", AdventRules.STAR }, { theme = "Diamonds" })
			local state = PassWearRules.cleanState(PassWearRules.state(pass, nil, true))
			local tiles = {
				theme = CosmeticsViewRules.tiles(THEME, state, false, nil, true),
			}
			local roofs = CosmeticsViewRules.tilesOf(tiles, "decor:roof", true)
			expect(#roofs).to.equal(2)
			expect(roofs[1].id).to.equal("DiamondsRoof")
			expect(roofs[1].state).to.equal("on")
			expect(roofs[1].icon).to.equal("RoofDiamonds")
			expect(roofs[2].state).to.equal("owned")
			expect(CosmeticsViewRules.ownedCount(state)).to.equal(3)
			for _, tile in CosmeticsViewRules.tiles(THEME, nil, false, nil, true) do
				expect(PassWearRules.isRoof(THEME, tile.id)).to.equal(false)
			end
		end)
	end)
end
