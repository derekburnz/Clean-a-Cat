--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))

return function()
	describe("CheckinViewRules.read", function()
		it("keeps only whole days in range", function()
			local ready, days = CheckinViewRules.read(2, 1)
			expect(ready).to.equal(2)
			expect(days).to.equal(1)
			ready, days = CheckinViewRules.read(nil, nil)
			expect(ready).to.equal(nil)
			expect(days).to.equal(0)
			ready, days = CheckinViewRules.read(9, "3")
			expect(ready).to.equal(nil)
			expect(days).to.equal(0)
			ready = CheckinViewRules.read(0 / 0, 0)
			expect(ready).to.equal(nil)
		end)
	end)

	describe("CheckinViewRules.tiles", function()
		it("draws one tile per reward, coins as a number, day 2 big", function()
			local tiles = CheckinViewRules.tiles(1, 0)
			expect(#tiles).to.equal(CheckinRules.DAYS)
			expect(tiles[1].what).to.equal("50")
			expect(tiles[1].icon).to.equal("Coins")
			expect(tiles[1].today).to.equal(true)
			expect(tiles[2].what).to.equal("Good crate")
			expect(tiles[2].icon).to.equal("Gift")
			expect(tiles[2].big).to.equal(true)
			expect(tiles[2].crate).to.equal("good")
			expect(tiles[4].icon).to.equal("Bow")
			expect(tiles[7].crate).to.equal("normal")
		end)

		it("ticks the days taken and glows the one waiting", function()
			local tiles = CheckinViewRules.tiles(2, 1)
			expect(tiles[1].got).to.equal(true)
			expect(tiles[2].got).to.equal(false)
			expect(tiles[2].today).to.equal(true)
		end)

		it("starts fresh when day 1 waits after a full card", function()
			local tiles = CheckinViewRules.tiles(1, 7)
			for _, tile in tiles do
				expect(tile.got).to.equal(false)
			end
			local all = CheckinViewRules.tiles(nil, 7)
			for _, tile in all do
				expect(tile.got).to.equal(true)
				expect(tile.today).to.equal(false)
			end
		end)
	end)

	describe("CheckinViewRules words", function()
		it("names what the button claims", function()
			expect(CheckinViewRules.claimText(1)).to.equal("Claim 50 coins")
			expect(CheckinViewRules.claimText(2)).to.equal("Claim the good crate")
			expect(CheckinViewRules.claimText(4)).to.equal("Claim the Silk bow")
			expect(CheckinViewRules.claimText(7)).to.equal("Claim the crate")
			expect(CheckinViewRules.claimText(nil)).to.equal(nil)
		end)

		it("says when the next gift comes, never a warning", function()
			-- issue 2736: nothing about the next gift while today's waits for its Claim
			expect(CheckinViewRules.note(1, 0)).to.equal("")
			expect(CheckinViewRules.note(nil, 2)).to.equal("Day 3 waits for the next day you play.")
			expect(CheckinViewRules.note(nil, 7)).to.equal(
				"All seven taken! A new card starts the next day you play."
			)
			for ready = 1, CheckinRules.DAYS do
				local line = string.lower(CheckinViewRules.note(ready, ready - 1))
				expect(string.find(line, "lose", 1, true)).to.equal(nil)
				expect(string.find(line, "streak", 1, true)).to.equal(nil)
			end
		end)
		it(
			"gives every tile a short line that fits one line of a phone's tile (issue 2736)",
			function()
				for _, best in { false, true } do
					for _, tile in CheckinViewRules.tiles(1, 0, true, 2, best) do
						expect(#tile.doesShort <= 14).to.equal(true)
						expect(#tile.doesShort > 0).to.equal(true)
					end
				end
			end
		)
		it("shows Design's rewards at the week count with checkinPlus on (issue 1286)", function()
			local tiles = CheckinViewRules.tiles(1, 0, true, 1.5)
			expect(#tiles).to.equal(CheckinRules.DAYS)
			expect(tiles[1].what).to.equal("225") -- 150 coins times 1.5
			expect(tiles[2].crate).to.equal("good")
			expect(tiles[4].icon).to.equal("Bow")
			expect(tiles[7].crate).to.equal("star")
			expect(CheckinViewRules.claimText(1, true, 1.5)).to.equal("Claim 225 coins")
			expect(CheckinViewRules.claimText(3, true, 1)).to.equal("Claim the Lucky Hour")
			expect(CheckinViewRules.claimText(7, true, 2)).to.equal(
				"Claim the star crate + 2000 coins"
			)
			-- off, the first card's words stay exactly as they were
			expect(CheckinViewRules.claimText(1, false, 2)).to.equal(CheckinViewRules.claimText(1))
			expect(CheckinViewRules.tiles(1, 0)[1].what).to.equal(
				CheckinViewRules.tiles(1, 0, false, 2)[1].what
			)
			expect(CheckinViewRules.week(nil)).to.equal(1)
			expect(CheckinViewRules.week(0 / 0)).to.equal(1)
			expect(CheckinViewRules.week(2.5)).to.equal(2.5)
		end)

		it(
			"shows day 7's crate with its coins on the tile, at each week count (issue 1365)",
			function()
				local base = CheckinRules.coinsFor(CheckinRules.rewards(true)[7], 1)
				expect(base > 0).to.equal(true)
				expect(CheckinViewRules.tiles(7, 6, true, 1)[7].what).to.equal(`Star crate +{base}`)
				expect(CheckinViewRules.tiles(7, 6, true, 1.5)[7].what).to.equal(
					`Star crate +{CheckinRules.coinsFor(CheckinRules.rewards(true)[7], 1.5)}`
				)
				expect(CheckinViewRules.tiles(3, 2, true, 1)[3].what).to.equal("Lucky Hour")
				-- the first card is unchanged
				expect(CheckinViewRules.tiles(1, 0)[7].what).to.equal(CheckinRules.REWARDS[7].text)
			end
		)
	end)

	describe("CheckinViewRules with checkinTap", function()
		it("never opens the card by itself with the switch on", function()
			expect(CheckinViewRules.opensItself(true)).to.equal(false)
			expect(CheckinViewRules.opensItself(false)).to.equal(true)
		end)

		it("shows the button's ! while a day waits, under either switch", function()
			expect(CheckinViewRules.alert(3, true, false)).to.equal(true)
			expect(CheckinViewRules.alert(3, false, true)).to.equal(true)
			expect(CheckinViewRules.alert(3, false, false)).to.equal(false)
			expect(CheckinViewRules.alert(nil, true, true)).to.equal(false)
			expect(CheckinViewRules.alert("3", true, true)).to.equal(false)
			expect(CheckinViewRules.alert(0 / 0, true, true)).to.equal(false)
		end)
	end)

	describe("CheckinViewRules with checkinShow", function()
		it("says in one plain line what each gift does", function()
			local tiles = CheckinViewRules.tiles(5, 4, true, 1)
			expect(tiles[1].does).to.equal("Coins to spend")
			expect(tiles[2].does).to.equal("A pet inside")
			expect(tiles[3].does).to.equal("Double coins for 15 min")
			expect(tiles[4].does).to.equal("A new bow for your cats")
			expect(tiles[5].does).to.equal("2 pets inside")
			expect(tiles[7].does).to.equal("A pet inside +1000 coins")
			expect(CheckinViewRules.tiles(5, 4, true, 2.5)[7].does).to.equal(
				"A pet inside +2500 coins"
			)
		end)

		it("names a crate with coins by its name alone, and marks the last day", function()
			local tiles = CheckinViewRules.tiles(5, 4, true, 1)
			expect(tiles[7].name).to.equal("Star crate")
			expect(tiles[6].name).to.equal("600")
			expect(tiles[7].last).to.equal(true)
			expect(tiles[6].last).to.equal(false)
		end)

		it("keeps a tile's crate name to ten letters (crateKinds: the Royal Crate)", function()
			expect(CheckinViewRules.tileName("Royal Crate")).to.equal("Royal")
			expect(CheckinViewRules.tileName("Garden Crate")).to.equal("Garden")
			expect(CheckinViewRules.tileName("Cute crate")).to.equal("Cute crate")
			expect(CheckinViewRules.tileName("Star crate")).to.equal("Star crate")
			expect(CheckinViewRules.tileName("Lucky Hour 15 min")).to.equal("Lucky Hour 15 min")
		end)
	end)

	describe("checkinBest (issue 1937)", function()
		it("draws the newest list, each day with a picture and a plain line", function()
			local tiles = CheckinViewRules.tiles(3, 2, true, 1, true)
			expect(#tiles).to.equal(7)
			expect(tiles[1].icon).to.equal("Gift")
			expect(tiles[2].icon).to.equal("SupplyShampoo")
			expect(tiles[2].what).to.equal("10 supplies")
			expect(tiles[2].name).to.equal("10 supplies")
			expect(tiles[2].does).to.equal("5 Shampoo, 5 Soap")
			expect(tiles[3].icon).to.equal("Build")
			expect(tiles[3].what).to.equal("Finish now")
			expect(tiles[3].does).to.equal("Skips a 1 h build")
			expect(tiles[3].today).to.equal(true)
			expect(tiles[5].does).to.equal("Double coins for 15 min")
			expect(tiles[6].icon).to.equal("Build")
			expect(tiles[6].what).to.equal("Finish +3")
			expect(tiles[6].does).to.equal("Skips 4 h, 3 Bombs")
			expect(tiles[7].name).to.equal("Star crate")
			for _, tile in tiles do
				expect(tile.icon ~= "Bow").to.equal(true)
			end
		end)

		it("keeps the button's words short for the long days", function()
			expect(CheckinViewRules.claimText(2, true, 1, true)).to.equal("Claim your gift")
			expect(CheckinViewRules.claimText(3, true, 1, true)).to.equal("Claim your gift")
			expect(CheckinViewRules.claimText(6, true, 1, true)).to.equal("Claim your gift")
			expect(CheckinViewRules.claimText(5, true, 1, true)).to.equal("Claim the Lucky Hour")
			expect(CheckinViewRules.claimText(7, true, 2, true)).to.equal(
				"Claim the star crate + 2000 coins"
			)
			-- and the list before is as it was
			expect(CheckinViewRules.claimText(4, true, 1, false)).to.equal("Claim the next bow")
		end)
	end)
	describe("checkinBig (issue 3287) and checkinNoSkip (issue 3288)", function()
		local CheckinRules = require(game:GetService("ReplicatedStorage").Shared.CheckinRules)

		it("counts what a day gives for the picture's corner", function()
			local list = CheckinRules.NO_SKIP_REWARDS
			expect(CheckinViewRules.count(list[1])).to.equal(nil) -- one crate
			expect(CheckinViewRules.count(list[2])).to.equal("x10")
			expect(CheckinViewRules.count(list[3])).to.equal("x3")
			expect(CheckinViewRules.count(list[4])).to.equal("x2")
			expect(CheckinViewRules.count(list[5])).to.equal(nil) -- Lucky Hour
			expect(CheckinViewRules.count(list[6])).to.equal("x2")
			expect(CheckinViewRules.count(list[7])).to.equal(nil)
			expect(CheckinViewRules.count({ coins = 50, text = "50 coins" })).to.equal(nil)
		end)

		it("tags today, the next day, and tomorrow once today's is taken", function()
			expect(CheckinViewRules.tag(true, true)).to.equal("Today")
			expect(CheckinViewRules.tag(false, true)).to.equal("Next")
			expect(CheckinViewRules.tag(false, false)).to.equal("Tomorrow")
		end)

		it("says what the two new days do, in a few words", function()
			local list = CheckinRules.NO_SKIP_REWARDS
			expect(CheckinViewRules.icon(list[3])).to.equal("SupplyBomb")
			expect(CheckinViewRules.what(list[3], 1)).to.equal("3 Bombs")
			expect(CheckinViewRules.doesShort(list[3], 1)).to.equal("3 Rare cats")
			expect(CheckinViewRules.does(list[3], 1)).to.equal(
				"Your next 3 customers bring a Rare cat or better"
			)
			expect(CheckinViewRules.doesShort(list[6], 1)).to.equal("2 pets inside")
			expect(CheckinViewRules.does(list[6], 1)).to.equal("2 pets inside")
			expect(CheckinViewRules.tileName("2 Royal Crates")).to.equal("2 Royal")
			expect(CheckinViewRules.tileName("2 crates")).to.equal("2 crates")
		end)

		it("(tinyPhone) says a crate day in fewer words for a narrow card", function()
			expect(CheckinViewRules.doesTiny("2 pets inside")).to.equal("2 pets")
			expect(CheckinViewRules.doesTiny("A pet inside")).to.equal("A pet")
			expect(CheckinViewRules.doesTiny("A pet +1000")).to.equal("Pet +1000")
			expect(CheckinViewRules.doesTiny("3 Rare cats")).to.equal("3 Rare cats")
		end)
	end)

	describe("dailyRich (issue 4739)", function()
		local CheckinRules = require(game:GetService("ReplicatedStorage").Shared.CheckinRules)
		local Icons =
			require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.UI.HUD.Icons)
		local list = CheckinRules.RICH_REWARDS

		it("shows a pet day as the pet itself, with a picture that is there", function()
			expect(CheckinViewRules.icon(list[2])).to.equal("PetWhole_Dragon")
			expect(CheckinViewRules.icon(list[7])).to.equal("PetWhole_King")
			for _, reward in list do
				if reward.pet then
					expect((Icons.IMAGES[CheckinViewRules.icon(reward)] or "") ~= "").to.equal(true)
				end
			end
		end)

		it("says a pet day in a few words, day 7 with its coins", function()
			expect(CheckinViewRules.name(list[2], 1)).to.equal("Epic pet")
			expect(CheckinViewRules.what(list[2], 1)).to.equal("Epic pet")
			expect(CheckinViewRules.does(list[2], 1)).to.equal("A sure Epic pet: Dragon")
			expect(CheckinViewRules.doesShort(list[2], 1)).to.equal("Dragon")
			expect(CheckinViewRules.count(list[2])).to.equal(nil)
			expect(CheckinViewRules.name(list[7], 1)).to.equal("Legendary")
			expect(CheckinViewRules.what(list[7], 1.5)).to.equal("Legendary +3000")
			expect(CheckinViewRules.does(list[7], 1)).to.equal("Legendary King pet +2000 coins")
			expect(CheckinViewRules.doesShort(list[7], 2.5)).to.equal("King +5000")
			expect(CheckinViewRules.tileName("2 Star Crates")).to.equal("2 Star")
			expect(CheckinViewRules.doesTiny("King +2000")).to.equal("+2000")
			expect(CheckinViewRules.doesTiny("Dragon")).to.equal("Dragon")
		end)
	end)

	describe("dailyCards (issue 4749)", function()
		local CheckinRules = require(game:GetService("ReplicatedStorage").Shared.CheckinRules)
		local list = CheckinRules.RICH_REWARDS

		it("ends both rows at the same edge, day 7 two cards and their gap wide", function()
			local one, tall = CheckinViewRules.cardSize(1, 1208, 430, 10)
			local last, same = CheckinViewRules.cardSize(7, 1208, 430, 10)
			expect(one).to.equal(294)
			expect(tall).to.equal(210)
			expect(last).to.equal(598)
			expect(same).to.equal(tall)
			expect(2 * one + last + 2 * 10).to.equal(4 * one + 3 * 10)
		end)

		it("names a gift whole", function()
			expect(CheckinViewRules.fullName(list[2], 1)).to.equal("Epic Dragon pet")
			expect(CheckinViewRules.fullName(list[4], 1)).to.equal("2 Star crates") -- trueWords off
			expect(CheckinViewRules.fullName({ coins = 150, scaled = true, text = "" }, 2)).to.equal(
				"300 coins"
			)
		end)

		it("rounds the time left up, and says nothing it does not know", function()
			expect(CheckinViewRules.timeLeft(5 * 3600 + 12 * 60)).to.equal("5h 12m")
			expect(CheckinViewRules.timeLeft(3599)).to.equal("1h 0m")
			expect(CheckinViewRules.timeLeft(61)).to.equal("2m")
			expect(CheckinViewRules.timeLeft(1)).to.equal("1m")
			expect(CheckinViewRules.timeLeft(0)).to.equal("Soon")
			expect(CheckinViewRules.timeLeft(nil)).to.equal(nil)
			expect(CheckinViewRules.timeLeft(3 * 86400)).to.equal(nil)
		end)

		it("opens the next day exactly when the day count turns, in any time zone", function()
			for _, tz in { -12, -5, 0, 9, 14 } do
				local now = 1798423942
				local today = (now + tz * 3600) // 86400
				local at = CheckinRules.nextAt(today, tz)
				expect(at > now and at - now <= 86400).to.equal(true)
				expect((at - 1 + tz * 3600) // 86400).to.equal(today)
				expect((at + tz * 3600) // 86400).to.equal(today + 1)
			end
		end)

		it("says one thing at each card's foot", function()
			local tiles = CheckinViewRules.tiles(3, 2)
			expect(CheckinViewRules.foot(tiles[2], 4)).to.equal("claimed")
			expect(CheckinViewRules.foot(tiles[3], 4)).to.equal("claim")
			expect(CheckinViewRules.foot(tiles[4], 4)).to.equal("next")
			expect(CheckinViewRules.foot(tiles[5], 4)).to.equal("later")
		end)
	end)

	describe("CheckinViewRules.fillRows", function()
		it("keeps one row while it needs no more height", function()
			local rows, w, h = CheckinViewRules.fillRows(1208, 268, 10, 90, 5)
			expect(rows).to.equal(1)
			expect(w).to.equal(164)
			expect(h).to.equal(268)
		end)

		it("keeps one row when two would make the pictures smaller", function()
			local rows = CheckinViewRules.fillRows(1208, 415, 10, 90, 5)
			expect(rows).to.equal(1)
		end)

		it(
			"takes two rows of four and three when a tall frame makes their pictures bigger",
			function()
				local rows, w, h = CheckinViewRules.fillRows(1208, 600, 10, 90, 5)
				expect(rows).to.equal(2)
				expect(w).to.equal(294)
				expect(h).to.equal(295)
			end
		)

		it("never takes two rows on a narrow phone card", function()
			local rows = CheckinViewRules.fillRows(780, 330, 8, 80, 5)
			expect(rows).to.equal(1)
		end)
	end)
end
