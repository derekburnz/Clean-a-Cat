--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
	local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
	local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
	local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

	local FIRST, LAST = 5000000, 5000300

	local function all(_key: string): boolean
		return true
	end
	local function without(off: string): (string) -> boolean
		return function(key: string): boolean
			return key ~= off
		end
	end

	describe("more rows in the Market (marketMore, issue 5217)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TownStallRules.MORE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownStallRules.MORE_FLAG]).to.equal(true)
			expect(#TownStallRules.stockSlots(without(TownStallRules.MORE_FLAG))).to.equal(6)
			expect(TownStallRules.moreOn(without(TownStallRules.STOCK_FLAG))).to.equal(false)
		end)

		it("adds four rows and leaves the six as they are", function()
			for w = FIRST, LAST do
				local old = TownStallRules.stockOffers(w, without(TownStallRules.MORE_FLAG))
				local new = TownStallRules.stockOffers(w, all)
				expect(#old).to.equal(6)
				expect(#new).to.equal(10)
				local bySlot: { [string]: any } = {}
				for _, offer in new do
					bySlot[offer.slot] = offer
				end
				for _, offer in old do
					local same = bySlot[offer.slot]
					expect(same.id).to.equal(offer.id)
					expect(same.price).to.equal(offer.price)
					expect(same.left).to.equal(offer.left)
				end
				for i = 4, 6 do -- the new kinds are in the first view
					expect(table.find(TownStallRules.MORE_SLOTS, new[i].slot)).to.be.ok()
				end
			end
		end)

		it(
			"sells fair things for coins, the same on every server, and each one comes up",
			function()
				local seen: { [string]: boolean } = {}
				for w = FIRST, LAST do
					local again = TownStallRules.stockOffers(w, all)
					for i, offer in TownStallRules.stockOffers(w, all) do
						expect(offer.id).to.equal(again[i].id)
						expect(offer.price).to.equal(again[i].price)
						if not table.find(TownStallRules.MORE_SLOTS, offer.slot) then
							continue
						end
						seen[offer.id] = true
						expect(offer.price > 0).to.equal(true)
						expect(TownStallRules.isRandom(offer)).to.equal(false)
						expect((offer.left :: number) >= 1).to.equal(true)
						expect(#TownStallRules.nameOf(offer) > 0).to.equal(true)
						expect(#TownStallRules.short(offer, true) > 0).to.equal(true)
						expect(#TownStallRules.does(offer, true) > 0).to.equal(true)
						expect(#TownStallRules.say(offer) > 0).to.equal(true)
					end
					local at = TownStallRules.stockOffer
					local wall, small = at(w, 7, all) :: any, at(w, 9, all) :: any
					expect(wall.price).to.equal((PatternLookRules.get(wall.id) :: any).price)
					expect(table.find(BuildRules.offered(all), small.id)).to.be.ok()
					expect(small.price).to.equal((BuildRules.item(small.id, all) :: any).price)
					expect((at(w, 10, all) :: any).id ~= (at(w, 3, all) :: any).id).to.equal(true)
				end
				for _, id in PatternLookRules.IDS do
					expect(seen[id]).to.equal(true)
				end
				for _, entry in TownStallRules.BOXES do
					expect(seen[entry.id]).to.equal(true)
				end
				for _, id in TownStallRules.SMALL_DECOR do
					expect(seen[id]).to.equal(true)
				end
			end
		)

		it("sells a box under the Shop's price for the same uses", function()
			for _, entry in TownStallRules.BOXES do
				local offer: TownStallRules.Offer = {
					slot = "m2",
					id = entry.id,
					price = entry.price,
					kind = TownStallRules.SUPPLY,
				}
				expect(TownStallRules.offPercent(offer, true)).to.be.ok()
				expect(entry.uses[1].uses < SupplyRules.MAX).to.equal(true)
			end
		end)

		it(
			"sells a wallpaper only while a look can be worn, and only one that is for sale",
			function()
				expect(TownStallRules.WALLPAPER_FLAGS[1]).to.equal(PatternLookRules.FLAG)
				expect(TownStallRules.WALLPAPER_FLAGS[2]).to.equal(PassWearRules.FLAG)
				expect(TownStallRules.WALLPAPER_FLAGS[3]).to.equal(CatPassRules.FLAG)
				for _, flag in TownStallRules.WALLPAPER_FLAGS do
					expect(TownStallRules.stockOffer(FIRST, 7, without(flag))).to.equal(nil)
				end
				for _, id in TownStallRules.wallpapers(without("moreWalls")) do
					expect((PatternLookRules.get(id) :: any).flag).to.equal(nil)
				end
			end
		)

		it("keeps the new slots in the record and the payload", function()
			local record =
				TownStallRules.cleanBuys({ window = 9, bought = { "s1", "m2", "m2", "m9" } }, 9)
			expect(#record.bought).to.equal(3)
			expect(TownStallRules.boughtCount(record, "m2")).to.equal(2)
			local stock = TownStallRules.cleanStock({
				window = 9,
				nextAt = 300,
				stock = true,
				items = {
					{ slot = "m1", id = "Diamonds", price = 2500, kind = "wallpaper", left = 1 },
					{ slot = "m9", id = "x", price = 1 },
				},
			})
			expect(#stock.items).to.equal(1)
			expect(stock.items[1].kind).to.equal(TownStallRules.WALLPAPER)
		end)
	end)
end
