--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FuseAllRules = require(Shared:WaitForChild("FuseAllRules"))
local FuseAllViewRules = require(Shared:WaitForChild("FuseAllViewRules"))

local function kindOf(rarity: string, at: number?): string
	return (CrateRules.PETS[rarity] :: { string })[at or 1]
end

local function many(kind: string, star: number, from: number, count: number): { CrateRules.Pet }
	local out: { CrateRules.Pet } = {}
	for index = 0, count - 1 do
		table.insert(out, { id = from + index, kind = kind, star = star })
	end
	return out
end

local function join(...: { CrateRules.Pet }): { CrateRules.Pet }
	local out: { CrateRules.Pet } = {}
	for _, list in { ... } do
		for _, pet in list do
			table.insert(out, pet)
		end
	end
	return out
end

local function cardsOf(pets: { CrateRules.Pet }): { FuseAllViewRules.Card }
	return FuseAllViewRules.cards(FuseAllRules.plan(pets, nil))
end

return function()
	describe("FuseAllViewRules.cards", function()
		it("shows no card when nothing fuses", function()
			expect(#cardsOf(many(kindOf("Common"), 1, 1, 2))).to.equal(0)
		end)

		it("shows three pets becoming one a star higher", function()
			local cards = cardsOf(many(kindOf("Common"), 1, 1, 3))
			expect(#cards).to.equal(1)
			expect(cards[1].kind).to.equal(kindOf("Common"))
			expect(#cards[1].ins).to.equal(1)
			expect(cards[1].ins[1].star).to.equal(1)
			expect(cards[1].ins[1].count).to.equal(3)
			expect(#cards[1].outs).to.equal(1)
			expect(cards[1].outs[1].star).to.equal(2)
			expect(cards[1].outs[1].count).to.equal(1)
		end)

		it("folds a star cascade into one card: nine at one star become one at three", function()
			local plan = FuseAllRules.plan(many(kindOf("Common"), 1, 1, 9), nil)
			expect(#plan.rows).to.equal(2)
			local cards = FuseAllViewRules.cards(plan)
			expect(#cards).to.equal(1)
			expect(#cards[1].ins).to.equal(1)
			expect(cards[1].ins[1].count).to.equal(9)
			expect(#cards[1].outs).to.equal(1)
			expect(cards[1].outs[1].star).to.equal(3)
			expect(cards[1].outs[1].count).to.equal(1)
		end)

		it("shows both pets that come out, the best first", function()
			-- twelve at one star: four at two stars, three of which make one at three stars
			local cards = cardsOf(many(kindOf("Common"), 1, 1, 12))
			expect(#cards).to.equal(1)
			expect(#cards[1].outs).to.equal(2)
			expect(cards[1].outs[1].star).to.equal(3)
			expect(cards[1].outs[1].count).to.equal(1)
			expect(cards[1].outs[2].star).to.equal(2)
			expect(cards[1].outs[2].count).to.equal(1)
		end)

		it("shows pets of two stars going in", function()
			-- three at one star make one at two, which with two more at two stars makes one at three
			local kind = kindOf("Common")
			local cards = cardsOf(join(many(kind, 1, 1, 3), many(kind, 2, 10, 2)))
			expect(#cards).to.equal(1)
			expect(#cards[1].ins).to.equal(2)
			expect(cards[1].ins[1].star).to.equal(1)
			expect(cards[1].ins[1].count).to.equal(3)
			expect(cards[1].ins[2].star).to.equal(2)
			expect(cards[1].ins[2].count).to.equal(2)
			expect(#cards[1].outs).to.equal(1)
			expect(cards[1].outs[1].star).to.equal(3)
		end)

		it("gives each pet its own card, in the plan's order", function()
			local pets = join(many(kindOf("Common"), 1, 1, 3), many(kindOf("Rare"), 1, 10, 3))
			local cards = cardsOf(pets)
			expect(#cards).to.equal(2)
			expect(cards[1].kind).to.equal(kindOf("Rare"))
			expect(cards[2].kind).to.equal(kindOf("Common"))
		end)

		it("counts the same pets in and out as the plan", function()
			local pets = join(
				many(kindOf("Common"), 1, 1, 12),
				many(kindOf("Rare"), 1, 20, 9),
				many(kindOf("Epic"), 2, 40, 4)
			)
			local plan = FuseAllRules.plan(pets, nil)
			local used, made = FuseAllRules.counts(plan)
			local cardUsed, cardMade = FuseAllViewRules.counts(FuseAllViewRules.cards(plan))
			expect(cardUsed).to.equal(used)
			expect(cardMade).to.equal(made)
		end)
	end)

	describe("FuseAllViewRules.sides", function()
		it("is one a side for plain fuses and two where a card has two groups", function()
			local ins, outs = FuseAllViewRules.sides(cardsOf(many(kindOf("Common"), 1, 1, 3)))
			expect(ins).to.equal(1)
			expect(outs).to.equal(1)
			ins, outs = FuseAllViewRules.sides(cardsOf(many(kindOf("Common"), 1, 1, 12)))
			expect(ins).to.equal(1)
			expect(outs).to.equal(2)
		end)
	end)

	describe("FuseAllViewRules.fit", function()
		it("gives a short phone two cards side by side with no scroll", function()
			local fit = FuseAllViewRules.fit(640, 110, 2, 1, 1, true)
			expect(fit.scrolls).to.equal(false)
			expect(fit.cols).to.equal(2)
			expect(fit.lines).to.equal(1)
			expect(2 * fit.cardW + FuseAllViewRules.GAP <= 640).to.equal(true)
		end)

		it("takes the biggest look that shows every card", function()
			local roomy = FuseAllViewRules.fit(1000, 420, 2, 1, 1, false)
			expect(roomy.tier).to.equal(FuseAllViewRules.BIG)
			expect(roomy.scrolls).to.equal(false)
			local tight = FuseAllViewRules.fit(1000, 180, 4, 1, 1, false)
			expect(tight.tier).to.equal(FuseAllViewRules.FULL)
			expect(tight.scrolls).to.equal(false)
		end)

		it("lays few cards in rows from the top rather than side by side", function()
			local fit = FuseAllViewRules.fit(1000, 420, 2, 1, 1, false)
			expect(fit.cols).to.equal(1)
			expect(fit.lines).to.equal(2)
		end)

		it("scrolls at the smallest look when the cards cannot all show", function()
			local fit = FuseAllViewRules.fit(640, 110, 9, 1, 1, true)
			expect(fit.scrolls).to.equal(true)
			expect(fit.tier).to.equal(FuseAllViewRules.SHORT)
			expect(fit.height > 110).to.equal(true)
		end)

		it("never makes a card wider than the room", function()
			local fit = FuseAllViewRules.fit(200, 110, 3, 2, 2, true)
			expect(fit.cardW <= 200).to.equal(true)
			expect(fit.cols).to.equal(1)
		end)

		it("never puts more across than there are cards", function()
			local fit = FuseAllViewRules.fit(2000, 60, 1, 1, 1, false)
			expect(fit.cols).to.equal(1)
		end)
	end)

	describe("FuseAllViewRules words", function()
		it("says a card in words", function()
			local cards = cardsOf(many(kindOf("Common"), 1, 1, 9))
			expect(FuseAllViewRules.says(cards[1])).to.equal(
				`{kindOf("Common")}: 9 at star 1 become 1 at star 3`
			)
		end)

		it("says how many pets the button fuses and what comes of them", function()
			expect(FuseAllViewRules.goWords(12)).to.equal("Fuse 12 pets")
			expect(FuseAllViewRules.sumWords(12, 2)).to.equal("12 pets become 2 stronger pets")
			expect(FuseAllViewRules.sumWords(3, 1)).to.equal("3 pets become 1 stronger pet")
		end)
	end)
end
