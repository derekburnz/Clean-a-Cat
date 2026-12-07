--!strict
return function()
	local AssetStashRules = require(game:GetService("ReplicatedStorage").Shared.AssetStashRules)

	describe("AssetStashRules.groupOf (catStash, #1329)", function()
		it("groups every model of a new cat under its kind", function()
			expect(AssetStashRules.groupOf("CleanACat_Cat_Biscuit")).to.equal("Biscuit")
			expect(AssetStashRules.groupOf("CleanACat_Cat_Biscuit_Dirty_Loaf")).to.equal("Biscuit")
			expect(AssetStashRules.groupOf("CleanACat_Cat_Mocha_Loaf_Lite")).to.equal("Mocha")
		end)
		it("keeps the first cats, the specials and every other model in Assets", function()
			expect(AssetStashRules.groupOf("CleanACat_Cat_Suds")).to.equal(nil)
			expect(AssetStashRules.groupOf("CleanACat_Cat_Moonstag_Dirty")).to.equal(nil)
			expect(AssetStashRules.groupOf("CleanACat_Cat_Patches_Sit")).to.equal(nil)
			expect(AssetStashRules.groupOf("CleanACat_Prop_BuildBoard")).to.equal(nil)
			expect(AssetStashRules.groupOf("CleanACat_Area_GardenBuilding")).to.equal(nil)
		end)
		it("stashes each Build piece on its own", function()
			expect(AssetStashRules.groupOf("CleanACat_Build_FrontGarden")).to.equal(
				"CleanACat_Build_FrontGarden"
			)
		end)
		it("knows the 20 moreCats kinds, the 8 newCoats ones and the 60 of catVariants", function()
			expect(#AssetStashRules.CAT_KINDS).to.equal(88)
			expect(AssetStashRules.isCatKind("Wisp")).to.equal(true)
			-- catVariants' 60 (issue 1887): every one of them, the two special cats too
			local CatRules = require(game:GetService("ReplicatedStorage").Shared.CatRules)
			for _, names in CatRules.VARIANT_ROSTER do
				for _, name in names do
					expect(AssetStashRules.isCatKind(name)).to.equal(true)
				end
			end
			for _, name in CatRules.VARIANT_SPECIALS do
				expect(AssetStashRules.isCatKind(name)).to.equal(true)
			end
			expect(AssetStashRules.groupOf("CleanACat_Cat_HarvestMoon_Dirty_Sit")).to.equal(
				"HarvestMoon"
			)
			expect(AssetStashRules.isCatKind("Cosmo")).to.equal(true)
			expect(AssetStashRules.isCatKind("Suds")).to.equal(false)
		end)
	end)
end
