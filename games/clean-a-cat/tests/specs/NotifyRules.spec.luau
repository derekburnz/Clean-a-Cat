--!strict
return function()
	local NotifyRules = require(game:GetService("ReplicatedStorage").Shared.NotifyRules)

	describe("NotifyRules", function()
		it("lists a message id slot for the dev and the live experience", function()
			expect(type(NotifyRules.MESSAGE_IDS[10778775478])).to.equal("string")
			expect(type(NotifyRules.MESSAGE_IDS[10778773655])).to.equal("string")
		end)

		it("gives the bell only to builds of an hour or more", function()
			expect(NotifyRules.isLong("VipRoom")).to.equal(true)
			expect(NotifyRules.isLong("Dryer")).to.equal(false)
			expect(NotifyRules.isLong("Rocket")).to.equal(false)
		end)

		it("queues one message, for the long build that finishes last", function()
			expect(NotifyRules.dueAtLeave({}, 100)).to.equal(nil)
			local short = { station = { item = "Dryer", endsAt = 5000 } }
			expect(NotifyRules.dueAtLeave(short, 100)).to.equal(nil)
			local builds = {
				station = { item = "Dryer", endsAt = 90000 },
				room = { item = "VipRoom", endsAt = 30000 },
			}
			local due = NotifyRules.dueAtLeave(builds, 100) :: NotifyRules.Due
			expect(due.item).to.equal("VipRoom")
			expect(due.endsAt).to.equal(30000)
			expect(NotifyRules.dueAtLeave(builds, 30000)).to.equal(nil) -- already finished
		end)

		it("sends at most one message a day", function()
			local day = NotifyRules.DAY_SECONDS
			expect(NotifyRules.canSend(nil, 5 * day)).to.equal(true)
			expect(NotifyRules.canSend(5 * day + 10, 5 * day + 3600)).to.equal(false)
			expect(NotifyRules.canSend(5 * day + 10, 6 * day + 1)).to.equal(true)
		end)

		it("rounds the come back line up to whole hours", function()
			expect(NotifyRules.comeBackText(8 * 3600)).to.equal(
				"Ready in 8 h. Come back to see it!"
			)
			expect(NotifyRules.comeBackText(7 * 3600 + 1)).to.equal(
				"Ready in 8 h. Come back to see it!"
			)
			expect(NotifyRules.comeBackText(30)).to.equal("Ready in 1 h. Come back to see it!")
		end)

		it("reads a queued message back through a check", function()
			local due = NotifyRules.cleanDue({ item = "VipRoom", endsAt = 1234 }) :: NotifyRules.Due
			expect(due.endsAt).to.equal(1234)
			expect(NotifyRules.cleanDue({ item = "Dryer", endsAt = 1 })).to.equal(nil)
			expect(NotifyRules.cleanDue({ item = "VipRoom", endsAt = 0 / 0 })).to.equal(nil)
			expect(NotifyRules.cleanDue("junk")).to.equal(nil)
		end)

		describe("expeditionNotify", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			local function crew(key: string, endsAt: number)
				return { key = key, pets = { 1 }, startAt = 0, endsAt = endsAt }
			end

			it("is a switch, off by default, with a dev string and a live slot", function()
				expect(table.find(LiveFlags.KEYS, NotifyRules.EXPEDITION_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[NotifyRules.EXPEDITION_FLAG]).to.equal(true)
				expect(NotifyRules.messageId(NotifyRules.EXPEDITION_KIND, 10778775478) ~= "").to.equal(
					true
				)
				expect(type(NotifyRules.EXPEDITION_MESSAGE_IDS[10778773655])).to.equal("string")
			end)

			it("queues only Hard and Extreme crews, for when the last is back", function()
				expect(NotifyRules.expeditionDueAtLeave({}, 100)).to.equal(nil)
				local short = { ["1"] = crew("easy", 700), ["2"] = crew("medium", 1900) }
				expect(NotifyRules.expeditionDueAtLeave(short, 100)).to.equal(nil)
				local crews = { ["1"] = crew("hard", 7300), ["2"] = crew("extreme", 28900) }
				local due = NotifyRules.expeditionDueAtLeave(crews, 100) :: NotifyRules.Due
				expect(due.kind).to.equal(NotifyRules.EXPEDITION_KIND)
				expect(due.item).to.equal("extreme")
				expect(due.endsAt).to.equal(28900)
				expect(NotifyRules.expeditionDueAtLeave(crews, 30000)).to.equal(nil) -- all back already
			end)

			it("reads a queued expedition message back through a check", function()
				local due = NotifyRules.cleanDue({
					item = "hard",
					endsAt = 77,
					kind = NotifyRules.EXPEDITION_KIND,
				}) :: NotifyRules.Due
				expect(due.kind).to.equal(NotifyRules.EXPEDITION_KIND)
				expect(due.item).to.equal("hard")
				expect(NotifyRules.cleanDue({
					item = "easy",
					endsAt = 77,
					kind = NotifyRules.EXPEDITION_KIND,
				})).to.equal(nil)
				expect(NotifyRules.cleanDue({
					item = 3,
					endsAt = 77,
					kind = NotifyRules.EXPEDITION_KIND,
				})).to.equal(nil)
			end)
		end)

		describe("hotelNotify", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

			it("is a switch, off by default, with a string slot for dev and live", function()
				expect(table.find(LiveFlags.KEYS, NotifyRules.HOTEL_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[NotifyRules.HOTEL_FLAG]).to.equal(true)
				expect(type(NotifyRules.HOTEL_MESSAGE_IDS[10778775478])).to.equal("string")
				expect(type(NotifyRules.HOTEL_MESSAGE_IDS[10778773655])).to.equal("string")
				expect(NotifyRules.messageId(nil, 10778775478)).to.equal(
					NotifyRules.MESSAGE_IDS[10778775478]
				)
				expect(NotifyRules.messageId(nil, 1)).to.equal("")
			end)

			it("queues the hotel for when its last guest is ready", function()
				expect(NotifyRules.hotelDueAtLeave({}, 100)).to.equal(nil)
				local stays = {
					["1"] = { endsAt = 4000 },
					["2"] = { endsAt = 9000 },
					["3"] = { endsAt = 50 },
				}
				local due = NotifyRules.hotelDueAtLeave(stays, 100) :: NotifyRules.Due
				expect(due.kind).to.equal(NotifyRules.HOTEL_KIND)
				expect(due.item).to.equal(NotifyRules.HOTEL_ITEM)
				expect(due.endsAt).to.equal(9000)
				expect(NotifyRules.hotelDueAtLeave(stays, 9000)).to.equal(nil) -- all ready already
			end)

			it("queues only the message that comes first", function()
				local build: NotifyRules.Due = { item = "VipRoom", endsAt = 30000, kind = nil }
				local hotel: NotifyRules.Due =
					{ item = NotifyRules.HOTEL_ITEM, endsAt = 9000, kind = NotifyRules.HOTEL_KIND }
				expect(NotifyRules.first(build, hotel)).to.equal(hotel)
				expect(NotifyRules.first(build, nil)).to.equal(build)
				expect(NotifyRules.first(nil, hotel)).to.equal(hotel)
				expect(NotifyRules.first(nil, nil)).to.equal(nil)
			end)

			it("reads a queued hotel message back through a check", function()
				local due = NotifyRules.cleanDue({
					item = NotifyRules.HOTEL_ITEM,
					endsAt = 77,
					kind = NotifyRules.HOTEL_KIND,
				}) :: NotifyRules.Due
				expect(due.kind).to.equal(NotifyRules.HOTEL_KIND)
				expect(due.endsAt).to.equal(77)
				expect(NotifyRules.cleanDue({
					item = "VipRoom",
					endsAt = 77,
					kind = NotifyRules.HOTEL_KIND,
				})).to.equal(nil)
				expect(NotifyRules.cleanDue({ item = "VipRoom", endsAt = 77, kind = "other" })).to.equal(
					nil
				)
			end)
		end)

		describe("come back message (comeBackNotify)", function()
			local WindowRules = require(game:GetService("ReplicatedStorage").Shared.WindowRules)
			local day = NotifyRules.DAY_SECONDS

			it("lists an away_coins id slot for the dev and the live experience", function()
				expect(type(NotifyRules.COMEBACK_MESSAGE_IDS[10778775478])).to.equal("string")
				expect(type(NotifyRules.COMEBACK_MESSAGE_IDS[10778773655])).to.equal("string")
				expect(NotifyRules.messageId(NotifyRules.COMEBACK_KIND, 1)).to.equal("")
			end)

			it("queues nothing for a spa with no window cats", function()
				expect(NotifyRules.comeBackAtLeave(0, 100)).to.equal(nil)
				expect(NotifyRules.comeBackAtLeave(0 / 0, 100)).to.equal(nil)
			end)

			it("is first due a day after leaving, then once a day for seven days", function()
				local entry = NotifyRules.comeBackAtLeave(2, 1000) :: NotifyRules.ComeBack
				expect(entry.day).to.equal(1)
				expect(NotifyRules.comeBackDueAt(entry)).to.equal(1000 + day)
				local days = 1
				local last = entry
				while true do
					local nextEntry = NotifyRules.comeBackNext(last)
					if nextEntry == nil then
						break
					end
					expect(NotifyRules.comeBackDueAt(nextEntry)).to.equal(
						NotifyRules.comeBackDueAt(last) + day
					)
					days += 1
					last = nextEntry
				end
				expect(days).to.equal(NotifyRules.COMEBACK_DAYS)
				expect(NotifyRules.COMEBACK_DAYS).to.equal(7)
			end)

			it("says the coins the window really pays on return, never more", function()
				local entry = NotifyRules.comeBackAtLeave(99, 0) :: NotifyRules.ComeBack
				expect(entry.residents).to.equal(WindowRules.CUSHIONS)
				local paid = WindowRules.tips(WindowRules.CUSHIONS, day, true)
				expect(NotifyRules.comeBackCoins(entry)).to.equal(paid)
				expect(paid).to.equal(
					WindowRules.tips(WindowRules.CUSHIONS, WindowRules.JAR_SECONDS, false)
				)
				local later = NotifyRules.comeBackNext(entry) :: NotifyRules.ComeBack
				expect(NotifyRules.comeBackCoins(later)).to.equal(paid)
				expect(NotifyRules.coinsText(1440)).to.equal("1,440")
			end)

			it("reads a queued come back message back through a check", function()
				local entry =
					NotifyRules.cleanComeBack({ leftAt = 5, residents = 1, day = 3 }) :: NotifyRules.ComeBack
				expect(entry.day).to.equal(3)
				expect(NotifyRules.cleanComeBack({ leftAt = 5, residents = 0, day = 1 })).to.equal(
					nil
				)
				expect(NotifyRules.cleanComeBack({ leftAt = 5, residents = 1.5, day = 1 })).to.equal(
					nil
				)
				expect(NotifyRules.cleanComeBack({ leftAt = 5, residents = 1, day = 8 })).to.equal(
					nil
				)
				expect(NotifyRules.cleanComeBack({ leftAt = 0 / 0, residents = 1, day = 1 })).to.equal(
					nil
				)
				expect(NotifyRules.cleanComeBack({ leftAt = 5, residents = "1", day = 1 })).to.equal(
					nil
				)
				expect(NotifyRules.cleanComeBack("x")).to.equal(nil)
			end)
		end)

		describe("the bell only where a message can be sent (bellReal, issue 3052)", function()
			it("can send only with a message id and the key", function()
				expect(NotifyRules.canSendBuild("abc", true)).to.equal(true)
				expect(NotifyRules.canSendBuild("abc", false)).to.equal(false)
				expect(NotifyRules.canSendBuild("", true)).to.equal(false)
				expect(NotifyRules.canSendBuild(nil, true)).to.equal(false)
				expect(NotifyRules.canSendBuild(12, true)).to.equal(false)
			end)

			it("offers the bell as before with the switch off", function()
				expect(NotifyRules.bellOffered(false, nil)).to.equal(true)
				expect(NotifyRules.bellOffered(false, false)).to.equal(true)
			end)

			it("with the switch on, offers it only once the server said it can send", function()
				expect(NotifyRules.bellOffered(true, true)).to.equal(true)
				expect(NotifyRules.bellOffered(true, false)).to.equal(false)
				expect(NotifyRules.bellOffered(true, nil)).to.equal(false)
				expect(NotifyRules.bellOffered(true, "true")).to.equal(false)
			end)

			it(
				"dev's listed build finished message id counts, an unknown experience's does not",
				function()
					expect(NotifyRules.canSendBuild(NotifyRules.messageId(nil, 10778775478), true)).to.equal(
						true
					)
					-- live's build_done string was made on 2026-12-15 (issue 3052)
					expect(NotifyRules.canSendBuild(NotifyRules.messageId(nil, 10778773655), true)).to.equal(
						true
					)
					expect(NotifyRules.canSendBuild(NotifyRules.messageId(nil, 1), true)).to.equal(
						false
					)
				end
			)
		end)

		describe("event start message (eventNotify, issue 3407)", function()
			it("is off by default and has its own kind", function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(LiveFlags.OFF_BY_DEFAULT[NotifyRules.EVENT_FLAG]).to.equal(true)
				expect(NotifyRules.messageId(NotifyRules.EVENT_KIND, 1)).to.equal("")
			end)

			it("queues only for a player who saw the ask and an event still to come", function()
				local next = { id = "weekend1", start = 5000 }
				local entry = NotifyRules.eventAtLeave(next, true, 1000) :: NotifyRules.EventDue
				expect(entry.id).to.equal("weekend1")
				expect(entry.startsAt).to.equal(5000)
				expect(NotifyRules.eventAtLeave(next, false, 1000)).to.equal(nil)
				expect(NotifyRules.eventAtLeave(nil, true, 1000)).to.equal(nil)
				expect(NotifyRules.eventAtLeave(next, true, 5000)).to.equal(nil)
			end)

			it("reads a queued entry back checked", function()
				expect(NotifyRules.cleanEvent({ id = "weekend1", startsAt = 5000 }) ~= nil).to.equal(
					true
				)
				expect(NotifyRules.cleanEvent({ id = "bad id!", startsAt = 5000 })).to.equal(nil)
				expect(NotifyRules.cleanEvent({ id = "x", startsAt = 0 / 0 })).to.equal(nil)
				expect(NotifyRules.cleanEvent("x")).to.equal(nil)
			end)

			it("sends from the start to an hour after, never before or much later", function()
				local entry: NotifyRules.EventDue = { id = "e", startsAt = 5000 }
				expect(NotifyRules.eventSendable(entry, 4999)).to.equal(false)
				expect(NotifyRules.eventSendable(entry, 5000)).to.equal(true)
				expect(NotifyRules.eventSendable(entry, 5000 + NotifyRules.EVENT_GRACE_SECONDS)).to.equal(
					true
				)
				expect(NotifyRules.eventSendable(entry, 5001 + NotifyRules.EVENT_GRACE_SECONDS)).to.equal(
					false
				)
			end)
		end)

		describe("the events players see (eventDing, issue 4028)", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			local DAY = NotifyRules.DAY_SECONDS
			local HOUR = 3600
			local NOON = 20000 * DAY + 12 * HOUR
			-- a day event at every full hour, 15 minutes long
			local function hourly(after: number): NotifyRules.EventStart?
				local start = (math.floor(after / HOUR) + 1) * HOUR
				return { id = "LuckyDay", start = start, ends = start + 900 }
			end
			local function none(_after: number): NotifyRules.EventStart?
				return nil
			end

			it("is off by default", function()
				expect(LiveFlags.OFF_BY_DEFAULT[NotifyRules.DING_FLAG]).to.equal(true)
			end)

			it("picks the next day event to start, with its end", function()
				local entry =
					NotifyRules.eventPick(NOON, NOON, hourly, nil, nil) :: NotifyRules.EventDue
				expect(entry.id).to.equal("LuckyDay")
				expect(entry.startsAt).to.equal(NOON + HOUR)
				expect(entry.endsAt).to.equal(NOON + HOUR + 900)
				expect(entry.leftAt).to.equal(NOON)
				expect(NotifyRules.eventPick(NOON, NOON, none, nil, nil)).to.equal(nil)
			end)

			it("leaves the day's one message to a build done that day", function()
				local nextDay = 20001 * DAY
				local entry = NotifyRules.eventPick(NOON, NOON, hourly, nil, NOON + 3 * HOUR)
				expect((entry :: NotifyRules.EventDue).startsAt).to.equal(nextDay)
				-- a build done tomorrow is no reason to wait
				entry = NotifyRules.eventPick(NOON, NOON, hourly, nil, nextDay + HOUR)
				expect((entry :: NotifyRules.EventDue).startsAt).to.equal(NOON + HOUR)
			end)

			it("picks a dated event over a day event on its day, and alone", function()
				local dated: NotifyRules.EventStart =
					{ id = "WinterBells", start = NOON + 5 * HOUR }
				local entry = NotifyRules.eventPick(NOON, NOON, hourly, dated, nil)
				expect((entry :: NotifyRules.EventDue).id).to.equal("WinterBells")
				local far: NotifyRules.EventStart = { id = "WinterBells", start = NOON + 5 * DAY }
				entry = NotifyRules.eventPick(NOON, NOON, hourly, far, nil)
				expect((entry :: NotifyRules.EventDue).id).to.equal("LuckyDay")
				entry = NotifyRules.eventPick(NOON, NOON, none, far, nil)
				expect((entry :: NotifyRules.EventDue).id).to.equal("WinterBells")
				local past: NotifyRules.EventStart = { id = "WinterBells", start = NOON }
				expect(NotifyRules.eventPick(NOON, NOON, none, past, nil)).to.equal(nil)
			end)

			it("moves a late message to a later event for two days, then stops", function()
				local keep = NotifyRules.EVENT_KEEP_SECONDS
				local late = NOON + DAY
				local entry = NotifyRules.eventPick(late, NOON, hourly, nil, nil)
				expect((entry :: NotifyRules.EventDue).startsAt).to.equal(late + HOUR)
				expect((entry :: NotifyRules.EventDue).leftAt).to.equal(NOON)
				expect(NotifyRules.eventPick(NOON + keep, NOON, hourly, nil, nil)).to.equal(nil)
			end)

			it("takes only an event soon after the leave when told to (comeBackReal)", function()
				local within = 3 * HOUR
				local entry = NotifyRules.eventPick(NOON, NOON, hourly, nil, nil, within)
				expect((entry :: NotifyRules.EventDue).startsAt).to.equal(NOON + HOUR)
				expect(NotifyRules.eventPick(NOON + within, NOON, hourly, nil, nil, within)).to.equal(
					nil
				)
				-- a dated event later that day does not take the near day event's place, nor come alone
				local dated: NotifyRules.EventStart =
					{ id = "WinterBells", start = NOON + 5 * HOUR }
				entry = NotifyRules.eventPick(NOON, NOON, hourly, dated, nil, within)
				expect((entry :: NotifyRules.EventDue).id).to.equal("LuckyDay")
				expect(NotifyRules.eventPick(NOON, NOON, none, dated, nil, within)).to.equal(nil)
			end)

			it("sends only while a day event runs", function()
				local entry: NotifyRules.EventDue =
					{ id = "LuckyDay", startsAt = NOON, endsAt = NOON + 900 }
				expect(NotifyRules.eventSendable(entry, NOON - 1)).to.equal(false)
				expect(NotifyRules.eventSendable(entry, NOON)).to.equal(true)
				expect(NotifyRules.eventSendable(entry, NOON + 899)).to.equal(true)
				expect(NotifyRules.eventSendable(entry, NOON + 900)).to.equal(false)
			end)

			it(
				"keeps a message long enough to move it, and reads its times back checked",
				function()
					local grace = NotifyRules.EVENT_GRACE_SECONDS
					expect(NotifyRules.eventKeep({ id = "e", startsAt = 5000 }, 1000)).to.equal(
						4000 + grace
					)
					expect(
						NotifyRules.eventKeep({ id = "e", startsAt = 5000, leftAt = 1000 }, 1000)
					).to.equal(NotifyRules.EVENT_KEEP_SECONDS)
					-- (comeBackReal) no event later than `within` after the leave is picked, so it stays no longer
					local soon: NotifyRules.EventDue = { id = "e", startsAt = 5000, leftAt = 1000 }
					expect(NotifyRules.eventKeep(soon, 1000, 3 * 3600)).to.equal(3 * 3600 + grace)
					local raw = { id = "LuckyDay", startsAt = 5000, endsAt = 5900, leftAt = 1000 }
					local entry = NotifyRules.cleanEvent(raw) :: NotifyRules.EventDue
					expect(entry.endsAt).to.equal(5900)
					expect(entry.leftAt).to.equal(1000)
					local odd = { id = "LuckyDay", startsAt = 5000, endsAt = 0 / 0, leftAt = "x" }
					entry = NotifyRules.cleanEvent(odd) :: NotifyRules.EventDue
					expect(entry.endsAt).to.equal(nil)
					expect(entry.leftAt).to.equal(nil)
				end
			)

			it("says an event message can come only with a list of events on", function()
				local function coming(list: { string }): boolean
					return NotifyRules.eventComing(function(flag: string): boolean
						return table.find(list, flag) ~= nil
					end)
				end
				expect(coming({ "eventNotify", "eventDing", "dayEvents" })).to.equal(true)
				expect(coming({ "eventNotify", "liveEvents" })).to.equal(true)
				expect(coming({ "eventNotify", "dayEvents" })).to.equal(false)
				expect(coming({ "eventNotify", "eventDing" })).to.equal(false)
				expect(coming({ "eventDing", "dayEvents" })).to.equal(false)
			end)
		end)

		describe("a message with no text here (notifySure, issue 4447)", function()
			local UNKNOWN = 1 -- an experience with no texts at all
			local DEV = 10778775478
			local build: NotifyRules.Due = { item = "SpaTier3", endsAt = 9000 }
			local trip: NotifyRules.Due =
				{ item = "hard", endsAt = 5000, kind = NotifyRules.EXPEDITION_KIND }
			local guests: NotifyRules.Due =
				{ item = "CatHotel", endsAt = 4000, kind = NotifyRules.HOTEL_KIND }

			it("never takes the place of the build message", function()
				expect(NotifyRules.first(build, trip)).to.equal(trip) -- what went wrong
				expect(NotifyRules.first(build, NotifyRules.sendable(trip, UNKNOWN))).to.equal(
					build
				)
				expect(NotifyRules.first(build, NotifyRules.sendable(guests, UNKNOWN))).to.equal(
					build
				)
			end)
			it("counts as before where its text exists", function()
				expect(NotifyRules.sendable(trip, DEV)).to.equal(trip)
				expect(NotifyRules.sendable(guests, DEV)).to.equal(guests)
			end)
			it("leaves a build message and no message alone", function()
				expect(NotifyRules.sendable(build, UNKNOWN)).to.equal(build)
				expect(NotifyRules.sendable(nil, UNKNOWN)).to.equal(nil)
			end)
			it("is off by default", function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(LiveFlags.OFF_BY_DEFAULT[NotifyRules.SURE_FLAG]).to.equal(true)
			end)
		end)
	end)
end
