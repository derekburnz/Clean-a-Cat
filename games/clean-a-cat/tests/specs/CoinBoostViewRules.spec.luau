--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoinBoostViewRules = require(Shared:WaitForChild("CoinBoostViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local function only(...: string): (flag: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, flag in { ... } do
		on[flag] = true
	end
	return function(flag: string): boolean
		return on[flag] == true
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

local PRICES = { DoubleCoins = 10, TripleCoins = 39, QuadCoins = 79, SecondBuilder = 149 }
local function price(key: string): unknown
	return (PRICES :: { [string]: number })[key]
end

local ON = only("coinBoostButton", "passes", "coinLadder", "quadCoins")
local LATE = CoinBoostViewRules.HIDE_SECONDS

return function()
	describe("CoinBoostViewRules (coinBoostButton, issue 2358)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CoinBoostViewRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CoinBoostViewRules.FLAG]).to.equal(true)
		end)

		it(
			"buys at once only with boostBuyNow and the button's own switch on (issue 4135)",
			function()
				expect(table.find(LiveFlags.KEYS, CoinBoostViewRules.BUY_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[CoinBoostViewRules.BUY_FLAG]).to.equal(true)
				expect(CoinBoostViewRules.buysNow(ON)).to.equal(false)
				expect(CoinBoostViewRules.buysNow(only("boostBuyNow"))).to.equal(false)
				expect(CoinBoostViewRules.buysNow(only("coinBoostButton", "boostBuyNow"))).to.equal(
					true
				)
				local shop = CoinBoostViewRules.boost(price, owning(), ON, true, LATE)
				expect(shop and shop.says).to.equal("2x Coins for 10 Robux: see it in the Shop")
				local now = CoinBoostViewRules.boost(
					price,
					owning(),
					only("coinBoostButton", "passes", "coinLadder", "quadCoins", "boostBuyNow"),
					true,
					LATE
				)
				expect(now and now.key).to.equal("DoubleCoins")
				expect(now and now.says).to.equal("2x Coins for 10 Robux")
			end
		)

		it("climbs 2x, 3x, 4x as each is bought, then hides", function()
			local first = CoinBoostViewRules.boost(price, owning(), ON, true, LATE)
			expect(first and first.key).to.equal("DoubleCoins")
			expect(first and first.caption).to.equal("10 Robux")
			local second = CoinBoostViewRules.boost(price, owning("DoubleCoins"), ON, true, LATE)
			expect(second and second.key).to.equal("TripleCoins")
			local third = CoinBoostViewRules.boost(
				price,
				owning("DoubleCoins", "TripleCoins"),
				ON,
				true,
				LATE
			)
			expect(third and third.key).to.equal("QuadCoins")
			expect(third and third.price).to.equal(79)
			expect(
				CoinBoostViewRules.boost(
					price,
					owning("DoubleCoins", "TripleCoins", "QuadCoins"),
					ON,
					true,
					LATE
				)
			).to.equal(nil)
		end)

		it(
			"hides in the tutorial, the first minutes, with its switches off or the coin offer up",
			function()
				expect(CoinBoostViewRules.boost(price, owning(), ON, false, LATE)).to.equal(nil)
				expect(CoinBoostViewRules.boost(price, owning(), ON, true, LATE - 1)).to.equal(nil)
				expect(CoinBoostViewRules.boost(price, owning(), only("passes"), true, LATE)).to.equal(
					nil
				)
				expect(
					CoinBoostViewRules.boost(price, owning(), only("coinBoostButton"), true, LATE)
				).to.equal(nil)
				local withOffer = only("coinBoostButton", "passes", "coinOffer")
				expect(CoinBoostViewRules.boost(price, owning(), withOffer, true, LATE)).to.equal(
					nil
				)
			end
		)

		it("stops after 2x when the ladder is off, and needs a price", function()
			local noLadder = only("coinBoostButton", "passes")
			expect(CoinBoostViewRules.boost(price, owning("DoubleCoins"), noLadder, true, LATE)).to.equal(
				nil
			)
			local function none(_key: string): unknown
				return nil
			end
			expect(CoinBoostViewRules.boost(none, owning(), ON, true, LATE)).to.equal(nil)
		end)
	end)
end
