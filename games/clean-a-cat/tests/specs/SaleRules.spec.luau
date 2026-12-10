--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Passes = require(Shared:WaitForChild("Passes"))
local Products = require(Shared:WaitForChild("Products"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))

local function on(flag: string): boolean
	return flag == SaleRules.FLAG
end

local function off(_flag: string): boolean
	return false
end

return function()
	describe("SaleRules", function()
		it("is off by default and has a regular price for every pass and product", function()
			expect(LiveFlags.OFF_BY_DEFAULT[SaleRules.FLAG]).to.equal(true)
			for _, key in Passes.KEYS do
				expect(SaleRules.REGULAR_PASSES[key]).to.be.ok()
			end
			for key in Products.NONE do
				expect(SaleRules.REGULAR_PRODUCTS[key]).to.be.ok()
			end
		end)

		it(
			"uses Derek's clean prices (issue 2689): coin ladder 25, 50, 100 on sale at 5, 20, 50; sponge 99 at 25",
			function()
				local regular = SaleRules.REGULAR_PASSES
				expect(regular.DoubleCoins).to.equal(25)
				expect(regular.TripleCoins).to.equal(50)
				expect(regular.QuadCoins).to.equal(100)
				expect(regular.GoldenSponge).to.equal(99)
				expect(SaleRules.salePriceOf("DoubleCoins", regular.DoubleCoins)).to.equal(5)
				expect(SaleRules.salePriceOf("TripleCoins", regular.TripleCoins)).to.equal(20)
				expect(SaleRules.salePriceOf("QuadCoins", regular.QuadCoins)).to.equal(50)
				expect(SaleRules.salePriceOf("GoldenSponge", regular.GoldenSponge)).to.equal(25)
				-- Second Builder and Extra Worker 99 (issue 2849); the others are half: 199 to 99; Every Pass is never on the sale
				expect(SaleRules.salePriceOf("SecondBuilder", regular.SecondBuilder)).to.equal(99)
				expect(SaleRules.salePriceOf("Lou", regular.Lou)).to.equal(99)
				expect(SaleRules.salePriceOf("SecondPetSlot", regular.SecondPetSlot)).to.equal(99)
				expect(SaleRules.salePriceOf("AllPasses", 399)).to.equal(399)
				expect(SaleRules.was(regular, "QuadCoins", 50, on)).to.equal(100)
				expect(SaleRules.salePrice(249)).to.equal(124)
				expect(SaleRules.salePrice(1)).to.equal(1)
			end
		)

		it(
			"every sale price is below its regular price and every pass price is a clean amount",
			function()
				for key, sale in SaleRules.SALE_PASSES do
					local regular = SaleRules.REGULAR_PASSES[key]
					expect(regular).to.be.ok()
					expect(sale < regular).to.equal(true)
				end
				for key, regular in SaleRules.REGULAR_PASSES do
					local sale = SaleRules.salePriceOf(key, regular)
					for _, price in { regular, sale } do
						-- clean: ends in 0, 5 or 9 (5, 20, 25, 99, 149, 199, 299)
						local last = price % 10
						expect(last == 0 or last == 5 or last == 9).to.equal(true)
					end
				end
			end
		)

		it("says the real percent off, rounded down, never a fixed 50%", function()
			expect(SaleRules.offWords(25, 5)).to.equal("80% off")
			expect(SaleRules.offWords(50, 20)).to.equal("60% off")
			expect(SaleRules.offWords(100, 50)).to.equal("50% off")
			expect(SaleRules.offWords(99, 25)).to.equal("70% off") -- 74.7, down to a multiple of 5 (issue 2863)
			expect(SaleRules.offWords(100, 97)).to.equal(nil) -- 3% shows no tag
			expect(SaleRules.shownPercent(62)).to.equal(60)
			expect(SaleRules.shownPercent(65)).to.equal(65)
			expect(SaleRules.shownPercent(4.9)).to.equal(0)
			expect(SaleRules.offWords(299, 149)).to.equal("50% off")
			expect(SaleRules.offWords(50, 50)).to.equal(nil)
			expect(SaleRules.offWords(50, 60)).to.equal(nil)
			expect(SaleRules.offWords(nil, 5)).to.equal(nil)
			expect(SaleRules.offWords(25, nil)).to.equal(nil)
		end)

		it(
			"strikes the regular price only with the sale on and the live price really lower",
			function()
				local regular = SaleRules.REGULAR_PASSES
				expect(SaleRules.was(regular, "TripleCoins", 20, on)).to.equal(50)
				expect(SaleRules.was(regular, "TripleCoins", 20, off)).to.equal(nil)
				expect(SaleRules.was(regular, "TripleCoins", 50, on)).to.equal(nil)
				expect(SaleRules.was(regular, "TripleCoins", 60, on)).to.equal(nil)
				expect(SaleRules.was(regular, "TripleCoins", nil, on)).to.equal(nil)
				expect(SaleRules.was(regular, "DoubleCoins", 5, on)).to.equal(25) -- on the sale since issue 2689
				expect(SaleRules.was(regular, "Nope", 1, on)).to.equal(nil)
				expect(string.find(string.lower(SaleRules.LABEL), "hurry", 1, true)).to.equal(nil)
			end
		)
	end)
end
