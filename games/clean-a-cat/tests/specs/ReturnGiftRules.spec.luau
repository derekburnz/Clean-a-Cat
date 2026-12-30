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

		it(
			"with tomorrowSoon: due after the tutorial with one paid wash, first visit only",
			function()
				local SpaRules = require(game:GetService("ReplicatedStorage").Shared.SpaRules)
				local at = SpaRules.TUTORIAL_ENDS_AT
				expect(ReturnGiftRules.soonDue(true, 1, at, true)).to.equal(true)
				expect(ReturnGiftRules.soonDue(true, 1, at - 1, true)).to.equal(false)
				expect(ReturnGiftRules.soonDue(true, 1, at, false)).to.equal(false)
				expect(ReturnGiftRules.soonDue(true, 2, at + 600, true)).to.equal(false)
				expect(ReturnGiftRules.soonDue(true, nil, at + 600, true)).to.equal(false)
				expect(ReturnGiftRules.soonDue(false, 1, at + 600, true)).to.equal(false)
				expect(ReturnGiftRules.soonDue(true, 1, 0 / 0, true)).to.equal(false)
				expect(LiveFlags.isOn(ReturnGiftRules.SOON_FLAG)).to.equal(false)
			end
		)

		it("with tomorrowSoon: shows what the server pays the next day", function()
			local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared") :: any
			local CheckinRules = require(Shared.CheckinRules)
			local CheckinViewRules = require(Shared.CheckinViewRules)
			local LeaveLoudRules = require(Shared.LeaveLoudRules)
			local JOINED = 100
			for _, sure in { true, false } do
				local function isOn(flag: string): boolean
					return flag ~= CheckinRules.SURE_FLAG or sure
				end
				for _, claimed in { true, false } do
					local plus = CheckinRules.plusOn(isOn)
					local joined = if sure then JOINED else nil
					local save: any = { days = 0, lastDay = 0 }
					if claimed then
						CheckinRules.claim(save, JOINED, 0, plus, true, 0, joined)
					end
					local pic = ReturnGiftRules.bigPic(isOn, save.days, 1)
					local _, reward = CheckinRules.claim(save, JOINED + 1, 0, plus, true, 0, joined)
					assert(pic and reward, "a card and a gift")
					expect(pic.icon).to.equal(CheckinViewRules.icon(reward))
					local name = LeaveLoudRules.gift(reward, 1, isOn)
					expect(pic.words).to.equal(`FREE {name}!`)
				end
			end
			expect(ReturnGiftRules.bigPic(function()
				return false
			end, 0, 1)).to.equal(nil)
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
