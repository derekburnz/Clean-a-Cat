--!strict
return function()
	local TownStallRules = require(game:GetService("ReplicatedStorage").Shared.TownStallRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)
	local BuildRules = require(game:GetService("ReplicatedStorage").Shared.BuildRules)
	local SupplyRules = require(game:GetService("ReplicatedStorage").Shared.SupplyRules)

	local function all(_key: string): boolean
		return true
	end
	local function none(_key: string): boolean
		return false
	end

	describe("TownStallRules (townStall, issue 2050)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TownStallRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownStallRules.FLAG]).to.equal(true)
		end)

		it("restocks every 3 hours from 00:00 UTC", function()
			local midnight = 20000 * 86400 -- a UTC midnight
			local w = TownStallRules.window(midnight)
			expect(TownStallRules.window(midnight + 3 * 3600 - 1)).to.equal(w)
			expect(TownStallRules.window(midnight + 3 * 3600)).to.equal(w + 1)
			expect(TownStallRules.nextAt(w)).to.equal(midnight + 3 * 3600)
			expect(#TownStallRules.offers(w, all)).to.equal(3)
		end)

		it("sells the same thing for the same window, from fixed lists", function()
			for w = 100000, 100040 do
				local a = TownStallRules.offers(w, all)
				local b = TownStallRules.offers(w, all)
				for i, offer in a do
					expect(offer.id).to.equal(b[i].id)
					expect(offer.price).to.equal(b[i].price)
				end
				local pet = a[1]
				expect(pet.slot).to.equal("pet")
				expect(table.find(TownStallRules.PET_POOL, pet.id)).to.be.ok()
				expect(pet.rarity).to.equal(CrateRules.rarityOf(pet.id))
				expect(pet.price).to.equal(TownStallRules.PET_PRICES[pet.rarity :: string])
				expect(TownStallRules.bundle(a[2].id)).to.be.ok()
				expect(a[2].price).to.equal(TownStallRules.BUNDLE_PRICE)
				expect(TownStallRules.DECOR_PRICES[a[3].id]).to.equal(a[3].price)
			end
		end)

		it("comes round to every pet, bundle and decor piece within a few days", function()
			local seen: { [string]: boolean } = {}
			for w = 160000, 160000 + 8 * 6 do
				for _, offer in TownStallRules.offers(w, all) do
					seen[offer.id] = true
				end
			end
			for _, pet in TownStallRules.PET_POOL do
				expect(seen[pet]).to.equal(true)
			end
			for _, bundle in TownStallRules.BUNDLES do
				expect(seen[bundle.id]).to.equal(true)
			end
			for _, id in TownStallRules.DECOR_POOL do
				expect(seen[id]).to.equal(true)
			end
		end)

		it("prices every pet in coins and sells no Legendary", function()
			for _, pet in TownStallRules.PET_POOL do
				local rarity = CrateRules.rarityOf(pet)
				expect(rarity).to.be.ok()
				expect(rarity).never.to.equal("Legendary")
				expect(TownStallRules.PET_PRICES[rarity :: string]).to.be.ok()
			end
		end)

		it("sells only known supplies and catalogue decor in the spec's price range", function()
			for _, bundle in TownStallRules.BUNDLES do
				for _, entry in bundle.uses do
					expect(SupplyRules.INFO[entry.item]).to.be.ok()
					expect(entry.uses > 0 and entry.uses <= SupplyRules.MAX).to.equal(true)
				end
			end
			for _, id in TownStallRules.DECOR_POOL do
				expect(BuildRules.ITEMS[id]).to.be.ok()
				local price = TownStallRules.DECOR_PRICES[id]
				expect(price >= 3000 and price <= 8000).to.equal(true)
			end
		end)

		it("leaves out a slot whose feature is off", function()
			expect(#TownStallRules.offers(5, none)).to.equal(0)
			local function petsOnly(key: string): boolean
				return key == CrateRules.FLAG
			end
			local only = TownStallRules.offers(5, petsOnly)
			expect(#only).to.equal(1)
			expect(only[1].slot).to.equal("pet")
		end)

		it("counts a buy only for its own window, so a restock brings every slot back", function()
			local record = TownStallRules.clean(
				{ window = 7, bought = { "pet", "decor", "pet", "junk", 4 } },
				7
			)
			expect(#record.bought).to.equal(2)
			expect(#TownStallRules.clean({ window = 6, bought = { "pet" } }, 7).bought).to.equal(0)
			expect(#TownStallRules.clean(nil, 7).bought).to.equal(0)
			expect(#TownStallRules.clean("bad", 7).bought).to.equal(0)
		end)

		it("sells each slot once a window, for coins enough, while open", function()
			local offer = TownStallRules.offer(9, "supply", all)
			local fresh = TownStallRules.clean(nil, 9)
			expect(TownStallRules.canBuy(true, offer, fresh, 1500, true)).to.equal(true)
			expect(TownStallRules.canBuy(true, offer, fresh, 1499, true)).to.equal(false)
			expect(TownStallRules.canBuy(false, offer, fresh, 9999, true)).to.equal(false)
			expect(TownStallRules.canBuy(true, offer, fresh, 9999, false)).to.equal(false)
			expect(TownStallRules.canBuy(true, nil, fresh, 9999, true)).to.equal(false)
			local bought = TownStallRules.clean({ window = 9, bought = { "supply" } }, 9)
			expect(TownStallRules.canBuy(true, offer, bought, 9999, true)).to.equal(false)
		end)

		it("shows the restock as a clock time, never a countdown", function()
			local function date(_format: string, _at: number): any
				return { hour = 15, min = 0 }
			end
			expect(TownStallRules.nextText(0, date)).to.equal("Next 15:00")
		end)

		it("reads a stock payload and drops anything malformed", function()
			local stock = TownStallRules.cleanStock({
				window = 4,
				nextAt = 99,
				items = {
					{
						slot = "pet",
						id = "Clover",
						price = 2000,
						rarity = "Common",
						bought = true,
						open = true,
					},
					{ slot = "nope", id = "x", price = 1 },
					"bad",
				},
			})
			expect(stock.window).to.equal(4)
			expect(#stock.items).to.equal(1)
			expect(stock.items[1].bought).to.equal(true)
			expect(#TownStallRules.cleanStock(nil).items).to.equal(0)
		end)

		it("names what each slot sells in plain words", function()
			expect(
				TownStallRules.say({ slot = "pet", id = "Clover", price = 2000, rarity = "Common" })
			).to.equal("Clover, a Common pet")
			expect(TownStallRules.say({ slot = "decor", id = "FishTank", price = 3000 })).to.equal(
				"Fish Tank, built at once"
			)
		end)
	end)

	describe("stallTrim (issue 3757)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TownStallRules.TRIM_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownStallRules.TRIM_FLAG]).to.equal(true)
		end)

		it("gives every item a short line of a few words", function()
			local offers: { TownStallRules.Offer } = {
				{ slot = "s1", id = "normal", price = 3000, kind = TownStallRules.CRATE },
				{
					slot = "s2",
					id = TownStallRules.DECOR_CRATE,
					price = 2500,
					kind = TownStallRules.DECOR_CRATE,
				},
				{ slot = "s4", id = "LuckyKit", price = 1500, kind = TownStallRules.SUPPLY },
				{ slot = "s6", id = "Chandelier", price = 8000, kind = TownStallRules.DECOR },
				{ slot = "s6", id = "FishTank", price = 3000, kind = TownStallRules.DECOR },
			}
			for _, offer in offers do
				local line = TownStallRules.short(offer)
				expect(#line > 0).to.equal(true)
				expect(#line <= 20).to.equal(true)
			end
			expect(TownStallRules.short(offers[1])).to.equal("Random pet")
			expect(TownStallRules.short(offers[4])).to.equal("+3% tips")
			for _, bundle in TownStallRules.BUNDLES do
				expect(#bundle.short <= 20).to.equal(true)
			end
		end)

		it(
			"shows a kit's % off only when it truly costs less than its items at Shop prices",
			function()
				for _, big in { true, false } do
					for _, bundle in TownStallRules.BUNDLES do
						local offer: TownStallRules.Offer = {
							slot = "s4",
							id = bundle.id,
							price = TownStallRules.BUNDLE_PRICE,
							kind = TownStallRules.SUPPLY,
						}
						local off = TownStallRules.offPercent(offer, big)
						if off then
							local worth = 0
							for _, entry in bundle.uses do
								local info = SupplyRules.info(entry.item, big)
								worth += entry.uses * (info :: any).price / (info :: any).pack
							end
							-- never more than the true saving
							expect(offer.price <= worth * (1 - off / 100) + 0.001).to.equal(true)
							expect(off >= TownStallRules.OFF_LEAST).to.equal(true)
							expect(TownStallRules.offText(offer, big)).to.equal(`{off}% off!`)
						end
					end
				end
				-- at the Shop's supplyShop prices: Lucky Kit 3 Bombs (600 each) and 5 Ribbons (60 each) are 2,100 coins
				local lucky: TownStallRules.Offer =
					{ slot = "s4", id = "LuckyKit", price = 1500, kind = TownStallRules.SUPPLY }
				expect(TownStallRules.offPercent(lucky, true)).to.equal(28)
				-- not a kit: no badge
				local crate: TownStallRules.Offer =
					{ slot = "s1", id = "normal", price = 3000, kind = TownStallRules.CRATE }
				expect(TownStallRules.offText(crate, true)).to.equal(nil)
			end
		)
	end)

	describe("washKitMore (issue 3820)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TownStallRules.WASH_KIT_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownStallRules.WASH_KIT_FLAG]).to.equal(true)
		end)

		it("is worth more than its price at the Shop's prices", function()
			local kit = TownStallRules.WASH_KIT_MORE
			expect(kit.id).to.equal("WashKit")
			local worth = 0
			for _, entry in kit.uses do
				local info: any = SupplyRules.info(entry.item, true)
				worth += entry.uses * info.price / info.pack
			end
			expect(worth > TownStallRules.BUNDLE_PRICE).to.equal(true)
		end)
	end)
end
