--!strict
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local LooksPackRules = require(Shared.LooksPackRules)
	local LiveFlags = require(Shared.LiveFlags)
	local PassWearRules = require(Shared.PassWearRules)
	local CatPassRules = require(Shared.CatPassRules)
	local CollectionRules = require(Shared.CollectionRules)
	local CosmeticsViewRules = require(Shared.CosmeticsViewRules)
	local Products = require(Shared.Products)
	local Remotes = require(Shared.Remotes)
	local SaleRules = require(Shared.SaleRules)
	local StoreTabRules = require(Shared.StoreTabRules)

	describe("LooksPackRules (looksPacks, issue 2361)", function()
		it("sits behind a switch that starts off, with its remote and products listed", function()
			expect(table.find(LiveFlags.KEYS, LooksPackRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[LooksPackRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, LooksPackRules.REMOTE)).to.be.ok()
			for _, key in LooksPackRules.KEYS do
				expect(Products.NONE[key]).to.equal(0)
			end
		end)

		it("costs 399 and 599 Robux and is never on the launch sale", function()
			expect(SaleRules.REGULAR_PRODUCTS.StylishPack).to.equal(199)
			expect(SaleRules.REGULAR_PRODUCTS.RoyalPack).to.equal(199)
			for _, key in LooksPackRules.KEYS do
				local regular = SaleRules.REGULAR_PRODUCTS[key]
				expect(regular >= 199 and regular <= 799).to.equal(true)
				expect(SaleRules.salePriceOf(key, regular)).to.equal(regular)
			end
		end)

		it(
			"gives two outfits and one spa look per pack, each a look the wear rules know",
			function()
				for _, pack in LooksPackRules.PACKS do
					if pack.flag ~= nil then
						continue -- (accessoryPacks) the accessory packs: their own case below
					end
					expect(#pack.outfits).to.equal(2)
					expect(#pack.themes).to.equal(1)
					for _, id in pack.outfits do
						expect(PassWearRules.isPack(PassWearRules.OUTFIT, id)).to.equal(true)
						expect(PassWearRules.asset(PassWearRules.OUTFIT, id)).to.equal(
							`CleanACat_Outfit_{id}`
						)
						expect(PassWearRules.NAMES[id]).to.be.ok()
					end
					for _, id in pack.themes do
						expect(PassWearRules.isPack(PassWearRules.THEME, id)).to.equal(true)
						expect(PassWearRules.asset(PassWearRules.THEME, id)).to.equal(
							`CleanACat_Theme_{id}`
						)
						expect(PassWearRules.NAMES[id]).to.be.ok()
					end
				end
			end
		)

		it("reads a missing or broken save field as no packs, and adds each pack once", function()
			for _, raw in { nil, 5, "x", { "Nope", 3 } } :: { any } do
				expect(#LooksPackRules.clean(raw)).to.equal(0)
			end
			local owned, isNew = LooksPackRules.add(nil, "RoyalPack")
			expect(isNew).to.equal(true)
			expect(owned[1]).to.equal("RoyalPack")
			local again, second = LooksPackRules.add(owned, "RoyalPack")
			expect(second).to.equal(false)
			expect(#again).to.equal(1)
			local _, unknown = LooksPackRules.add(owned, "Nope")
			expect(unknown).to.equal(false)
			expect(LooksPackRules.owns({ "StylishPack", "StylishPack" }, "StylishPack")).to.equal(
				true
			)
			expect(#LooksPackRules.clean({ "StylishPack", "StylishPack" })).to.equal(1)
		end)

		it(
			"prompts only with the switch on, for a pack not owned, and not twice in a few seconds",
			function()
				expect(LooksPackRules.mayPrompt(false, "StylishPack", nil, nil, 100)).to.equal(
					false
				)
				expect(LooksPackRules.mayPrompt(true, "Nope", nil, nil, 100)).to.equal(false)
				expect(LooksPackRules.mayPrompt(true, 7, nil, nil, 100)).to.equal(false)
				expect(LooksPackRules.mayPrompt(true, "StylishPack", { "StylishPack" }, nil, 100)).to.equal(
					false
				)
				expect(LooksPackRules.mayPrompt(true, "StylishPack", nil, nil, 100)).to.equal(true)
				expect(LooksPackRules.mayPrompt(true, "StylishPack", nil, 99, 100)).to.equal(false)
				expect(LooksPackRules.mayPrompt(true, "StylishPack", nil, 90, 100)).to.equal(true)
			end
		)

		it("lets a bought pack's looks be worn, and adds no luck", function()
			local pass = CatPassRules.clean(nil)
			expect(PassWearRules.owns(pass, PassWearRules.OUTFIT, "Tiara")).to.equal(false)
			local view = PassWearRules.withPacks(pass, { "RoyalPack" })
			expect(PassWearRules.owns(view, PassWearRules.OUTFIT, "Tiara")).to.equal(true)
			expect(PassWearRules.owns(view, PassWearRules.THEME, "Royal")).to.equal(true)
			expect(PassWearRules.owns(view, PassWearRules.OUTFIT, "CoolCap")).to.equal(false)
			expect(PassWearRules.set(view, PassWearRules.THEME, "Royal")).to.equal(true)
			expect(pass.wear.theme).to.equal("Royal") -- the pick lands in the save's own record
			expect(pass.items["outfit:Tiara"]).to.equal(nil) -- never written into the CatPass items
			expect(CollectionRules.count(nil, pass, nil)).to.equal(0)
		end)

		it("shows a pack look in the Looks window only once owned, with no luck chip", function()
			local function has(tiles: { any }, id: string): any
				for _, tile in tiles do
					if tile.id == id then
						return tile
					end
				end
				return nil
			end
			local none = PassWearRules.state(CatPassRules.clean(nil))
			expect(has(CosmeticsViewRules.tiles(PassWearRules.OUTFIT, none, true), "Tiara")).to.equal(
				nil
			)
			local view = PassWearRules.withPacks(CatPassRules.clean(nil), { "RoyalPack" })
			local tile = has(
				CosmeticsViewRules.tiles(PassWearRules.OUTFIT, PassWearRules.state(view), true),
				"Tiara"
			)
			expect(tile).to.be.ok()
			expect(tile.luck).to.equal(nil)
			expect(tile.icon).to.equal("OutfitTiara")
		end)

		it(
			"puts a Packs tab in the Shop only with the switch on, owned packs last and without a price",
			function()
				local function isOn(on: boolean): (string) -> boolean
					return function(flag: string): boolean
						return on and flag == LooksPackRules.FLAG
					end
				end
				local function tabbed(tabs: { any }): boolean
					for _, tab in tabs do
						if tab.id == LooksPackRules.TAB then
							return true
						end
					end
					return false
				end
				expect(tabbed(StoreTabRules.tabs(isOn(false)))).to.equal(false)
				expect(tabbed(StoreTabRules.tabs(isOn(true)))).to.equal(true)
				local input: any = {
					passes = {},
					crates = {},
					catPass = false,
					packs = {
						{ key = "StylishPack", price = 199, owned = true },
						{ key = "RoyalPack", price = 199, owned = false },
						{ key = "Nope", price = 5, owned = false },
					},
				}
				local entries = StoreTabRules.entries(LooksPackRules.TAB, input)
				expect(#entries).to.equal(2)
				expect(entries[1].key).to.equal("RoyalPack")
				expect(entries[1].kind).to.equal("pack")
				expect(entries[1].price).to.equal(199)
				expect(entries[2].owned).to.equal(true)
				expect(entries[2].price).to.equal(nil)
				input.packs = { { key = "RoyalPack", price = nil, owned = false } }
				expect(#StoreTabRules.entries(LooksPackRules.TAB, input)).to.equal(0) -- no price known: no card
				for _, entry in StoreTabRules.featuredLook(input) do
					expect(entry.kind ~= "pack").to.equal(true) -- never on Featured
				end
			end
		)

		it(
			"(accessoryPacks, issue 2995) sells the accessory packs only with both switches on",
			function()
				local function only(...: string): (string) -> boolean
					local keys = { ... }
					return function(flag: string): boolean
						return table.find(keys, flag) ~= nil
					end
				end
				expect(LooksPackRules.ACCESSORY_SHOWN_FLAG).to.equal(PassWearRules.ACCESSORY_FLAG)
				for _, key in { "AdventurePack", "DreamyPack" } do
					local pack = LooksPackRules.packOf(key) :: any
					expect(pack.flag).to.equal(LooksPackRules.ACCESSORY_FLAG)
					expect(#pack.outfits + #pack.faces + #pack.backs).to.equal(3)
					expect(#pack.themes).to.equal(0)
					expect(Products.NONE[key]).to.equal(0)
					expect(SaleRules.NO_SALE[key]).to.equal(true)
					expect(StoreTabRules.TAGS[key]).to.be.ok()
					expect(LooksPackRules.selling(key, only(LooksPackRules.FLAG))).to.equal(false)
					expect(LooksPackRules.selling(key, only(LooksPackRules.ACCESSORY_FLAG))).to.equal(
						false
					)
					-- (issue 3045) not while pets cannot show its face and back pieces
					expect(
						LooksPackRules.selling(
							key,
							only(LooksPackRules.FLAG, LooksPackRules.ACCESSORY_FLAG)
						)
					).to.equal(false)
					expect(
						LooksPackRules.selling(
							key,
							only(
								LooksPackRules.FLAG,
								LooksPackRules.ACCESSORY_FLAG,
								LooksPackRules.ACCESSORY_SHOWN_FLAG
							)
						)
					).to.equal(true)
					for kind, list in LooksPackRules.looksOf(pack) do
						for _, id in list do
							expect(PassWearRules.isPack(kind, id)).to.equal(true)
							expect(PassWearRules.ACCESSORIES[id]).to.equal(true)
							expect(LooksPackRules.packFor(id)).to.equal(key)
						end
					end
				end
				-- the old packs need only looksPacks
				expect(LooksPackRules.selling("StylishPack", only(LooksPackRules.FLAG))).to.equal(
					true
				)
				local given = LooksPackRules.items({ "AdventurePack", "DreamyPack" })
				expect(#given.face).to.equal(2)
				expect(#given.back).to.equal(2)
				expect(#given.outfit).to.equal(2)
			end
		)
	end)
end
