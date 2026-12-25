--!strict
return function()
	local AssetStashRules = require(game:GetService("ReplicatedStorage").Shared.AssetStashRules)

	describe("AssetStashRules.groupOf (catStash, #1329)", function()
		it("groups every model of a new cat under its kind", function()
			expect(AssetStashRules.groupOf("CleanACat_Cat_Biscuit")).to.equal("Biscuit")
			expect(AssetStashRules.groupOf("CleanACat_Cat_Biscuit_Dirty_Loaf")).to.equal("Biscuit")
			expect(AssetStashRules.groupOf("CleanACat_Cat_Mocha_Loaf_Lite")).to.equal("Mocha")
		end)
		it("keeps the first cats and every other model in Assets", function()
			expect(AssetStashRules.groupOf("CleanACat_Cat_Suds")).to.equal(nil)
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

	describe("AssetStashRules (stashMore, #4354)", function()
		local CatRules = require(game:GetService("ReplicatedStorage").Shared.CatRules)
		local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)
		local function switches(on: { string }): (string) -> boolean
			return function(flag: string): boolean
				return table.find(on, flag) ~= nil
			end
		end
		it("keeps the first ten specials and Starcoat back only with its own switch", function()
			for _, name in CatRules.SPECIAL_CATS do
				expect(AssetStashRules.isCatKind(name)).to.equal(true)
				expect(AssetStashRules.isOn(name, switches({ "catStash" }))).to.equal(false)
				expect(AssetStashRules.isOn(name, switches({ "catStash", "stashMore" }))).to.equal(
					true
				)
			end
			expect(AssetStashRules.groupOf("CleanACat_Cat_Moonstag_Sit_Lite")).to.equal("Moonstag")
			expect(AssetStashRules.isOn("Biscuit", switches({ "catStash" }))).to.equal(true)
			expect(AssetStashRules.isOn("Biscuit", switches({ "stashMore" }))).to.equal(false)
		end)
		it("never brings back what only the server clones", function()
			for _, name in
				{
					SpaLayout.RING_ASSET,
					SpaLayout.INSIDE_ASSET,
					SpaLayout.WINTER_ASSET,
					"CleanACat_Theme_WreathOverhead",
					"CleanACat_Theme_Mint",
				}
			do
				expect(AssetStashRules.groupOf(name)).to.equal(name)
				expect(AssetStashRules.isServerOnly(name)).to.equal(true)
				expect(AssetStashRules.isOn(name, switches({ "catStash" }))).to.equal(false)
			end
			expect(AssetStashRules.isServerOnly("Moonstag")).to.equal(false)
			expect(AssetStashRules.isServerOnly("CleanACat_Build_FrontGarden")).to.equal(false)
		end)
		it(
			"never brings back the town's stands and their snow, but keeps the code stall (#4393)",
			function()
				for _, name in
					{
						"CleanACat_Prop_Leaderboards",
						"CleanACat_Prop_LeaderboardsWide",
						"CleanACat_Prop_LeaderboardsWideWinter",
						"CleanACat_Prop_TravelStall",
						"CleanACat_Prop_GroupStand",
						"CleanACat_Prop_FreePetStand",
						"CleanACat_Prop_FreePetSign",
						"CleanACat_Prop_CodeStallWinter",
					}
				do
					expect(AssetStashRules.groupOf(name)).to.equal(name)
					expect(AssetStashRules.isServerOnly(name)).to.equal(true)
					expect(AssetStashRules.isOn(name, switches({ "catStash" }))).to.equal(false)
					expect(AssetStashRules.isOn(name, switches({ "catStash", "stashMore" }))).to.equal(
						true
					)
				end
				expect(AssetStashRules.groupOf("CleanACat_Prop_CodeStall")).to.equal(nil)
			end
		)
		it("keeps what a client clones in Assets: the rooms and doors of a build scene", function()
			for _, name in
				{ "CleanACat_Area_VipRoom", "CleanACat_Area_HotelPlay", "CleanACat_Area_WashRoom" }
			do
				expect(AssetStashRules.groupOf(name)).to.equal(nil)
			end
		end)
		it("holds the four street backdrops as one group", function()
			for _, name in
				{
					"CleanACat_Area_Backdrop",
					SpaLayout.BIG_BACKDROP_ASSET,
					SpaLayout.WIDE_BACKDROP_ASSET,
					SpaLayout.INSIDE_BACKDROP_ASSET,
				}
			do
				expect(AssetStashRules.groupOf(name)).to.equal(AssetStashRules.BACKDROP_GROUP)
			end
			expect(AssetStashRules.isServerOnly(AssetStashRules.BACKDROP_GROUP)).to.equal(false)
		end)
		it("passes over the Cat Index in a save, and nothing else", function()
			local save = {
				index = { Cosmo = { washed = true } },
				indexMarks = { Aurora = true },
				residents = { { name = "Pepper" } },
				bench = { { kind = "Latte" } },
				hotel = { stays = { ["1"] = { kind = "Djinn" } } },
			}
			local found: { [string]: boolean } = {}
			AssetStashRules.kindsIn(save, true, found)
			expect(found.Cosmo).to.equal(nil)
			expect(found.Aurora).to.equal(nil)
			expect(found.Pepper and found.Latte and found.Djinn).to.equal(true)
			AssetStashRules.kindsIn(save, false, found)
			expect(found.Cosmo and found.Aurora).to.equal(true)
		end)
	end)

	describe("AssetStashRules.idle (stashBack, #4355)", function()
		it(
			"names the cats unused for BACK_AFTER seconds, longest first, a few at a time",
			function()
				local now = 10000
				local late = now - AssetStashRules.BACK_AFTER
				local used = {
					Biscuit = late,
					Pepper = late - 50,
					Cosmo = late + 1,
					Latte = late - 10,
					CleanACat_Build_FrontGarden = 0,
				}
				local list = AssetStashRules.idle(used, now, 2)
				expect(#list).to.equal(2)
				expect(list[1]).to.equal("Pepper")
				expect(list[2]).to.equal("Latte")
				expect(#AssetStashRules.idle(used, now, 9)).to.equal(3)
				expect(#AssetStashRules.idle({}, now, 9)).to.equal(0)
			end
		)
	end)
end
