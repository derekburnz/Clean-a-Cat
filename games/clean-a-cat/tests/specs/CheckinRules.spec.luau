--!strict
return function()
	local CheckinRules = require(game:GetService("ReplicatedStorage").Shared.CheckinRules)

	describe("CheckinRules", function()
		it("waits for 3:45 of play before the very first card", function()
			local card: CheckinRules.CheckIn = { days = 0, lastDay = 0 }
			expect(CheckinRules.ready(card, 100, 200)).to.equal(nil)
			expect(CheckinRules.ready(card, 100, 225)).to.equal(1)
		end)

		it(
			"has a new save's first gift ready from the start with dailyGoal (issue 4136)",
			function()
				local card: CheckinRules.CheckIn = { days = 0, lastDay = 0 }
				local function flags(on: { [string]: boolean }): (string) -> boolean
					return function(flag: string): boolean
						return on[flag] == true
					end
				end
				local both = CheckinRules.firstAt(flags({ dailyGoal = true, checkinTap = true }))
				expect(both).to.equal(0)
				expect(CheckinRules.ready(card, 100, 0, both)).to.equal(1)
				local day = CheckinRules.claim(card, 100, 0, false, true, both)
				expect(day).to.equal(1)
				expect(CheckinRules.ready(card, 100, 0, both)).to.equal(nil) -- one a day still
				-- switch off, or a card that opens by itself: the wait stays
				expect(CheckinRules.firstAt(flags({}))).to.equal(CheckinRules.FIRST_AT)
				expect(CheckinRules.firstAt(flags({ dailyGoal = true }))).to.equal(
					CheckinRules.FIRST_AT
				)
				expect(CheckinRules.firstAt(flags({ checkinTap = true }))).to.equal(
					CheckinRules.FIRST_AT
				)
				local fresh: CheckinRules.CheckIn = { days = 0, lastDay = 0 }
				expect(CheckinRules.ready(fresh, 100, 0, CheckinRules.FIRST_AT)).to.equal(nil)
				expect(CheckinRules.claim(fresh, 100, 0, false, true)).to.equal(nil)
			end
		)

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

	describe("CheckinRules checkinBest (issue 1937)", function()
		it("has no bow and no plain coin day", function()
			local list = CheckinRules.rewards(true, true)
			expect(#list).to.equal(CheckinRules.DAYS)
			for day, reward in list do
				expect(reward.bow).to.equal(nil)
				expect(reward.nextBow).to.equal(nil)
				local other = reward.crate or reward.lucky or reward.supplies or reward.credit
				expect(other ~= nil).to.equal(true)
				if day < CheckinRules.DAYS then
					expect(reward.coins).to.equal(nil)
				end
			end
			-- and the list is the same with checkinPlus off
			expect(CheckinRules.rewards(false, true)).to.equal(list)
			expect(CheckinRules.rewards(true, false)).to.equal(CheckinRules.PLUS_REWARDS)
			expect(CheckinRules.rewards(false, nil)).to.equal(CheckinRules.REWARDS)
		end)

		it("pays Design's seven days", function()
			local list = CheckinRules.rewards(true, true)
			expect(list[1].crate).to.equal("good")
			local pack = list[2].supplies :: { CheckinRules.Supply }
			expect(pack[1].item .. pack[1].uses .. pack[2].item .. pack[2].uses).to.equal(
				"BubbleShampoo5SpeedySoap5"
			)
			expect(list[3].credit).to.equal(2)
			expect(list[4].crate).to.equal("normal")
			expect(list[4].crates).to.equal(2)
			expect(list[5].lucky).to.equal(CheckinRules.LUCKY_SECONDS)
			expect(list[6].credit).to.equal(3)
			local bombs = list[6].supplies :: { CheckinRules.Supply }
			expect(bombs[1].item .. bombs[1].uses).to.equal("CatnipBomb3")
			expect(list[7].crate).to.equal("star")
			-- a saved Finish now that cannot be given (finishNow off) has a worth in coins
			expect((list[3].worth :: number) > 0).to.equal(true)
			expect((list[6].worth :: number) > (list[3].worth :: number)).to.equal(true)
		end)

		it("changes only day 7's coins with the week count", function()
			for day, reward in CheckinRules.rewards(true, true) do
				local one, two = CheckinRules.coinsFor(reward, 1), CheckinRules.coinsFor(reward, 2)
				if day == CheckinRules.DAYS then
					expect(one).to.equal(1000)
					expect(two).to.equal(2000)
				else
					expect(one).to.equal(0)
					expect(two).to.equal(0)
				end
			end
		end)

		it("moves the week count on at day 7 with checkinPlus off too", function()
			local card: CheckinRules.CheckIn = { days = 6, lastDay = 10, weeks = 0 }
			local day, reward = CheckinRules.claim(card, 11, 9999, false, true)
			expect(day).to.equal(7)
			expect((reward :: any).crate).to.equal("star")
			expect(card.weeks).to.equal(1)
			local nextDay, first = CheckinRules.claim(card, 12, 9999, false, true)
			expect(nextDay).to.equal(1)
			expect((first :: any).crate).to.equal("good")
		end)

		it("works as checkinPlus with either switch on", function()
			local function only(flag: string): (string) -> boolean
				return function(asked: string): boolean
					return asked == flag
				end
			end
			expect(CheckinRules.plusOn(only(CheckinRules.PLUS_FLAG))).to.equal(true)
			expect(CheckinRules.plusOn(only(CheckinRules.BEST_FLAG))).to.equal(true)
			expect(CheckinRules.plusOn(only("other"))).to.equal(false)
		end)

		it("gives no saved Finish now with checkinNoSkip or noSkipRewards on", function()
			for _, key in { CheckinRules.NO_SKIP_FLAG, CheckinRules.NO_SKIPS_FLAG } do
				local on = CheckinRules.noSkip(function(flag: string): boolean
					return flag == key
				end)
				expect(on).to.equal(true)
				for _, reward in CheckinRules.rewards(true, true, on, false) do
					expect(reward.credit).to.equal(nil)
				end
			end
			expect(CheckinRules.noSkip(function(_flag: string): boolean
				return false
			end)).to.equal(false)
		end)

		it("says how long a build a saved Finish now covers", function()
			expect(CheckinRules.creditText(1)).to.equal("2 min")
			expect(CheckinRules.creditText(2)).to.equal("1 h")
			expect(CheckinRules.creditText(3)).to.equal("4 h")
			expect(CheckinRules.creditText(5)).to.equal(nil) -- any build
			expect(CheckinRules.creditText(9)).to.equal(nil)
			expect(CheckinRules.creditText(nil)).to.equal(nil)
		end)
	end)

	describe("CheckinRules checkinNoSkip (issue 3288)", function()
		it("gives no saved Finish now on any day", function()
			local list = CheckinRules.rewards(false, true, true)
			expect(#list).to.equal(CheckinRules.DAYS)
			for _, reward in list do
				expect(reward.credit).to.equal(nil)
				expect(reward.bow).to.equal(nil)
			end
		end)

		it("changes only days 3 and 6 of the checkinBest list", function()
			local list = CheckinRules.rewards(false, true, true)
			for _, day in { 1, 2, 4, 5, 7 } do
				expect(list[day]).to.equal(CheckinRules.BEST_REWARDS[day])
			end
			local bombs = list[3].supplies :: { CheckinRules.Supply }
			expect(#bombs).to.equal(1)
			expect(bombs[1].item).to.equal("CatnipBomb")
			expect(bombs[1].uses).to.equal(3)
			expect(list[3].coins).to.equal(nil)
			expect(list[6].crate).to.equal("good")
			expect(list[6].crates).to.equal(2)
			expect(list[6].supplies).to.equal(nil)
		end)

		it("names two good crates with their count", function()
			local function royal(flag: string): boolean
				return flag == "crateTypes" or flag == "crateKinds"
			end
			local list = CheckinRules.rewards(false, true, true)
			expect(CheckinRules.nameOf(list[6], royal)).to.equal("2 Royal Crates")
			expect(CheckinRules.nameOf(list[1], royal)).to.equal("Royal Crate")
			expect(CheckinRules.textFor(list[6], 1, royal)).to.equal("2 Royal Crates")
		end)

		it("needs checkinBest, and stays off unless asked", function()
			expect(CheckinRules.rewards(false, true, false)).to.equal(CheckinRules.BEST_REWARDS)
			expect(CheckinRules.rewards(false, true)).to.equal(CheckinRules.BEST_REWARDS) -- the switch is off
			expect(CheckinRules.rewards(true, false, true)).to.equal(CheckinRules.PLUS_REWARDS)
			expect(CheckinRules.rewards(false, false, true)).to.equal(CheckinRules.REWARDS)
		end)

		it("takes the day and pays the new list's gift through claim", function()
			local checkin: CheckinRules.CheckIn = { days = 2, lastDay = 10 }
			local day = CheckinRules.ready(checkin, 11, 9999)
			expect(day).to.equal(3)
			expect(CheckinRules.rewards(false, true, true)[day :: number].short).to.equal("3 Bombs")
		end)
	end)

	describe("CheckinRules dailyRich (issue 4739)", function()
		local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)
		local list = CheckinRules.rewards(false, true, true, true)

		it("takes the list's place only when asked, with checkinBest on", function()
			expect(#list).to.equal(CheckinRules.DAYS)
			expect(list).to.equal(CheckinRules.RICH_REWARDS)
			expect(CheckinRules.rewards(true, true, false, true)).to.equal(list)
			expect(CheckinRules.rewards(false, true, true, false)).to.equal(
				CheckinRules.NO_SKIP_REWARDS
			)
			expect(CheckinRules.rewards(false, true, true)).to.equal(CheckinRules.NO_SKIP_REWARDS) -- the switch is off
			expect(CheckinRules.rewards(true, false, true, true)).to.equal(
				CheckinRules.PLUS_REWARDS
			)
		end)

		it("gives a sure Epic pet on day 2 and a sure Legendary on day 7", function()
			expect(CrateRules.rarityOf(list[2].pet :: string)).to.equal("Epic")
			expect(CrateRules.rarityOf(list[7].pet :: string)).to.equal("Legendary")
			-- pets off: something is still paid
			expect((list[2].worth :: number) > 0).to.equal(true)
			expect((list[7].worth :: number) > (list[2].worth :: number)).to.equal(true)
			for _, reward in list do
				expect(reward.credit).to.equal(nil) -- no build skips (issue 3288)
				expect(reward.bow).to.equal(nil)
			end
		end)

		it("is never worth less than the day before, from day 2 on", function()
			-- a pet is worth how many times rarer than a Common its rarity is in the Bubble Crate
			local chances = CrateRules.TYPE_CHANCES.normal
			local function worth(rarity: string): number
				return chances.Common / chances[rarity]
			end
			local before = 0
			for day, reward in list do
				local value = 0
				if reward.pet then
					value = worth(CrateRules.rarityOf(reward.pet) :: string)
				elseif reward.crate then
					for _, entry in CrateRules.odds(reward.crate, true, true) do
						value += entry.percent / 100 * worth(entry.rarity) * (reward.crates or 1)
					end
				end
				if value < before then
					error(`day {day} is worth {value}, the day before {before}`)
				end
				before = value
			end
			expect(before).to.equal(14) -- day 7, the best of all
		end)

		it("says each gift in words, the coins with the week count", function()
			local function royal(flag: string): boolean
				return flag == "crateTypes" or flag == "crateKinds" or flag == "trueWords"
			end
			local said = {}
			for _, reward in list do
				table.insert(said, CheckinRules.textFor(reward, 1.5, royal))
			end
			expect(table.concat(said, ", ")).to.equal(
				"Royal Crate, Epic Dragon pet, 2 Royal Crates, 2 Star Crates, 3 Royal Crates, 3 Star Crates, "
					.. "Legendary King pet + 3000 coins"
			)
		end)

		it("goes on at its day for a card begun on the older list", function()
			local card: CheckinRules.CheckIn = { days = 4, lastDay = 10, weeks = 1 }
			expect(CheckinRules.ready(card, 10, 9999)).to.equal(nil) -- today's is taken: not paid again
			local day = CheckinRules.claim(card, 11, 9999, false, true)
			expect(day).to.equal(5)
			expect(card.weeks).to.equal(1)
		end)
	end)

	describe("CheckinRules dayTwoSure (issue 5297)", function()
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local SaveSchema = require(ReplicatedStorage.Shared.SaveSchema)
		local CheckinViewRules = require(ReplicatedStorage.Shared.CheckinViewRules)
		local TreatsBoardRules = require(ReplicatedStorage.Shared.TreatsBoardRules)
		local HOUR = 3600
		local midnight = 1765152000 -- 2025-12-08 00:00 UTC

		it("pays day 1 and the pet with one claim on the next day, in every time zone", function()
			for _, tz in { -8, -5, 0, 5, 13 } do
				local save = SaveSchema.template(midnight - tz * HOUR + 20 * HOUR) -- 8 PM where the player lives
				save.quests.tz = tz
				local joined = SaveSchema.day(save, save.createdAt)
				local late = SaveSchema.day(save, save.createdAt + 3 * HOUR) -- 11 PM, the same day
				expect(CheckinRules.ready(save.checkin, late, 0, 0, joined)).to.equal(1)
				local today = SaveSchema.day(save, save.createdAt + 5 * HOUR) -- 1 AM
				expect(CheckinRules.ready(save.checkin, today, 0, 0, joined)).to.equal(2)
				local day, reward, first =
					CheckinRules.claim(save.checkin, today, 0, true, true, 0, joined)
				local list = CheckinRules.rewards(true, true)
				expect(day).to.equal(2)
				expect(reward).to.equal(list[2])
				expect(first).to.equal(list[1])
				expect(save.checkin.days).to.equal(2)
				-- once: nothing more today, and day 3 alone tomorrow
				expect(CheckinRules.claim(save.checkin, today, 0, true, true, 0, joined)).to.equal(
					nil
				)
				local nextDay, _, again =
					CheckinRules.claim(save.checkin, today + 1, 0, true, true, 0, joined)
				expect(nextDay).to.equal(3)
				expect(again).to.equal(nil)
			end
		end)

		it("pays every other save as before", function()
			-- claimed day 1 on time; in the middle of a card; a new card after day 7
			for _, days in { 1, 4, 7 } do
				local card: CheckinRules.CheckIn = { days = days, lastDay = 100 }
				local day, _, first = CheckinRules.claim(card, 101, 0, true, true, 0, 90)
				expect(day).to.equal(days % 7 + 1)
				expect(first).to.equal(nil)
			end
			-- the switch off, or no first join known: day 1, as ever
			local never: CheckinRules.CheckIn = { days = 0, lastDay = 0 }
			local day, _, first = CheckinRules.claim(never, 101, 0, true, true, 0, nil)
			expect(day).to.equal(1)
			expect(first).to.equal(nil)
		end)

		it("shows both days waiting, on the card and on the board", function()
			local tiles = CheckinViewRules.tiles(2, 0, true, 1, true)
			for day, tile in tiles do
				expect(tile.today).to.equal(day <= 2)
				expect(tile.got).to.equal(false)
				expect(TreatsBoardRules.look(day, 2, 0) == "today").to.equal(day <= 2)
			end
			expect(CheckinViewRules.tiles(2, 1, true, 1, true)[1].today).to.equal(false)
			expect(CheckinViewRules.tiles(1, 7, true, 1, true)[2].today).to.equal(false)
			expect(CheckinViewRules.tiles(3, 2, true, 1, true)[2].today).to.equal(false)
		end)
	end)
end
