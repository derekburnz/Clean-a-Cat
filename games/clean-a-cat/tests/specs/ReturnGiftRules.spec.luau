--!strict
return function()
	local ReturnGiftRules = require(game:GetService("ReplicatedStorage").Shared.ReturnGiftRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)

	describe("ReturnGiftRules (returnGift, issue 2055)", function()
		it("ships behind a switch that starts off and gives a crate every server knows", function()
			expect(table.find(LiveFlags.KEYS, ReturnGiftRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[ReturnGiftRules.FLAG]).to.equal(true)
			expect(table.find(CrateRules.KINDS, ReturnGiftRules.KIND)).to.be.ok()
		end)

		it("gives on a later UTC day than the first join, once", function()
			local first = 1765152000 -- 2025-12-08 00:00 UTC
			expect(ReturnGiftRules.due(true, nil, first, first + 3600)).to.equal(false)
			expect(ReturnGiftRules.due(true, nil, first + 86399, first + 86399)).to.equal(false)
			expect(ReturnGiftRules.due(true, nil, first + 86399, first + 86400)).to.equal(true)
			expect(ReturnGiftRules.due(true, nil, first, first + 10 * 86400)).to.equal(true)
			expect(ReturnGiftRules.due(true, true, first, first + 86400)).to.equal(false)
		end)

		it(
			"counts the player's own days when their time zone is given (returnOwnDay, 4450)",
			function()
				local midnight = 1765152000 -- 2025-12-08 00:00 UTC, 7 PM the day before in New York (-5)
				local first = midnight + 3600 -- 8 PM in New York
				expect(ReturnGiftRules.due(true, nil, first, first + 1200, -5)).to.equal(false)
				expect(ReturnGiftRules.due(true, nil, first, midnight + 5 * 3600, -5)).to.equal(
					true
				)
				expect(ReturnGiftRules.due(true, nil, first, midnight + 22 * 3600, -5)).to.equal(
					true
				)
				-- in UTC both are the same day: the crate the player was promised did not come
				expect(ReturnGiftRules.due(true, nil, first, midnight + 22 * 3600)).to.equal(false)
				expect(ReturnGiftRules.due(true, true, first, midnight + 22 * 3600, -5)).to.equal(
					false
				)
				expect(LiveFlags.OFF_BY_DEFAULT[ReturnGiftRules.OWN_DAY_FLAG]).to.equal(true)
			end
		)

		it("gives nothing with the switch off or a save with no first join", function()
			expect(ReturnGiftRules.due(false, nil, 0, 86400)).to.equal(false)
			expect(ReturnGiftRules.due(true, nil, nil, 86400)).to.equal(false)
		end)
		it("wants the Tomorrow card once in the first session, after 8 minutes of play", function()
			expect(ReturnGiftRules.cardDue(true, 1, 8 * 60)).to.equal(true)
			expect(ReturnGiftRules.cardDue(true, 1, 8 * 60 - 1)).to.equal(false)
			expect(ReturnGiftRules.cardDue(true, 2, 20 * 60)).to.equal(false)
			expect(ReturnGiftRules.cardDue(true, nil, 20 * 60)).to.equal(false)
			expect(ReturnGiftRules.cardDue(false, 1, 20 * 60)).to.equal(false)
			expect(ReturnGiftRules.cardDue(true, 1, 0 / 0)).to.equal(false)
			expect(ReturnGiftRules.CARD_SECONDS).to.equal(12)
		end)

		it("names tomorrow's Check in day", function()
			expect(ReturnGiftRules.tomorrowDay(1, 0)).to.equal(2)
			expect(ReturnGiftRules.tomorrowDay(nil, 1)).to.equal(2)
			expect(ReturnGiftRules.tomorrowDay(7, 6)).to.equal(1)
			expect(ReturnGiftRules.tomorrowDay(nil, 7)).to.equal(1)
		end)

		it("shows at most three pictures, the crate first, each with words", function()
			local all = function(_flag: string): boolean
				return true
			end
			local pics = ReturnGiftRules.cardPics(all, 1, 0, 1)
			expect(#pics).to.equal(3)
			expect(pics[1].icon).to.equal(CrateRules.icon(ReturnGiftRules.KIND, all))
			expect(pics[3].icon).to.equal(ReturnGiftRules.AWAY_ICON)
			for _, pic in pics do
				expect(#pic.words > 0).to.equal(true)
			end
			local none = function(_flag: string): boolean
				return false
			end
			local only = ReturnGiftRules.cardPics(none, 1, 0, 1)
			expect(#only).to.equal(1)
			expect(only[1].words).to.equal("Free crate")
		end)

		it("has a place in the ask line", function()
			local AskRules = require(game:GetService("ReplicatedStorage").Shared.AskRules)
			expect(AskRules.known(ReturnGiftRules.ASK_ID)).to.equal(true)
		end)
	end)
end
