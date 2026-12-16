--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventRules = require(Shared:WaitForChild("EventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	local HOUR = 3600

	local function record(
		id: string,
		start: number,
		hours: number,
		effects: { [string]: any }
	): { [string]: any }
		return { id = id, start = start, ["end"] = start + hours * HOUR, effects = effects }
	end

	describe("EventRules (issue 1399)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[EventRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, EventRules.FLAG) ~= nil).to.equal(true)
		end)

		it("keeps a record inside the caps", function()
			local event = EventRules.clean(
				record("weekend", 1000, 2, { coins = 2, visitors = 3, freeBow = true })
			)
			expect(event ~= nil).to.equal(true)
			if event then
				expect(event.effects.coins).to.equal(2)
				expect(event.effects.visitors).to.equal(3)
				expect(event.effects.freeBow).to.equal(1)
				expect(event.ends).to.equal(1000 + 2 * HOUR)
			end
		end)

		it("drops a record outside the caps whole, never clamped", function()
			local bad = {
				record("a", 0, 2, { coins = 2.5 }),
				record("b", 0, 2, { visitors = 4 }),
				record("c", 0, 2, { rareRush = 0.5 }),
				record("d", 0, 2, { coins = 2, jump = 2 }), -- an effect we do not know
				record("e", 0, 2, { freeBow = 1 }),
				record("f", 0, 0.25, { coins = 2 }), -- under 30 minutes
				record("g", 0, 73, { coins = 2 }), -- over 72 hours
				record("h", 0, 2, {}),
				record("bad id!", 0, 2, { coins = 2 }),
				record("i", 0, 2, { coins = 0 / 0 }),
				{ id = "j", start = "now", ["end"] = 10, effects = { coins = 2 } },
				"junk",
			}
			for _, raw in bad do
				expect((EventRules.clean(raw))).to.equal(nil)
			end
			expect(#EventRules.list(bad)).to.equal(0)
			expect(#EventRules.list("junk")).to.equal(0)
		end)

		it("runs an event only between its start and end", function()
			local events = EventRules.list({ record("a", 1000, 1, { coins = 2 }) })
			expect(EventRules.running(events, 999).coins).to.equal(nil)
			expect(EventRules.running(events, 1000).coins.value).to.equal(2)
			expect(EventRules.running(events, 1000 + HOUR - 1).coins.value).to.equal(2)
			expect(EventRules.running(events, 1000 + HOUR).coins).to.equal(nil)
		end)

		it(
			"runs at most two events, the earliest started, and the larger value of a shared effect",
			function()
				local events = EventRules.list({
					record("late", 300, 2, { visitors = 3 }),
					record("first", 100, 2, { coins = 1.5 }),
					record("second", 200, 2, { coins = 2, rareRush = 2 }),
				})
				local now = EventRules.running(events, 400)
				expect(now.coins.value).to.equal(2)
				expect(now.coins.id).to.equal("second")
				expect(now.rareRush.value).to.equal(2)
				expect(now.visitors).to.equal(nil) -- a third event waits
			end
		)

		it("adds to Lucky Hour instead of multiplying", function()
			-- 100 coins, Lucky Hour pays 100 more from the same 100, and a 2x event 100 more: 3x, never 4x
			expect(EventRules.coinExtra(100, 2)).to.equal(100)
			expect(EventRules.coinExtra(100, 1.5)).to.equal(50)
			expect(EventRules.coinExtra(100, nil)).to.equal(0)
			expect(EventRules.coinExtra(100, 1)).to.equal(0)
			expect(EventRules.coinExtra(100, 9)).to.equal(100) -- never past 2x
			expect(EventRules.coinExtra(0, 2)).to.equal(0)
		end)

		it("says what runs and for how long, calmly", function()
			expect(EventRules.line("coins", 2, 80 * 60)).to.equal("2x coins for 1h 20m")
			expect(EventRules.line("coins", 1.5, 45 * 60)).to.equal("1.5x coins for 45m")
			expect(EventRules.line("visitors", 3, 2 * HOUR)).to.equal("3x special visitors for 2h")
			expect(EventRules.line("coins", 2, 10)).to.equal("2x coins for 1m")
			expect(EventRules.line("coins", 2, 0)).to.equal(nil)
			expect(EventRules.line("coins", 1, HOUR)).to.equal(nil)
		end)

		it("finds the event that starts next", function()
			local a = EventRules.clean(record("a", 5000, 2, { coins = 2 })) :: EventRules.Event
			local b = EventRules.clean(record("b", 3000, 2, { coins = 2 })) :: EventRules.Event
			local next = EventRules.nextStarting({ a, b }, 1000) :: EventRules.Event
			expect(next.id).to.equal("b")
			expect((EventRules.nextStarting({ a, b }, 3000) :: EventRules.Event).id).to.equal("a")
			expect(EventRules.nextStarting({ a, b }, 5000)).to.equal(nil)
		end)
	end)
end
