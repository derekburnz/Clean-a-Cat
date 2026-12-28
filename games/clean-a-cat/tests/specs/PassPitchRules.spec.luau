--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local PassPitchRules = require(Shared:WaitForChild("PassPitchRules"))

local SEASON = CatPassRules.SEASONS[1]

local function paid(xmas: boolean): { CatPassRules.Reward }
	return CatPassRules.rewards(SEASON, CatPassRules.PAID, true, xmas)
end

local function state(level: number, owned: boolean): CatPassRules.State
	return {
		season = 1,
		daysLeft = 12,
		points = level * 100,
		level = level,
		inLevel = 0,
		free = {},
		paid = {},
		owned = owned,
		paidOn = true,
	}
end

return function()
	describe("PassPitchRules", function()
		it(
			"shows every paid look and the pet, the event's and the season's own, by level",
			function()
				local cards = PassPitchRules.cards(paid(true))
				expect(#cards).to.equal(11)
				expect(cards[1].item).to.equal("ReindeerAntlers")
				expect(cards[2].item).to.equal("FlowerCrown")
				expect(cards[11].item).to.equal("Pompom")
				expect(cards[11].level).to.equal(30)
				for index = 2, #cards do
					expect(cards[index].level >= cards[index - 1].level).to.equal(true)
				end
			end
		)

		it("promises no event look once the event is over", function()
			local cards = PassPitchRules.cards(paid(false))
			expect(#cards).to.equal(6)
			expect(cards[1].item).to.equal("FlowerCrown")
		end)

		it("says by when an event prize must be claimed, and only then", function()
			local during = PassPitchRules.cards(paid(true))
			expect(during[1].by).to.equal("Jan 3")
			expect(during[2].by).to.equal(nil)
			expect(PassPitchRules.eventNote(during)).to.equal("Winter Bells prizes: claim by Jan 3")
			expect(PassPitchRules.eventNote(PassPitchRules.cards(paid(false)))).to.equal(nil)
		end)

		it("puts no event prize beside the price", function()
			local during = PassPitchRules.cards(paid(true))
			expect(PassPitchRules.star(during, "theme").item).to.equal("Lilac")
			expect(PassPitchRules.star(during, "pet").item).to.equal("Pompom")
		end)

		-- (issue 4769) season 2's page: every look, the accessories too, each with its own picture
		it("shows season 2's paid looks and pet, each with a picture", function()
			local two = CatPassRules.SEASONS[2]
			for _, early in { false, true } do
				local cards =
					PassPitchRules.cards(CatPassRules.rewards(two, CatPassRules.PAID, early, true))
				expect(#cards).to.equal(6)
				expect(cards[1].item).to.equal("RainbowCloud")
				expect(cards[6].item).to.equal("Snooze")
				for _, card in cards do
					expect(card.picture ~= "").to.equal(true)
					expect(card.by).to.equal(nil)
				end
				expect(PassPitchRules.star(cards, "theme").item).to.equal("StarryNight")
			end
		end)

		it("has a place for a picture of every card", function()
			for _, card in PassPitchRules.cards(paid(true)) do
				expect(PassPitchRules.PICS[card.item]).to.be.ok()
			end
		end)

		it("adds up the coins and the Finish nows of the paid track", function()
			local coins, finishes = 0, 0
			for _, reward in paid(false) do
				coins += reward.coins or 0
				finishes += if reward.kind == "credit" then reward.count or 1 else 0
			end
			local more = PassPitchRules.extras(paid(false))
			expect(more.coins).to.equal(coins)
			expect(more.finishes).to.equal(finishes)
			expect(finishes).to.equal(10)
		end)

		it("adds up the 2x coins time in place of the Finish nows (noSkipRewards)", function()
			local more = PassPitchRules.extras(
				CatPassRules.rewards(SEASON, CatPassRules.PAID, true, false, true)
			)
			expect(more.finishes).to.equal(0)
			expect(more.boost).to.equal(4 * 3600)
			expect(more.coins).to.equal(PassPitchRules.extras(paid(false)).coins)
			expect(PassPitchRules.boostText(more.boost)).to.equal("4 h")
			expect(PassPitchRules.boostText(75 * 60)).to.equal("75 min")
			expect(PassPitchRules.boostText(900)).to.equal("15 min")
		end)

		it("says how many rewards a buyer gets at once, as many as the buy gives", function()
			local pass = CatPassRules.clean({ season = 1, points = 640 })
			local given = CatPassRules.buy(pass, SEASON) :: { CatPassRules.Reward }
			expect(PassPitchRules.ready(state(6, false))).to.equal(#given)
			expect(PassPitchRules.promise(state(6, false))).to.equal("Get 6 rewards right away")
			expect(PassPitchRules.promise(state(1, false))).to.equal("Get 1 reward right away")
			expect(PassPitchRules.promise(state(0, false))).to.equal("A prize on every level")
			expect(PassPitchRules.ready(state(6, true))).to.equal(0)
		end)

		it("crosses out a price only on a real sale", function()
			local function on(): boolean
				return true
			end
			local function off(): boolean
				return false
			end
			expect(PassPitchRules.sale("CatPass1", 199, on, 0)).to.equal(nil)
			expect(PassPitchRules.sale("CatPass1", 99, off, 0)).to.equal(nil)
			local sale = PassPitchRules.sale("CatPass1", 99, on, 0) :: PassPitchRules.Sale
			expect(sale.was).to.equal(199)
			expect(sale.off).to.equal("50% off")
			expect(PassPitchRules.sale("CatPass1", 99, on, 1799020800)).to.equal(nil)
		end)

		it("puts one to four cards side by side", function()
			expect(PassPitchRules.columns(100, 150)).to.equal(1)
			expect(PassPitchRules.columns(480, 150)).to.equal(3)
			expect(PassPitchRules.columns(2000, 150)).to.equal(4)
		end)

		it("groups big numbers", function()
			expect(PassPitchRules.grouped(950)).to.equal("950")
			expect(PassPitchRules.grouped(114000)).to.equal("114,000")
			expect(PassPitchRules.grouped(1234567)).to.equal("1,234,567")
		end)
	end)
end
