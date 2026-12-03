--!strict
return function()
	local CheckinRules = require(game:GetService("ReplicatedStorage").Shared.CheckinRules)

	describe("CheckinRules", function()
		it("waits for 3:45 of play before the very first card", function()
			local card: CheckinRules.CheckIn = { days = 0, lastDay = 0 }
			expect(CheckinRules.ready(card, 100, 200)).to.equal(nil)
			expect(CheckinRules.ready(card, 100, 225)).to.equal(1)
		end)

		it("gives one day a day, counting days played, not days in a row", function()
			local card: CheckinRules.CheckIn = { days = 0, lastDay = 0 }
			local day, reward = CheckinRules.claim(card, 100, 300)
			expect(day).to.equal(1)
			expect((reward :: CheckinRules.Reward).coins).to.equal(50)
			expect(CheckinRules.claim(card, 100, 9999)).to.equal(nil) -- twice the same day: nothing
			expect(CheckinRules.ready(card, 100, 0)).to.equal(nil)
			-- a week away: the next day played is day 2, the good crate, and no play time is needed now
			day, reward = CheckinRules.claim(card, 107, 0)
			expect(day).to.equal(2)
			expect((reward :: CheckinRules.Reward).crate).to.equal("good")
		end)

		it("starts again after day 7 and never goes back in time", function()
			local card: CheckinRules.CheckIn = { days = 7, lastDay = 50 }
			expect(CheckinRules.ready(card, 51, 0)).to.equal(1)
			expect(CheckinRules.ready(card, 49, 0)).to.equal(nil) -- a clock that went back
			expect(CheckinRules.nextDay({ days = 0 / 0, lastDay = 0 })).to.equal(1)
		end)

		it("has the tuning's seven rewards", function()
			local texts = {}
			for _, reward in CheckinRules.REWARDS do
				table.insert(texts, reward.text)
			end
			expect(table.concat(texts, ", ")).to.equal(
				"50 coins, Good crate, 100 coins, Silk bow, 200 coins, 300 coins, Crate"
			)
		end)
	end)

	describe("CheckinRules checkinPlus", function()
		it("grows the week count by a half each card, up to 2.5", function()
			expect(CheckinRules.weekTimes(nil)).to.equal(1)
			expect(CheckinRules.weekTimes(0)).to.equal(1)
			expect(CheckinRules.weekTimes(1)).to.equal(1.5)
			expect(CheckinRules.weekTimes(3)).to.equal(2.5)
			expect(CheckinRules.weekTimes(10)).to.equal(2.5)
			expect(CheckinRules.weekTimes(0 / 0)).to.equal(1)
		end)

		it("scales only the scaled coins, and says so on the card", function()
			local list = CheckinRules.rewards(true)
			expect(CheckinRules.coinsFor(list[1], 2)).to.equal(300)
			expect(CheckinRules.textFor(list[1], 2)).to.equal("300 coins")
			expect(CheckinRules.coinsFor(list[2], 2)).to.equal(0)
			expect(CheckinRules.textFor(list[2], 2)).to.equal("Good crate") -- oddsLook off by default
			expect(CheckinRules.textFor(list[7], 1.5)).to.equal("Star crate + 1500 coins")
			expect(list[7].crate).to.equal("star")
			expect(list[3].lucky).to.equal(CheckinRules.LUCKY_SECONDS)
		end)

		it("finishes a card on day 7 and moves the week count on", function()
			local card: CheckinRules.CheckIn = { days = 6, lastDay = 10, weeks = 0 }
			local day, reward = CheckinRules.claim(card, 11, 9999, true)
			expect(day).to.equal(7)
			expect((reward :: any).crate).to.equal("star")
			expect(card.weeks).to.equal(1)
			day = CheckinRules.claim(card, 12, 9999, true)
			expect(day).to.equal(1)
			expect(card.weeks).to.equal(1)
		end)

		it("keeps the first card's rewards with the switch off", function()
			local card: CheckinRules.CheckIn = { days = 1, lastDay = 10 }
			local _, reward = CheckinRules.claim(card, 11, 9999)
			expect(reward).to.equal(CheckinRules.REWARDS[2])
		end)

		it("picks the next bow not owned, and none with all owned", function()
			local tiers = { "Ribbon", "Silk", "Satin", "Golden" }
			expect(CheckinRules.nextBow(tiers, { Ribbon = true })).to.equal("Silk")
			expect(
				CheckinRules.nextBow(
					tiers,
					{ Ribbon = true, Silk = true, Satin = true, Golden = true }
				)
			).to.equal(nil)
		end)

		it("counts Lucky Hour down by play time, never below 0", function()
			expect(CheckinRules.luckyLeft(900, 5)).to.equal(895)
			expect(CheckinRules.luckyLeft(3, 5)).to.equal(0)
			expect(CheckinRules.luckyLeft(nil, 5)).to.equal(0)
		end)
	end)
end
