--!strict
return function()
	local CheckinRules = require(game:GetService("ReplicatedStorage").Shared.CheckinRules)
	local ComeBackRules = require(game:GetService("ReplicatedStorage").Shared.ComeBackRules)
	local HelperAwayRules = require(game:GetService("ReplicatedStorage").Shared.HelperAwayRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local NotifyRules = require(game:GetService("ReplicatedStorage").Shared.NotifyRules)

	local DAY = NotifyRules.DAY_SECONDS
	local HOUR = 3600
	local LEFT = 20000 * DAY + 20 * HOUR

	local function flags(list: { string }): (string) -> boolean
		return function(flag: string): boolean
			return table.find(list, flag) ~= nil
		end
	end
	local LIVE = { "helperAway", "workers", "checkinCard", "checkinBest", "dailyRich", "pets" }
	local live = flags(LIVE)
	local function entry(changes: { [string]: any }): ComeBackRules.Entry
		local out: any =
			{ leftAt = LEFT, day = 1, levels = {}, residents = 0, gift = nil, weeks = 0 }
		for key, value in changes do
			out[key] = value
		end
		return out
	end

	describe("ComeBackRules (comeBackReal, issue 5299)", function()
		it("is off by default and needs comeBackNotify", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ComeBackRules.FLAG]).to.equal(true)
			expect(ComeBackRules.on(flags({ "comeBackReal" }))).to.equal(false)
			expect(ComeBackRules.on(flags({ "comeBackReal", "comeBackNotify" }))).to.equal(true)
		end)

		it("is ready only with both texts and the key", function()
			expect(ComeBackRules.ready(1, true)).to.equal(false)
			expect(ComeBackRules.ready(10778775478, true)).to.equal(true)
			expect(ComeBackRules.ready(10778773655, true)).to.equal(true)
			expect(ComeBackRules.ready(10778775478, false)).to.equal(false)
		end)

		it("says the coins the helpers are paid on the next join, on every day", function()
			for day = 1, NotifyRules.COMEBACK_DAYS do
				local levels = { 1, 3 }
				local message = ComeBackRules.message(
					entry({ levels = levels, day = day, gift = 2 }),
					live
				) :: ComeBackRules.Message
				expect(message.kind).to.equal(NotifyRules.COMEBACK_KIND)
				expect(message.parameter).to.equal("coins")
				-- HelperAwayService's own sum for a join right when the message comes
				local paid = HelperAwayRules.coins(levels, day * DAY)
				expect(paid > 0).to.equal(true)
				expect(message.value).to.equal(NotifyRules.coinsText(paid))
			end
		end)

		it("counts window cats only while they earn", function()
			local cats = entry({ residents = 2 })
			expect(ComeBackRules.coins(cats, live)).to.equal(0)
			expect(ComeBackRules.coins(cats, flags({ "strays" })) > 0).to.equal(true)
		end)

		it("names the gift the next claim pays, day 1 to 7, with no helper", function()
			for taken = 0, 6 do
				local card: CheckinRules.CheckIn =
					{ days = taken, lastDay = if taken == 0 then 0 else 20000, weeks = 1 }
				local ready = CheckinRules.ready(card, 20001, 9999)
				expect(ready).to.equal(taken + 1)
				local message =
					ComeBackRules.message(entry({ gift = ready, weeks = 1 }), live) :: ComeBackRules.Message
				expect(message.kind).to.equal(NotifyRules.GIFT_KIND)
				local day = CheckinRules.claim(card, 20001, 9999, true, true)
				expect(day).to.equal(ready)
				local reward = CheckinRules.RICH_REWARDS[day :: number]
				expect(message.value).to.equal(
					CheckinRules.textFor(reward, CheckinRules.weekTimes(1), live)
				)
				-- Roblox shows 99 characters at most
				local text = "Your free gift is ready in Clean a Cat: ! Come and get it."
				expect(#text + #message.value <= 99).to.equal(true)
			end
		end)

		it("names day 2's pet to a new player who never claimed (dayTwoSure)", function()
			local ready = CheckinRules.ready({ days = 0, lastDay = 0 }, 20001, 0, 0, 20000)
			local message =
				ComeBackRules.message(entry({ gift = ready }), live) :: ComeBackRules.Message
			expect(message.value).to.equal("Epic Dragon pet")
		end)

		it("says nothing when nothing sure waits", function()
			expect(ComeBackRules.message(entry({}), live)).to.equal(nil)
			expect(ComeBackRules.message(entry({ gift = 2 }), flags({ "checkinCard" }))).to.equal(
				nil
			)
			expect(ComeBackRules.message(entry({ gift = 2 }), flags({}))).to.equal(nil)
			-- a saved Finish now or a bow may be paid as coins instead
			local best = flags({ "checkinCard", "checkinBest", "pets" })
			expect(ComeBackRules.message(entry({ gift = 3 }), best)).to.equal(nil)
		end)

		it("comes a day after leaving, then once a day for seven days", function()
			local now = ComeBackRules.dueAt(entry({}))
			expect(now).to.equal(LEFT + DAY)
			local sent = 0
			local current: ComeBackRules.Entry? = entry({})
			local last = 0
			while current do
				now = ComeBackRules.dueAt(current)
				expect(now - last > DAY).to.equal(true)
				sent += 1
				last = now
				current = ComeBackRules.following(current, now, now, false)
			end
			expect(sent).to.equal(NotifyRules.COMEBACK_DAYS)
			expect(now < LEFT + 7 * DAY + HOUR).to.equal(true)
		end)

		it(
			"waits a day after an event message sent right after the leave, and still comes",
			function()
				local event = LEFT + 20 * 60
				local first = entry({})
				local later =
					ComeBackRules.following(first, LEFT + DAY, event, true) :: ComeBackRules.Entry
				expect(later.day).to.equal(1)
				expect(ComeBackRules.dueAt(later)).to.equal(event + ComeBackRules.GAP_SECONDS)
				-- the last event it may share a day with keeps it on the day after the leave
				local latest = LEFT + ComeBackRules.EVENT_WITHIN + ComeBackRules.GAP_SECONDS
				expect(latest < LEFT + 2 * DAY).to.equal(true)
			end
		)

		it("tries again in an hour when Roblox was busy, until the next day's is due", function()
			local first = entry({})
			local soon =
				ComeBackRules.following(first, LEFT + DAY, nil, true) :: ComeBackRules.Entry
			expect(soon.day).to.equal(1)
			expect(ComeBackRules.dueAt(soon)).to.equal(LEFT + DAY + HOUR)
			local late =
				ComeBackRules.following(first, LEFT + 2 * DAY - 60, nil, true) :: ComeBackRules.Entry
			expect(late.day).to.equal(2)
			expect(ComeBackRules.following(entry({ day = 7 }), LEFT + 8 * DAY, nil, true)).to.equal(
				nil
			)
		end)

		it("does not make up for days no server was open", function()
			local now = LEFT + 3 * DAY + HOUR
			local after = ComeBackRules.following(entry({}), now, now, false) :: ComeBackRules.Entry
			expect(after.day).to.equal(4)
			expect(ComeBackRules.dueAt(after)).to.equal(now + ComeBackRules.GAP_SECONDS)
		end)

		it("reads an entry back checked", function()
			local good = ComeBackRules.clean({
				leftAt = 5,
				day = 2,
				levels = { 3, "x", 1, 1, 1 },
				residents = 0,
				gift = 7,
				weeks = 2,
				claimedBy = "server",
			}) :: ComeBackRules.Entry
			expect(good.day).to.equal(2)
			expect(#good.levels).to.equal(3)
			expect(good.levels[1]).to.equal(3)
			expect(good.levels[2]).to.equal(1)
			expect(good.gift).to.equal(7)
			expect((good :: any).claimedBy).to.equal(nil)
			expect(ComeBackRules.clean("x")).to.equal(nil)
			expect(ComeBackRules.clean({ leftAt = 0 / 0, day = 1, residents = 0 })).to.equal(nil)
			expect(ComeBackRules.clean({ leftAt = 5, day = 8, residents = 0 })).to.equal(nil)
			expect(ComeBackRules.clean({ leftAt = 5, day = 1, residents = -1 })).to.equal(nil)
			local odd =
				ComeBackRules.clean({ leftAt = 5, day = 1, residents = 0, gift = 9 }) :: ComeBackRules.Entry
			expect(odd.gift).to.equal(nil)
		end)

		it("knows when a join pays what the message named", function()
			local function gift(day: number): string
				return ComeBackRules.giftText(entry({ gift = day }), live) :: string
			end
			local coins = entry({ said = NotifyRules.coinsText(480) })
			expect(ComeBackRules.keeps(coins, 480, nil, 0, live)).to.equal(true)
			expect(ComeBackRules.keeps(coins, 90, nil, 0, live)).to.equal(false)
			expect(ComeBackRules.keeps(coins, nil, 1, 0, live)).to.equal(false)
			expect(gift(1)).never.to.equal(gift(2))
			local first = entry({ said = gift(1) })
			expect(ComeBackRules.keeps(first, nil, 1, 0, live)).to.equal(true)
			-- dayTwoSure went on after the message was queued: one claim pays days 1 and 2
			expect(ComeBackRules.keeps(first, nil, 2, 0, live)).to.equal(true)
			expect(ComeBackRules.keeps(first, nil, 2, 1, live)).to.equal(false)
			expect(ComeBackRules.keeps(first, nil, nil, 0, live)).to.equal(false)
			expect(ComeBackRules.keeps(entry({}), nil, 2, 0, live)).to.equal(false)
		end)

		it("(comeBackStore, issue 5408) needs comeBackReal and is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ComeBackRules.STORE_FLAG]).to.equal(true)
			expect(ComeBackRules.stored(flags({ "comeBackStore" }))).to.equal(false)
			expect(
				ComeBackRules.stored(flags({ "comeBackStore", "comeBackReal", "comeBackNotify" }))
			).to.equal(true)
		end)

		it("(comeBackStore) reads back what a message said", function()
			local sent = entry({ said = "Epic Dragon pet", weeks = 12 })
			local back =
				ComeBackRules.unpackSaid(ComeBackRules.packSaid(sent)) :: ComeBackRules.Entry
			expect(back.said).to.equal("Epic Dragon pet")
			expect(back.weeks).to.equal(12)
			expect(ComeBackRules.unpackSaid(ComeBackRules.packSaid(entry({})))).to.equal(nil)
			expect(ComeBackRules.unpackSaid(nil)).to.equal(nil)
			expect(ComeBackRules.unpackSaid({})).to.equal(nil)
		end)

		it("keeps a player's last send as long as anything asks for it", function()
			expect(NotifyRules.SENT_SECONDS > ComeBackRules.GAP_SECONDS).to.equal(true)
			expect(NotifyRules.canSend(LEFT, LEFT + NotifyRules.SENT_SECONDS)).to.equal(true)
		end)
	end)
end
