--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local SupplyViewRules = require(Shared:WaitForChild("SupplyViewRules"))

return function()
	describe("SupplyViewRules.PICTURES", function()
		it("gives every item a picture", function()
			for _, item in SupplyRules.ITEMS do
				expect(SupplyViewRules.PICTURES[item] ~= nil).to.equal(true)
			end
		end)
	end)

	describe("SupplyViewRules.pack", function()
		it("reads a pack's uses and price", function()
			expect(SupplyViewRules.pack(SupplyRules.SHAMPOO)).to.equal("10 for 120")
			expect(SupplyViewRules.pack(SupplyRules.BOMB)).to.equal("3 for 600")
		end)

		it("gives nothing for the reward only ribbon", function()
			expect(SupplyViewRules.pack(SupplyRules.RIBBON)).to.equal(nil)
		end)
	end)

	describe("SupplyViewRules.count", function()
		it("reads uses as x and a whole number", function()
			expect(SupplyViewRules.count(7)).to.equal("x7")
			expect(SupplyViewRules.count(0)).to.equal("x0")
		end)
	end)

	describe("SupplyViewRules.bombOdds", function()
		it("splits only Rare and rarer, adding to 100", function()
			local odds = SupplyViewRules.bombOdds({
				Common = 60,
				Uncommon = 26,
				Rare = 10,
				Epic = 3,
				Legendary = 1,
			})
			expect(#odds).to.equal(3)
			expect(odds[1].rarity).to.equal("Rare")
			expect(odds[1].percent).to.equal(71.4)
			expect(odds[2].percent).to.equal(21.4)
			expect(odds[3].percent).to.equal(7.2)
			local sum = 0
			for _, odd in odds do
				sum += odd.percent * 10
			end
			expect(math.floor(sum + 0.5)).to.equal(1000)
		end)

		it("leaves out a rarity that cannot come", function()
			local odds = SupplyViewRules.bombOdds({ Common = 80, Uncommon = 15, Rare = 5 })
			expect(#odds).to.equal(1)
			expect(odds[1].percent).to.equal(100)
		end)

		it("is empty when no rare cat can come", function()
			expect(#SupplyViewRules.bombOdds({ Common = 100 })).to.equal(0)
		end)

		it("adds to 100 at every tier", function()
			for tier = 1, #CatRules.TIERS do
				local odds = SupplyViewRules.bombOdds(CatRules.chancesAt(tier))
				local sum = 0
				for _, odd in odds do
					sum += odd.percent * 10
				end
				if #odds > 0 then
					expect(math.floor(sum + 0.5)).to.equal(1000)
				end
			end
		end)
	end)

	describe("SupplyViewRules.widestCount", function()
		it("is the longest count among the items", function()
			local items = { "BubbleShampoo", "SpeedySoap", "SilkRibbon" }
			expect(SupplyViewRules.widestCount({ BubbleShampoo = 7, SpeedySoap = 12 }, items)).to.equal(
				"x12"
			)
			expect(SupplyViewRules.widestCount({ BubbleShampoo = 99, CatnipBomb = 5 }, items)).to.equal(
				"x99"
			)
		end)

		it("is x0 with nothing held", function()
			expect(SupplyViewRules.widestCount({}, { "BubbleShampoo" })).to.equal("x0")
			expect(SupplyViewRules.widestCount({}, {})).to.equal("x0")
		end)
	end)

	describe("SupplyViewRules.percent", function()
		it("drops the point on whole numbers", function()
			expect(SupplyViewRules.percent(70)).to.equal("70%")
			expect(SupplyViewRules.percent(2.5)).to.equal("2.5%")
		end)
	end)
end
