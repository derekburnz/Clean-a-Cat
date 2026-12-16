--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CalmRules = require(Shared:WaitForChild("CalmRules"))
local CoinOfferRules = require(Shared:WaitForChild("CoinOfferRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))

local function only(...: string): (flag: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, flag in { ... } do
		on[flag] = true
	end
	return function(flag: string): boolean
		return on[flag] == true
	end
end

local function prices(list: { [string]: number }): (key: string) -> unknown
	return function(key: string): unknown
		return list[key]
	end
end

local function owning(...: string): (key: string) -> boolean
	local has: { [string]: boolean } = {}
	for _, key in { ... } do
		has[key] = true
	end
	return function(key: string): boolean
		return has[key] == true
	end
end

local ON = only("coinOffer", "passes", "coinLadder")
local SALE = only("coinOffer", "passes", "coinLadder", "launchSale")
local PRICES = prices({ DoubleCoins = 5, TripleCoins = 20, SecondBuilder = 149 })

return function()
	describe("CoinOfferRules", function()
		it("is a switch that is off by default and needs passes", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CoinOfferRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, CoinOfferRules.FLAG) ~= nil).to.equal(true)
			expect(CoinOfferRules.active(only())).to.equal(false)
			expect(CoinOfferRules.active(only("coinOffer"))).to.equal(false)
			expect(CoinOfferRules.active(only("passes"))).to.equal(false)
			expect(CoinOfferRules.active(only("coinOffer", "passes"))).to.equal(true)
		end)

		it("waits for the first session to settle, as the Starter Pack does", function()
			local ends = SpaRules.TUTORIAL_ENDS_AT
			expect(SettledRules.settled(0, true)).to.equal(false)
			expect(SettledRules.settled(ends - 1, true)).to.equal(false)
			expect(SettledRules.settled(ends, false)).to.equal(false) -- a slow first wash: still the tutorial
			expect(SettledRules.settled(ends, true)).to.equal(true)
			expect(SettledRules.settled(CalmRules.CAP, false)).to.equal(true)
			expect(CoinOfferRules.READY_ATTRIBUTE).to.equal(SettledRules.ATTRIBUTE)
			expect(SettledRules.wanted(only())).to.equal(false)
			expect(SettledRules.wanted(only("coinOffer"))).to.equal(true)
			expect(SettledRules.wanted(only("inviteChip"))).to.equal(true)
			for _, flag in SettledRules.FLAGS do
				expect(table.find(LiveFlags.KEYS, flag) ~= nil).to.equal(true)
			end
			expect(CoinOfferRules.offer(PRICES, owning(), ON, false)).to.equal(nil)
		end)

		it("offers 2x Coins first, at the price Roblox charges", function()
			local offer = CoinOfferRules.offer(PRICES, owning(), ON, true) :: CoinOfferRules.Offer
			expect(offer.key).to.equal("DoubleCoins")
			expect(offer.title).to.equal("2x Coins")
			expect(offer.icon).to.equal("ShopCoins2x")
			expect(offer.price).to.equal(5)
			expect(offer.was).to.equal(nil) -- no sale on: no struck price, however low the price is
			expect(CoinOfferRules.says(offer)).to.equal("2x Coins: 5 Robux")
		end)

		it(
			"strikes the regular price only with the sale on and a price that really is lower",
			function()
				local offer =
					CoinOfferRules.offer(PRICES, owning(), SALE, true) :: CoinOfferRules.Offer
				expect(offer.was).to.equal(25) -- 2x Coins at 5 on the sale (issue 2689), 25 struck
				local third =
					CoinOfferRules.offer(PRICES, owning("DoubleCoins"), SALE, true) :: CoinOfferRules.Offer
				expect(third.was).to.equal(SaleRules.REGULAR_PASSES.TripleCoins)
				expect(CoinOfferRules.says(third)).to.equal("3x Coins: 20 Robux instead of 50")
				local full = prices({ DoubleCoins = 25, TripleCoins = 50 })
				local plain =
					CoinOfferRules.offer(full, owning("DoubleCoins"), SALE, true) :: CoinOfferRules.Offer
				expect(plain.price).to.equal(50)
				expect(plain.was).to.equal(nil)
			end
		)

		it("turns to 3x Coins once 2x is owned, then to nothing", function()
			local next =
				CoinOfferRules.offer(PRICES, owning("DoubleCoins"), SALE, true) :: CoinOfferRules.Offer
			expect(next.key).to.equal("TripleCoins")
			expect(next.title).to.equal("3x Coins")
			expect(next.price).to.equal(20)
			expect(next.was).to.equal(50)
			expect(CoinOfferRules.offer(PRICES, owning("DoubleCoins", "TripleCoins"), SALE, true)).to.equal(
				nil
			)
			expect(CoinOfferRules.offer(PRICES, owning("TripleCoins"), SALE, true)).to.equal(nil)
			-- without the ladder 3x is not sold after 2x, so there is nothing to offer
			local noLadder = only("coinOffer", "passes")
			expect(CoinOfferRules.offer(PRICES, owning("DoubleCoins"), noLadder, true)).to.equal(
				nil
			)
		end)

		it(
			"turns to 4x Coins once 3x is owned with quadCoins on, then to nothing (issue 2368)",
			function()
				local QUAD = only("coinOffer", "passes", "coinLadder", "launchSale", "quadCoins")
				local all = prices({ DoubleCoins = 5, TripleCoins = 20, QuadCoins = 50 })
				local fourth = CoinOfferRules.offer(
					all,
					owning("DoubleCoins", "TripleCoins"),
					QUAD,
					true
				) :: CoinOfferRules.Offer
				expect(fourth.key).to.equal("QuadCoins")
				expect(fourth.title).to.equal("4x Coins")
				expect(fourth.icon).to.equal("ShopCoins4x")
				expect(fourth.price).to.equal(50)
				expect(fourth.was).to.equal(100)
				expect(CoinOfferRules.says(fourth)).to.equal("4x Coins: 50 Robux instead of 100")
				-- the rungs below still come first
				local first =
					CoinOfferRules.offer(all, owning(), QUAD, true) :: CoinOfferRules.Offer
				expect(first.key).to.equal("DoubleCoins")
				local second =
					CoinOfferRules.offer(all, owning("DoubleCoins"), QUAD, true) :: CoinOfferRules.Offer
				expect(second.key).to.equal("TripleCoins")
				-- all three owned: nothing; switch off: 3x owned ends the ladder as before
				expect(
					CoinOfferRules.offer(
						all,
						owning("DoubleCoins", "TripleCoins", "QuadCoins"),
						QUAD,
						true
					)
				).to.equal(nil)
				expect(CoinOfferRules.offer(all, owning("DoubleCoins", "TripleCoins"), SALE, true)).to.equal(
					nil
				)
				-- not made yet (no price): no 4x card
				expect(
					CoinOfferRules.offer(PRICES, owning("DoubleCoins", "TripleCoins"), QUAD, true)
				).to.equal(nil)
			end
		)

		it(
			"shows nothing for a pass with no price, with the switch off, or for another pass",
			function()
				expect(CoinOfferRules.offer(prices({}), owning(), ON, true)).to.equal(nil)
				expect(CoinOfferRules.offer(prices({ DoubleCoins = 0 }), owning(), ON, true)).to.equal(
					nil
				)
				expect(CoinOfferRules.offer(PRICES, owning(), only("passes", "coinLadder"), true)).to.equal(
					nil
				)
				expect(CoinOfferRules.offer(PRICES, owning(), only("coinOffer"), true)).to.equal(
					nil
				)
				-- only the coin ladder is ever offered here
				local other = prices({ SecondBuilder = 149 })
				expect(CoinOfferRules.offer(other, owning(), ON, true)).to.equal(nil)
				for _, key in CoinOfferRules.RUNGS do
					expect(key == "DoubleCoins" or key == "TripleCoins" or key == "QuadCoins").to.equal(
						true
					)
				end
			end
		)
	end)

	describe("CoinOfferRules.tiled (coinOfferTile, issue 3241)", function()
		it(
			"makes the offer the quick menu's coin button only on a short screen that has one",
			function()
				expect(CoinOfferRules.tiled(true, true, true, true)).to.equal(true)
				expect(CoinOfferRules.tiled(false, true, true, true)).to.equal(false) -- switch off: as before
				expect(CoinOfferRules.tiled(true, false, true, true)).to.equal(false) -- a tablet keeps the card
				expect(CoinOfferRules.tiled(true, true, false, true)).to.equal(false) -- no quick menu
				expect(CoinOfferRules.tiled(true, true, true, false)).to.equal(false) -- no coin button to stand in
			end
		)
		it("tells a screen reader the price and where a tap goes", function()
			expect(CoinOfferRules.tileSays({
				key = "DoubleCoins",
				icon = "ShopCoins2x",
				title = "2x Coins",
				price = 10,
				was = 50,
			})).to.equal("2x Coins: 10 Robux instead of 50: see it in the Shop")
		end)
	end)
end
