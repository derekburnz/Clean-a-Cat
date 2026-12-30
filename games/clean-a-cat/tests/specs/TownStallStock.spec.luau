--!strict
return function()
	local TownStallRules = require(game:GetService("ReplicatedStorage").Shared.TownStallRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)

	-- every switch but marketMore, whose rows are in MarketMore.spec
	local function all(key: string): boolean
		return key ~= TownStallRules.MORE_FLAG
	end
	local function noKinds(key: string): boolean
		return key ~= CrateRules.KINDS_FLAG
	end

	describe("TownStallRules stock stall (stallStock, issue 3576)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TownStallRules.STOCK_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownStallRules.STOCK_FLAG]).to.equal(true)
			expect(TownStallRules.stockOn(function(key: string)
				return key == TownStallRules.STOCK_FLAG
			end)).to.equal(false)
		end)

		it("restocks every 5 minutes", function()
			local start = 20000 * 86400
			local w = TownStallRules.windowFor(start, true)
			expect(TownStallRules.windowFor(start + 299, true)).to.equal(w)
			expect(TownStallRules.windowFor(start + 300, true)).to.equal(w + 1)
			expect(TownStallRules.nextAtFor(w, true)).to.equal(start + 300)
			expect(TownStallRules.windowFor(start, false)).to.equal(TownStallRules.window(start))
		end)

		it("sells six rows with a count each, the same every time for a window", function()
			for w = 5000000, 5000200 do
				local offers = TownStallRules.stockOffers(w, all)
				expect(#offers).to.equal(6)
				local again = TownStallRules.stockOffers(w, all)
				for i, offer in offers do
					expect(offer.slot).to.equal(TownStallRules.STOCK_SLOTS[i])
					expect(offer.id).to.equal(again[i].id)
					expect(offer.left).to.equal(again[i].left)
					local range = TownStallRules.STOCK_COUNTS[offer.kind :: string]
					expect(
						(offer.left :: number) >= range[1] and (offer.left :: number) <= range[2]
					).to.equal(true)
					expect(offer.price > 0).to.equal(true)
				end
				expect(offers[1].kind).to.equal(TownStallRules.CRATE)
				expect(offers[1].price).to.equal(TownStallRules.CRATE_PRICES[offers[1].id])
				expect(offers[2].kind).to.equal(TownStallRules.DECOR_CRATE)
				expect(offers[3].kind).to.equal(TownStallRules.PET)
				expect(offers[4].kind).to.equal(TownStallRules.SUPPLY)
				expect(offers[5].kind).to.equal(TownStallRules.SUPPLY)
				expect(offers[4].id ~= offers[5].id).to.equal(true)
				expect(offers[6].kind).to.equal(TownStallRules.DECOR)
			end
		end)

		it("sells the Garden and Royal Crates now and then, only with crateKinds", function()
			local seen: { [string]: boolean } = {}
			for w = 5000000, 5000300 do
				seen[(TownStallRules.stockOffer(w, 1, all) :: any).id] = true
				expect((TownStallRules.stockOffer(w, 1, noKinds) :: any).id).to.equal(
					CrateRules.SHOP_KIND
				)
			end
			expect(seen.normal).to.equal(true)
			expect(seen.garden).to.equal(true)
			expect(seen.good).to.equal(true)
		end)

		it("counts each buy, so a row sells up to its count", function()
			local w = 5000123
			local offer = TownStallRules.stockOffer(w, 1, all) :: any
			offer.left = 2
			local record = TownStallRules.cleanBuys(
				{ window = w, bought = { "s1", "s1", "s4", "bogus", 5 } },
				w
			)
			expect(#record.bought).to.equal(3)
			expect(TownStallRules.leftFor(offer, record)).to.equal(0)
			expect(TownStallRules.canBuyStock(true, offer, record, 99999, true)).to.equal(false)
			local fresh = TownStallRules.cleanBuys({ window = w - 1, bought = { "s1", "s1" } }, w)
			expect(TownStallRules.leftFor(offer, fresh)).to.equal(2)
			expect(TownStallRules.canBuyStock(true, offer, fresh, offer.price, true)).to.equal(true)
			expect(TownStallRules.canBuyStock(true, offer, fresh, offer.price - 1, true)).to.equal(
				false
			)
			expect(TownStallRules.canBuyStock(true, offer, fresh, offer.price, false)).to.equal(
				false
			)
			local many: { string } = {}
			for _ = 1, 100 do
				table.insert(many, "s2")
			end
			expect(#TownStallRules.cleanBuys({ window = w, bought = many }, w).bought).to.equal(
				TownStallRules.MAX_BUYS
			)
		end)

		it("picks the Decor Crate's piece with the same chance for each", function()
			local pool = { "A", "B", "C", "D" }
			expect(TownStallRules.decorPick(pool, 0)).to.equal("A")
			expect(TownStallRules.decorPick(pool, 0.26)).to.equal("B")
			expect(TownStallRules.decorPick(pool, 0.999)).to.equal("D")
			expect(TownStallRules.decorPick({}, 0.5)).to.equal(nil)
		end)

		it("says what each item is and is for", function()
			for _, offer in TownStallRules.stockOffers(5000042, all) do
				expect(#TownStallRules.nameOf(offer) > 0).to.equal(true)
				expect(#TownStallRules.does(offer, true) > 0).to.equal(true)
			end
			local kit = TownStallRules.stockOffer(5000042, 4, all) :: any
			expect(TownStallRules.contents(kit)).to.be.ok()
			expect(TownStallRules.leftText(245)).to.equal("New stock 4:05")
			expect(TownStallRules.leftText(-3)).to.equal("New stock 0:00")
		end)

		it("reads the stock payload's new fields and drops bad ones", function()
			local stock = TownStallRules.cleanStock({
				window = 9,
				nextAt = 300,
				stock = true,
				items = {
					{
						slot = "s2",
						id = "decorCrate",
						price = 2500,
						kind = "decorCrate",
						left = 2,
						pool = { "FishTank", 4 },
					},
					{ slot = "s9", id = "x", price = 1 },
					{ slot = "s1", id = "normal", price = 3000, kind = "nope" },
				},
			})
			expect(stock.stock).to.equal(true)
			expect(#stock.items).to.equal(2)
			expect(stock.items[1].left).to.equal(2)
			expect(#(stock.items[1].pool :: { string })).to.equal(1)
			expect(stock.items[2].kind).to.equal(nil)
		end)
	end)
end
