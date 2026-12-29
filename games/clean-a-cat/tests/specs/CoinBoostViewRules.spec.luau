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

		it(
			"shows at once for a player who comes back with the tutorial done (boostBack, issue 4181)",
			function()
				expect(table.find(LiveFlags.KEYS, CoinBoostViewRules.BACK_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[CoinBoostViewRules.BACK_FLAG]).to.equal(true)
				local BACK =
					only("coinBoostButton", "passes", "coinLadder", "quadCoins", "boostBack")
				-- the report: joined again, the tutorial's mark came with the save at 4 s, and the button was gone
				local back = CoinBoostViewRules.boost(price, owning(), BACK, true, 4, 4)
				expect(back and back.key).to.equal("DoubleCoins")
				expect(CoinBoostViewRules.wait(BACK, 4)).to.equal(0)
				-- switch off: the wait as before
				expect(CoinBoostViewRules.boost(price, owning(), ON, true, 4, 4)).to.equal(nil)
				expect(CoinBoostViewRules.wait(ON, 4)).to.equal(LATE)
				expect(CoinBoostViewRules.wait(BACK, CoinBoostViewRules.BACK_SECONDS - 1)).to.equal(
					0
				)
				expect(CoinBoostViewRules.wait(BACK, CoinBoostViewRules.BACK_SECONDS)).to.equal(
					LATE
				)
				-- a first session: the mark comes at the tutorial's end (2:45), and the 3 minutes still count
				expect(CoinBoostViewRules.wait(BACK, 165)).to.equal(LATE)
				expect(CoinBoostViewRules.boost(price, owning(), BACK, true, 170, 165)).to.equal(
					nil
				)
				local first = CoinBoostViewRules.boost(price, owning(), BACK, true, LATE, 165)
				expect(first and first.key).to.equal("DoubleCoins")
				-- never before the mark, and the mark's time unknown waits
				expect(CoinBoostViewRules.boost(price, owning(), BACK, false, 4, nil)).to.equal(nil)
				expect(CoinBoostViewRules.wait(BACK, nil)).to.equal(LATE)
				expect(CoinBoostViewRules.wait(BACK, 0 / 0)).to.equal(LATE)
				-- an owned pass is still never offered
				local next =
					CoinBoostViewRules.boost(price, owning("DoubleCoins"), BACK, true, 4, 4)
				expect(next and next.key).to.equal("TripleCoins")
			end
		)

		it(
			"draws the price as a price tag only with boostPrice, on its own button (issue 4212)",
			function()
				expect(table.find(LiveFlags.KEYS, CoinBoostViewRules.PRICE_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[CoinBoostViewRules.PRICE_FLAG]).to.equal(true)
				local TAG = only("coinBoostButton", "boostPrice")
				expect(CoinBoostViewRules.tagged(TAG, "CoinBoost", "5 Robux")).to.equal(true)
				expect(CoinBoostViewRules.tagged(ON, "CoinBoost", "5 Robux")).to.equal(false)
				expect(CoinBoostViewRules.tagged(only("boostPrice"), "CoinBoost", "5 Robux")).to.equal(
					false
				)
				expect(CoinBoostViewRules.tagged(TAG, "Shop", "Shop")).to.equal(false)
				expect(CoinBoostViewRules.tagged(TAG, "CoinBoost", "")).to.equal(false)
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

		it(
			"puts the bare price where the x2 ends with offerSmall, and the pill under the picture",
			function()
				local small = only("offerSmall")
				expect(CoinBoostViewRules.priceTop(small, 59, 2, 0.9, true)).to.equal(54)
				expect(CoinBoostViewRules.priceTop(small, 59, 2, 0.9, false)).to.equal(62)
				expect(CoinBoostViewRules.priceTop(only(), 59, 2, 0.9, true)).to.equal(62)
			end
		)

		it(
			"comes with the second paid wash or the tutorial's end with boostSooner (5144)",
			function()
				local soon =
					only("coinBoostButton", "passes", "coinLadder", "quadCoins", "boostSooner")
				local ready = CoinBoostViewRules.ready
				expect(ready(soon, false, 1)).to.equal(false)
				expect(ready(soon, false, 2)).to.equal(true)
				expect(ready(soon, true, 0)).to.equal(true)
				expect(ready(ON, false, 9)).to.equal(false)
				expect(CoinBoostViewRules.boost(price, owning(), soon, true, 60, 60)).to.be.ok()
				expect(CoinBoostViewRules.boost(price, owning(), ON, true, 60, 60)).to.equal(nil)
				expect(CoinBoostViewRules.boost(price, owning(), soon, false, LATE)).to.equal(nil)
				local all = owning("DoubleCoins", "TripleCoins", "QuadCoins")
				expect(CoinBoostViewRules.boost(price, all, soon, true, LATE)).to.equal(nil)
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
