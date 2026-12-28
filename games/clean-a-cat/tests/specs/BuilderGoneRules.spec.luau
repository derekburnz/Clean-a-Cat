--!strict
-- BuilderGoneRules (issue 4735, switch builderGone): the Second Builder pass and the Finish now buys leave the game, and
-- nobody loses what they paid for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AllPassesRules = require(Shared:WaitForChild("AllPassesRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuilderGoneRules = require(Shared:WaitForChild("BuilderGoneRules"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local FinishRules = require(Shared:WaitForChild("FinishRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local PassInfoRules = require(Shared:WaitForChild("PassInfoRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local Products = require(Shared:WaitForChild("Products"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))

local function flags(...: string): (flag: string) -> boolean
	local list = { ... }
	return function(flag: string): boolean
		return table.find(list, flag) ~= nil
	end
end
local function owning(...: string): (key: string) -> boolean
	return flags(...)
end
local function yes(_key: string): boolean
	return true
end

local GONE, NEEDS = "builderGone", "buildInstant"
local on = flags(GONE, NEEDS)

return function()
	describe("BuilderGoneRules (issue 4735)", function()
		it("is a switch, off by default, that works only with buildInstant", function()
			expect(BuilderGoneRules.FLAG).to.equal(GONE)
			expect(BuilderGoneRules.NEEDS).to.equal(BuildRules.ALL_NOW_FLAG)
			expect(LiveFlags.OFF_BY_DEFAULT[GONE]).to.equal(true)
			expect(BuilderGoneRules.on(nil)).to.equal(false)
			expect(BuilderGoneRules.on(flags(GONE))).to.equal(false)
			expect(BuilderGoneRules.on(flags(NEEDS))).to.equal(false)
			expect(BuilderGoneRules.on(on)).to.equal(true)
			expect(BuilderGoneRules.EVERY).to.equal(AllPassesRules.KEY)
			expect(Passes.INFO[BuilderGoneRules.MARK]).to.equal(nil)
		end)

		it("takes the pass, and only it, off sale and off every card", function()
			local none = owning()
			for _, key in Passes.KEYS do
				local gone = key == "SecondBuilder"
				expect(BuilderGoneRules.gone(key, on)).to.equal(gone)
				for _, owns in { none, owning(key) } do
					for _, call in { Passes.offered, Passes.shown } do
						expect(call(key, owns, on)).to.equal(not gone and call(key, owns, flags()))
						expect(call(key, owns, flags(GONE))).to.equal(call(key, owns, flags()))
					end
				end
			end
			expect(Passes.offered("SecondBuilder", none, flags(NEEDS))).to.equal(true)
			expect(PassInfoRules.infoOf("SecondBuilder", on)).to.equal(nil)
			expect(ShopViewRules.infoOf("SecondBuilder", on)).to.equal(nil)
			local cards = ShopViewRules.cards(function(key: string): unknown
				return if key == "GoldenSponge" then nil else 99
			end, none, on)
			expect(#cards).to.equal(3) -- 2x Coins, the Extra Worker and the second pet slot
			for _, card in cards do
				expect(card.key ~= "SecondBuilder").to.equal(true)
			end
		end)

		it("keeps Every Pass's saving equal to what is on sale", function()
			local function value(isOn: (flag: string) -> boolean): AllPassesRules.Value?
				return AllPassesRules.value(
					Passes.KEYS,
					yes,
					owning(),
					isOn,
					function(key: string): number?
						return SaleRules.REGULAR_PASSES[key]
					end,
					399
				)
			end
			local before, after = value(flags()), value(on)
			assert(before ~= nil and after ~= nil, "a saving")
			expect(before.each - after.each).to.equal(SaleRules.REGULAR_PASSES.SecondBuilder)
			expect(before.saves - after.saves).to.equal(SaleRules.REGULAR_PASSES.SecondBuilder)
			local info = PassInfoRules.infoOf(AllPassesRules.KEY, on)
			local old = PassInfoRules.infoOf(AllPassesRules.KEY, flags())
			assert(info ~= nil and old ~= nil, "Every Pass's info")
			expect(#info.pics).to.equal(#old.pics - 1)
			for _, pic in info.pics do
				expect(pic.icon ~= "ShopBuilder2").to.equal(true)
			end
		end)

		it("puts the Extra Worker in the Starter Pack at the same true total", function()
			local BUILDER, TRIPLE = StarterRules.BUILDER_FLAG, StarterRules.TRIPLE_FLAG
			for _, more in { { BUILDER }, { BUILDER, TRIPLE } } do
				local was = StarterRules.contents(flags(NEEDS, table.unpack(more)))
				local list = StarterRules.contents(flags(GONE, NEEDS, table.unpack(more)))
				expect(#list).to.equal(3)
				local sumWas, sum = 0, 0
				for index, key in list do
					expect(key ~= "SecondBuilder").to.equal(true)
					expect(key).to.equal(
						if was[index] == "SecondBuilder" then "Lou" else was[index]
					)
					expect(StarterRules.NAMES[key]).to.be.ok()
					sumWas += SaleRules.REGULAR_PASSES[was[index]]
					sum += SaleRules.REGULAR_PASSES[key]
				end
				expect(sum).to.equal(sumWas)
				local items = StarterViewRules.items(function(key: string): unknown
					return SaleRules.REGULAR_PASSES[key]
				end, flags(GONE, NEEDS, table.unpack(more)))
				expect((StarterViewRules.saving(items, 199))).to.equal(sum)
				expect(#items).to.equal(3)
				for _, item in items do
					local words = string.lower(item.name .. " " .. item.what)
					expect(string.find(words, "build", 1, true)).to.equal(nil)
				end
			end
			-- the packs with no builder in them stay as they are
			expect(StarterRules.contents(on)).to.equal(StarterRules.CONTENTS)
			expect(StarterRules.contents(flags(GONE, NEEDS, TRIPLE))).to.equal(
				StarterRules.TRIPLE_CONTENTS
			)
			expect(StarterRules.listText(StarterRules.TRIPLE_HELPER_CONTENTS, StarterRules.PET)).to.equal(
				"Midas, a second pet slot, 3x Coins and an Extra Worker"
			)
			local bought = { SecondPetSlot = true, TripleCoins = true, Lou = true }
			expect(StarterRules.boughtBefore(bought, on)).to.equal(true)
			expect(StarterRules.boughtBefore(bought, flags())).to.equal(false)
			expect(StarterRules.boughtBefore(bought)).to.equal(false)
		end)

		it("owes an owner one swap, once", function()
			local passes: { [string]: boolean } = { SecondBuilder = true }
			expect(BuilderGoneRules.due(passes, on)).to.equal(true)
			expect(BuilderGoneRules.due(passes, flags(GONE))).to.equal(false)
			expect(BuilderGoneRules.due({}, on)).to.equal(false)
			expect(BuilderGoneRules.due({ Lou = true }, on)).to.equal(false)
			expect(BuilderGoneRules.due({ AllPasses = true }, on)).to.equal(true)
			passes[BuilderGoneRules.MARK] = true
			expect(BuilderGoneRules.due(passes, on)).to.equal(false)
		end)

		it("owes none for an Every Pass bought after the pass left", function()
			local passes: { [string]: boolean } = {}
			BuilderGoneRules.boughtNow(passes, "Lou", on)
			BuilderGoneRules.boughtNow(passes, "AllPasses", flags(NEEDS)) -- sold with the builder still in it
			expect(next(passes)).to.equal(nil)
			BuilderGoneRules.boughtNow(passes, "AllPasses", on)
			passes.AllPasses = true
			expect(BuilderGoneRules.due(passes, on)).to.equal(false)
			-- one who holds the builder already is still owed for it
			local owner: { [string]: boolean } = { SecondBuilder = true }
			BuilderGoneRules.boughtNow(owner, "AllPasses", on)
			expect(BuilderGoneRules.due(owner, on)).to.equal(true)
		end)

		it("picks the first thing they do not own, worth the pass's price or more", function()
			local pass = SaleRules.SALE_PASSES.SecondBuilder
			local packs = { "Next", "Other" }
			local first = BuilderGoneRules.pick(owning(), packs)
			expect(first.key).to.equal("Lou")
			local second = BuilderGoneRules.pick(owning("Lou"), packs)
			expect(second.key).to.equal("SecondPetSlot")
			for _, key in BuilderGoneRules.SWAPS do
				expect(Passes.INFO[key]).to.be.ok()
				expect(SaleRules.salePriceOf(key, SaleRules.REGULAR_PASSES[key]) >= pass).to.equal(
					true
				)
			end
			expect(SaleRules.REGULAR_PASSES.Lou >= SaleRules.REGULAR_PASSES.SecondBuilder).to.equal(
				true
			)
			local third = BuilderGoneRules.pick(owning("Lou", "SecondPetSlot"), packs)
			expect(third.kind).to.equal("pack")
			expect(third.key).to.equal("Next")
			for _, key in LooksPackRules.KEYS do
				expect(SaleRules.REGULAR_PRODUCTS[key] >= pass).to.equal(true)
			end
			local last = BuilderGoneRules.pick(owning("Lou", "SecondPetSlot"), {})
			expect(last.kind).to.equal("coins")
			expect(last.coins).to.equal(BuilderGoneRules.COINS)
		end)

		it("pays every Finish now in the coins a saved one is worth", function()
			expect(#BuilderGoneRules.FINISH_COINS).to.equal(#FinishRules.TIERS)
			for index, tier in FinishRules.TIERS do
				expect(Products.IDS[tier.key]).to.be.ok()
				expect(BuilderGoneRules.FINISH_COINS[index] > 0).to.equal(true)
			end
			-- what the CatPass pays for a saved Finish now it can't give
			local looked = 0
			for _, season in CatPassRules.SEASONS do
				for _, track in { "free", "paid" } do
					for _, reward in CatPassRules.rewards(season, track) do
						if reward.kind == "credit" then
							looked += 1
							local each = (reward.worth :: number) / (reward.count :: number)
							expect(each).to.equal(
								BuilderGoneRules.FINISH_COINS[reward.tier :: number]
							)
						end
					end
				end
			end
			expect(looked > 0).to.equal(true)
			expect(BuilderGoneRules.COINS).to.equal(
				BuilderGoneRules.FINISH_COINS[#BuilderGoneRules.FINISH_COINS]
			)
		end)
	end)
end
