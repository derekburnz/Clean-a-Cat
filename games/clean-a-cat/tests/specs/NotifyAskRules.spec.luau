--!strict
return function()
	local AskRules = require(game:GetService("ReplicatedStorage").Shared.AskRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local NotifyAskRules = require(game:GetService("ReplicatedStorage").Shared.NotifyAskRules)

	describe("NotifyAskRules", function()
		it("ships behind a switch that starts off, in the ask queue as notify", function()
			expect(table.find(LiveFlags.KEYS, NotifyAskRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[NotifyAskRules.FLAG]).to.equal(true)
			expect(AskRules.known(NotifyAskRules.ASK_ID)).to.equal(true)
			expect(AskRules.QUIET[NotifyAskRules.ASK_ID]).to.equal(nil)
		end)

		it("is due from 1:45 of play, once a save", function()
			expect(NotifyAskRules.AT).to.equal(105)
			expect(NotifyAskRules.due(104, false)).to.equal(false)
			expect(NotifyAskRules.due(105, false)).to.equal(true)
			expect(NotifyAskRules.due(4000, true)).to.equal(false)
		end)

		it("has Suds's words with its own button and names no reward", function()
			local bubble = NotifyAskRules.BUBBLE
			expect(bubble.button).to.equal("Sure!")
			expect(bubble.showMe).to.equal(false)
			local words = string.lower(bubble.title .. " " .. bubble.line)
			expect(string.find(words, "coin", 1, true)).to.equal(nil)
			expect(string.find(words, "free", 1, true)).to.equal(nil)
		end)

		it("with contextAsks waits for a first build, not the clock", function()
			local function on(flag: string): boolean
				return flag == NotifyAskRules.CONTEXT_FLAG
			end
			expect(NotifyAskRules.due(600, false, false, on)).to.equal(false)
			expect(NotifyAskRules.due(10, false, true, on)).to.equal(true)
			expect(NotifyAskRules.due(10, true, true, on)).to.equal(false)
			expect(NotifyAskRules.due(600, false, false)).to.equal(true)
		end)

		it("with notifyAsk3 waits for the tutorial and 3 minutes of this session", function()
			local SpaRules = require(game:GetService("ReplicatedStorage").Shared.SpaRules)
			local done = SpaRules.TUTORIAL_ENDS_AT
			expect(NotifyAskRules.SESSION_AT).to.equal(180)
			expect(table.find(LiveFlags.KEYS, NotifyAskRules.FLAG3)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[NotifyAskRules.FLAG3]).to.equal(true)
			-- not before 3 minutes of this session, even with the tutorial long done
			expect(NotifyAskRules.due3(179, 5000, true, false)).to.equal(false)
			expect(NotifyAskRules.due3(180, 5000, true, false)).to.equal(true)
			-- not before the tutorial is done: its time and a customer served
			expect(NotifyAskRules.due3(600, done - 1, true, false)).to.equal(false)
			expect(NotifyAskRules.due3(600, 600, false, false)).to.equal(false)
			expect(NotifyAskRules.due3(600, 600, true, false)).to.equal(true)
			-- once a save
			expect(NotifyAskRules.due3(600, 600, true, true)).to.equal(false)
			expect(NotifyAskRules.due3(0 / 0, 600, true, false)).to.equal(false)
		end)

		it("with notifyAsk3 asks about new things with a bell and no reward", function()
			local function on(flag: string): boolean
				return flag == NotifyAskRules.FLAG3
			end
			local bubble = NotifyAskRules.bubble(on)
			expect(bubble).to.equal(NotifyAskRules.BUBBLE3)
			expect(NotifyAskRules.bubble(function()
				return false
			end)).to.equal(NotifyAskRules.BUBBLE)
			expect(bubble.id).to.equal(NotifyAskRules.ASK_ID)
			expect(bubble.title).to.equal("Want a nudge for new stuff?")
			expect(bubble.icon).to.equal("bell")
			local words = string.lower(bubble.title .. " " .. bubble.line)
			expect(string.find(words, "coin", 1, true)).to.equal(nil)
			expect(string.find(words, "free", 1, true)).to.equal(nil)
		end)

		it(
			"with notifyAskTrue promises only the build done ding, and the old line comes back when off",
			function()
				expect(table.find(LiveFlags.KEYS, NotifyAskRules.TRUE_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[NotifyAskRules.TRUE_FLAG]).to.equal(true)
				local function both(flag: string): boolean
					return flag == NotifyAskRules.FLAG3 or flag == NotifyAskRules.TRUE_FLAG
				end
				local function only3(flag: string): boolean
					return flag == NotifyAskRules.FLAG3
				end
				local function onlyTrue(flag: string): boolean
					return flag == NotifyAskRules.TRUE_FLAG
				end
				local bubble = NotifyAskRules.bubble(both)
				expect(bubble).to.equal(NotifyAskRules.BUBBLE3_TRUE)
				expect(bubble.line).to.equal("A ding when your build is done.")
				expect(bubble.id).to.equal(NotifyAskRules.ASK_ID)
				expect(bubble.icon).to.equal("bell")
				expect(NotifyAskRules.bubble(only3)).to.equal(NotifyAskRules.BUBBLE3)
				expect(NotifyAskRules.BUBBLE3.line).to.equal(
					"A ding for new events and your daily spa news."
				)
				expect(NotifyAskRules.bubble(onlyTrue)).to.equal(NotifyAskRules.BUBBLE)
				local words = string.lower(bubble.title .. " " .. bubble.line)
				for _, promise in { "event", "daily", "news", "coin", "free" } do
					expect(string.find(words, promise, 1, true)).to.equal(nil)
				end
			end
		)

		describe("the ask only where its message can be sent (notifyReal, issue 3052)", function()
			local function flags(list: { string }): (flag: string) -> boolean
				return function(flag: string): boolean
					return table.find(list, flag) ~= nil
				end
			end
			local REAL = NotifyAskRules.REAL_FLAG

			it("is a switch of its own, off by default", function()
				expect(REAL).to.equal("notifyReal")
				expect(table.find(LiveFlags.KEYS, REAL)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[REAL]).to.equal(true)
			end)

			it("with the switch off the ask is as before", function()
				local isOn = flags({ NotifyAskRules.FLAG3 })
				expect(NotifyAskRules.offered(true, isOn, nil)).to.equal(true)
				expect(NotifyAskRules.offered(true, isOn, false)).to.equal(true)
				expect(NotifyAskRules.offered(false, isOn, true)).to.equal(false)
			end)

			it("the build ding bubbles need the server's word that it can send", function()
				for _, list in
					{
						{ REAL, NotifyAskRules.FLAG },
						{ REAL, NotifyAskRules.FLAG3, NotifyAskRules.TRUE_FLAG },
					}
				do
					local isOn = flags(list)
					expect(NotifyAskRules.offered(true, isOn, true)).to.equal(true)
					expect(NotifyAskRules.offered(true, isOn, false)).to.equal(false)
					expect(NotifyAskRules.offered(true, isOn, nil)).to.equal(false)
					expect(NotifyAskRules.offered(true, isOn, "true")).to.equal(false)
					expect(NotifyAskRules.offered(false, isOn, true)).to.equal(false)
				end
			end)

			it(
				"the event and daily news bubble is never offered: nothing sends those yet",
				function()
					local isOn = flags({ REAL, NotifyAskRules.FLAG3 })
					expect(NotifyAskRules.bubble(isOn)).to.equal(NotifyAskRules.BUBBLE3)
					expect(NotifyAskRules.offered(true, isOn, true)).to.equal(false)
					expect(NotifyAskRules.offered(true, isOn, nil)).to.equal(false)
				end
			)
		end)

		describe("askAfter3 (issue 4577)", function()
			local function on(flag: string): boolean
				return flag == NotifyAskRules.AFTER3_FLAG
			end
			local function off(_flag: string): boolean
				return false
			end

			it("is a switch of its own, off by default", function()
				expect(table.find(LiveFlags.KEYS, NotifyAskRules.AFTER3_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[NotifyAskRules.AFTER3_FLAG]).to.equal(true)
			end)

			it("holds an ask that is due at 1:00 until 3:00 of the visit", function()
				expect(NotifyAskRules.dueEvent(60, false)).to.equal(true)
				expect(NotifyAskRules.tooEarly(0, on)).to.equal(true)
				expect(NotifyAskRules.tooEarly(60, on)).to.equal(true)
				expect(NotifyAskRules.tooEarly(179, on)).to.equal(true)
				expect(NotifyAskRules.tooEarly(0 / 0, on)).to.equal(true)
				expect(NotifyAskRules.tooEarly(180, on)).to.equal(false)
				expect(NotifyAskRules.tooEarly(4000, on)).to.equal(false)
				expect(NotifyAskRules.tooEarly(0, off)).to.equal(false)
			end)

			it("waits while the group tile has only just come on screen", function()
				expect(NotifyAskRules.TILE_GAP).to.equal(30)
				expect(NotifyAskRules.tileWait(nil, on)).to.equal(0)
				expect(NotifyAskRules.tileWait(0, on)).to.equal(30)
				expect(NotifyAskRules.tileWait(20, on)).to.equal(10)
				expect(NotifyAskRules.tileWait(30, on)).to.equal(0)
				expect(NotifyAskRules.tileWait(900, on)).to.equal(0)
				expect(NotifyAskRules.tileWait(0, off)).to.equal(0)
			end)
		end)

		describe("eventAsk", function()
			local function flags(on: { string }): (string) -> boolean
				return function(flag: string): boolean
					return table.find(on, flag) ~= nil
				end
			end

			it("ships off and is due from 1:00 of the session, once a save", function()
				expect(table.find(LiveFlags.KEYS, NotifyAskRules.EVENT_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[NotifyAskRules.EVENT_FLAG]).to.equal(true)
				expect(NotifyAskRules.EVENT_AT).to.equal(60)
				expect(NotifyAskRules.dueEvent(59, false)).to.equal(false)
				expect(NotifyAskRules.dueEvent(60, false)).to.equal(true)
				expect(NotifyAskRules.dueEvent(600, false)).to.equal(true)
				expect(NotifyAskRules.dueEvent(600, true)).to.equal(false)
				expect(NotifyAskRules.dueEvent(0 / 0, false)).to.equal(false)
			end)

			it("names the next event, with a bell and no reward", function()
				local bubble = NotifyAskRules.bubble(flags({ NotifyAskRules.EVENT_FLAG }))
				expect(bubble).to.equal(NotifyAskRules.BUBBLE_EVENT)
				local words = string.lower(bubble.title .. " " .. bubble.line)
				expect(string.find(words, "event", 1, true)).to.be.ok()
				expect(string.find(words, "coin", 1, true)).to.equal(nil)
				expect(string.find(words, "free", 1, true)).to.equal(nil)
			end)

			it("is offered only where the event message can be sent", function()
				-- (issue 4028) with no list of events the sender reads, no message can come: not offered
				local bare = flags({ NotifyAskRules.EVENT_FLAG, NotifyAskRules.REAL_FLAG })
				expect(NotifyAskRules.offered(true, bare, true, true)).to.equal(false)
				local isOn = flags({
					NotifyAskRules.EVENT_FLAG,
					NotifyAskRules.REAL_FLAG,
					"eventNotify",
					"eventDing",
					"dayEvents",
				})
				expect(NotifyAskRules.offered(true, isOn, true, true)).to.equal(true)
				expect(NotifyAskRules.offered(true, isOn, true, false)).to.equal(false)
				expect(NotifyAskRules.offered(true, isOn, true, nil)).to.equal(false)
				expect(NotifyAskRules.offered(false, isOn, true, true)).to.equal(false)
			end)

			it("names the daily gift only where that message can be sent (comeBackReal)", function()
				local EVENT = NotifyAskRules.EVENT_FLAG
				local both = flags({ EVENT, "comeBackReal", "comeBackNotify" })
				expect(NotifyAskRules.bubble(both, true)).to.equal(NotifyAskRules.BUBBLE_DAILY)
				expect(string.find(NotifyAskRules.BUBBLE_DAILY.line, "daily gift", 1, true)).to.be.ok()
				expect(NotifyAskRules.bubble(both, nil)).to.equal(NotifyAskRules.BUBBLE_EVENT)
				expect(NotifyAskRules.bubble(both, false)).to.equal(NotifyAskRules.BUBBLE_EVENT)
				for _, one in { "comeBackReal", "comeBackNotify" } do
					expect(NotifyAskRules.bubble(flags({ EVENT, one }), true)).to.equal(
						NotifyAskRules.BUBBLE_EVENT
					)
				end
			end)

			it("can send the event message on dev and live, with the key only", function()
				local NotifyRules = require(game:GetService("ReplicatedStorage").Shared.NotifyRules)
				expect(NotifyRules.canSendEvent(10778775478, true)).to.equal(true)
				expect(NotifyRules.canSendEvent(10778773655, true)).to.equal(true)
				expect(NotifyRules.canSendEvent(10778773655, false)).to.equal(false)
				expect(NotifyRules.canSendEvent(1, true)).to.equal(false)
			end)
		end)
	end)
end
