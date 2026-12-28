--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Passes = require(Shared:WaitForChild("Passes"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))

return function()
	describe("ShopViewRules.cards", function()
		it("draws a card only for a pass with a real price, in shop order", function()
			local prices: { [string]: unknown } =
				{ DoubleCoins = 199, Lou = 249, GoldenSponge = 0, SecondBuilder = "299" }
			local cards = ShopViewRules.cards(function(key: string): unknown
				return prices[key]
			end, function(key: string): boolean
				return key == "Lou"
			end)
			expect(#cards).to.equal(2)
			expect(cards[1].key).to.equal("DoubleCoins")
			expect(cards[1].name).to.equal(Passes.INFO.DoubleCoins.name)
			expect(cards[1].icon).to.equal("ShopCoins2x") -- the x2 is in the picture
			expect(cards[1].price).to.equal(199)
			expect(cards[1].owned).to.equal(false)
			expect(cards[2].key).to.equal("Lou")
			expect(cards[2].owned).to.equal(true)
		end)

		it("coinSideBySide: both coin cards show, 3x greyed until 2x is owned", function()
			local function price(key: string): unknown
				return if key == "DoubleCoins" or key == "TripleCoins" then 99 else nil
			end
			local function on(flag: string): boolean
				return flag == Passes.LADDER_FLAG or flag == Passes.SIDE_FLAG
			end
			local fresh = ShopViewRules.cards(price, function(): boolean
				return false
			end, on)
			expect(#fresh).to.equal(2)
			expect(fresh[1].key).to.equal("DoubleCoins")
			expect(fresh[1].locked).to.equal(nil)
			expect(fresh[2].key).to.equal("TripleCoins")
			expect(fresh[2].locked).to.equal(true)
			expect(ShopViewRules.NEEDS.TripleCoins).to.equal("DoubleCoins")
			-- a greyed card is never the featured one
			local featured = ShopViewRules.arrange({ fresh[2] })
			expect(featured).to.equal(nil)
			-- 2x owned: 3x unlocks, price unchanged
			local after = ShopViewRules.cards(price, function(key: string): boolean
				return key == "DoubleCoins"
			end, on)
			expect(#after).to.equal(2)
			expect(after[1].owned).to.equal(true)
			expect(after[2].locked).to.equal(nil)
			expect(after[2].price).to.equal(99)
			-- switch off: the old ladder, no 3x card yet
			local off = ShopViewRules.cards(price, function(): boolean
				return false
			end, function(flag: string): boolean
				return flag == Passes.LADDER_FLAG
			end)
			expect(#off).to.equal(1)
		end)

		it("has a look for every pass", function()
			local seen: { [string]: boolean } = {}
			-- every switch on: coinSideBySide shows 2x and 3x together; 4x shows once 3x is owned, alone (issue 2368)
			for _, owned in { "DoubleCoins", "TripleCoins" } do
				local cards = ShopViewRules.cards(function(): unknown
					return 99
				end, function(key: string): boolean
					return key == owned
				end, function(flag: string): boolean
					return flag ~= "builderGone" -- (issue 4735) else the Second Builder has no card
				end)
				expect(#cards).to.equal(
					if owned == "DoubleCoins" then #Passes.KEYS - 1 else #Passes.KEYS - 2
				)
				for _, card in cards do
					expect(card.icon ~= "Star").to.equal(true)
					seen[card.key] = true
				end
			end
			for _, key in Passes.KEYS do
				expect(seen[key]).to.equal(true)
			end
		end)

		it(
			"shows 4x Coins only after 3x, in its place, with its sale price struck (issue 2368)",
			function()
				local prices: { [string]: number } =
					{ DoubleCoins = 5, TripleCoins = 20, QuadCoins = 50 }
				local function price(key: string): unknown
					return prices[key]
				end
				local function isOn(flag: string): boolean
					return flag == SaleRules.FLAG
						or flag == Passes.LADDER_FLAG
						or flag == Passes.QUAD_FLAG
				end
				local function owning(list: { string }): (key: string) -> boolean
					return function(key: string): boolean
						return table.find(list, key) ~= nil
					end
				end
				local fresh = ShopViewRules.cards(price, owning({}), isOn)
				expect(#fresh).to.equal(1)
				expect(fresh[1].key).to.equal("DoubleCoins")
				local two = ShopViewRules.cards(price, owning({ "DoubleCoins" }), isOn)
				expect(#two).to.equal(1)
				expect(two[1].key).to.equal("TripleCoins")
				local three =
					ShopViewRules.cards(price, owning({ "DoubleCoins", "TripleCoins" }), isOn)
				expect(#three).to.equal(1)
				expect(three[1].key).to.equal("QuadCoins")
				expect(three[1].name).to.equal("4x Coins")
				expect(three[1].icon).to.equal("ShopCoins4x")
				expect(three[1].owned).to.equal(false)
				expect(three[1].was).to.equal(100)
				expect(ShopViewRules.lineOf(three[1])).to.equal("4x coins")
				local four = ShopViewRules.cards(
					price,
					owning({ "DoubleCoins", "TripleCoins", "QuadCoins" }),
					isOn
				)
				expect(#four).to.equal(1)
				expect(four[1].key).to.equal("QuadCoins")
				expect(four[1].owned).to.equal(true)
				-- switch off: 3x owned shows Owned and nothing more
				local off = ShopViewRules.cards(
					price,
					owning({ "DoubleCoins", "TripleCoins" }),
					function(flag: string): boolean
						return flag == Passes.LADDER_FLAG
					end
				)
				expect(#off).to.equal(1)
				expect(off[1].key).to.equal("TripleCoins")
				expect(off[1].owned).to.equal(true)
			end
		)

		it(
			"shows 3x Coins only after 2x, and the struck regular price only on a real sale",
			function()
				local prices: { [string]: number } =
					{ DoubleCoins = 25, TripleCoins = 20, Lou = 299 }
				local function price(key: string): unknown
					return prices[key]
				end
				local function none(_key: string): boolean
					return false
				end
				local function isOn(flag: string): boolean
					return flag == SaleRules.FLAG or flag == Passes.LADDER_FLAG
				end
				local cards = ShopViewRules.cards(price, none, isOn)
				expect(#cards).to.equal(2) -- 2x Coins and Lou; no 3x before 2x is owned
				expect(cards[1].was).to.equal(nil) -- 2x Coins at its regular price: nothing struck
				expect(cards[2].was).to.equal(nil) -- Lou at his regular price: nothing struck
				local owner = ShopViewRules.cards(price, function(key: string): boolean
					return key == "DoubleCoins"
				end, isOn)
				expect(#owner).to.equal(2) -- 3x in 2x's place, and Lou
				expect(owner[1].key).to.equal("TripleCoins")
				expect(owner[1].icon).to.equal("ShopCoins3x")
				expect(owner[1].was).to.equal(SaleRules.REGULAR_PASSES.TripleCoins)
				local saleOff = ShopViewRules.cards(price, none, function(flag: string): boolean
					return flag == Passes.LADDER_FLAG
				end)
				expect(saleOff[1].was).to.equal(nil)
			end
		)

		it(
			"features the best pass not owned, then the rest with the owned ones last (shopRevamp, issue 1030)",
			function()
				local function card(key: string, owned: boolean): ShopViewRules.Card
					return {
						key = key,
						name = key,
						text = "",
						icon = "Star",
						price = 1,
						owned = owned,
					}
				end
				local featured, rest = ShopViewRules.arrange({
					card("DoubleCoins", true),
					card("SecondBuilder", false),
					card("GoldenSponge", false),
					card("Lou", true),
					card("SecondPetSlot", false),
				})
				expect(featured and featured.key).to.equal("SecondBuilder")
				expect(#rest).to.equal(4)
				expect(rest[1].key).to.equal("GoldenSponge")
				expect(rest[3].key).to.equal("DoubleCoins")
				expect(rest[4].key).to.equal("Lou")
				local none, all = ShopViewRules.arrange({ card("Lou", true) })
				expect(none).to.equal(nil)
				expect(#all).to.equal(1)
				for _, line in ShopViewRules.LINE do
					expect(#line <= 16).to.equal(true) -- one short line on the smallest phone card
				end
			end
		)

		it("fits a sale price row inside its button, never under the floor (issue 1150)", function()
			-- a fake font: every character is half its size wide
			local function measure(text: string, size: number): number
				return #text * size / 2
			end
			local function width(
				was: number?,
				price: number,
				p: number,
				w: number,
				gap: number
			): number
				local total = #ShopViewRules.priceText(price) * p / 2 + 2 * ShopViewRules.OUTLINE
				if was then
					total += gap + #tostring(was) * w / 2 + 2 * ShopViewRules.OUTLINE
				end
				return total + 2 * ShopViewRules.PAD
			end
			-- plenty of room: nothing changes, and the struck price sits four under the price
			local p, w, gap = ShopViewRules.fitPrice(299, 149, 24, 400, measure)
			expect(p).to.equal(24)
			expect(w).to.equal(20)
			expect(gap).to.equal(8)
			-- a narrow button: the gap narrows, then the price shrinks until the row fits
			for _, room in { 150, 145, 140 } do
				local p2, w2, gap2 = ShopViewRules.fitPrice(299, 149, 24, room, measure)
				expect(gap2).to.equal(4)
				expect(p2 < 24).to.equal(true)
				expect(width(299, 149, p2, w2, gap2) <= room).to.equal(true)
				expect(w2 >= ShopViewRules.FLOOR).to.equal(true)
			end
			-- the short layout's struck price (22 - 4 = 18) is lifted to the floor
			local _, w3 = ShopViewRules.fitPrice(299, 149, 22, 400, measure)
			expect(w3).to.equal(ShopViewRules.FLOOR)
			-- far too narrow: stops at the floor rather than going under it
			local p4, w4 = ShopViewRules.fitPrice(299, 149, 24, 10, measure)
			expect(p4).to.equal(ShopViewRules.FLOOR)
			expect(w4).to.equal(ShopViewRules.FLOOR)
			-- no struck price: only the price is fitted
			local p5 = ShopViewRules.fitPrice(nil, 199, 24, 400, measure)
			expect(p5).to.equal(24)
		end)

		it("writes the price in Robux, never a hurry", function()
			expect(ShopViewRules.priceText(199)).to.equal("199 Robux")
			local low = string.lower(ShopViewRules.EMPTY)
			expect(string.find(low, "hurry", 1, true)).to.equal(nil)
		end)
	end)

	describe("ShopViewRules.INFO", function()
		it(
			"keeps each info card to three short lines and only for real passes (issue 1255)",
			function()
				for key, info in ShopViewRules.INFO do
					expect(Passes.INFO[key] ~= nil).to.equal(true)
					expect(#info.lines >= 1 and #info.lines <= ShopViewRules.INFO_LINES).to.equal(
						true
					)
					for _, line in info.lines do
						expect(#line <= ShopViewRules.INFO_WIDTH).to.equal(true)
						expect(string.find(line, "Robux", 1, true)).to.equal(nil) -- the card has the price
					end
				end
				expect(ShopViewRules.infoOf("GoldenSponge") ~= nil).to.equal(true)
				expect(ShopViewRules.infoOf("SecondPetSlot") ~= nil).to.equal(true)
				expect(ShopViewRules.infoOf("DoubleCoins")).to.equal(nil)
			end
		)
	end)
end
