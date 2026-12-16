--!strict
return function()
	local AdventRules = require(game:GetService("ReplicatedStorage").Shared.AdventRules)
	local AdventViewRules = require(game:GetService("ReplicatedStorage").Shared.AdventViewRules)
	local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)

	local DAY = 86400
	local START = ChristmasRules.START

	describe("AdventViewRules (advent, issue 2337)", function()
		it(
			"offers the calendar with both switches before the start, never after the end",
			function()
				expect(AdventViewRules.offered(true, true, START - 4 * DAY)).to.equal(true)
				expect(AdventViewRules.offered(true, true, START + DAY)).to.equal(true)
				expect(AdventViewRules.offered(true, true, ChristmasRules.FINISH)).to.equal(false)
				expect(AdventViewRules.offered(false, true, START + DAY)).to.equal(false)
				expect(AdventViewRules.offered(true, false, START + DAY)).to.equal(false)
			end
		)

		it("opens no door before the start, whatever the card shows", function()
			local before = START - 4 * DAY
			expect(AdventViewRules.early(before)).to.equal(true)
			expect(AdventViewRules.early(START)).to.equal(false)
			local running = AdventRules.running(true, true, before)
			expect(running).to.equal(false)
			expect(AdventRules.today({}, before, running)).to.equal(nil)
			for door = 1, AdventRules.DOORS do
				expect(AdventRules.canOpen(door, {}, before, running)).to.equal(nil)
				expect(AdventRules.state(door, {}, before, running) ~= "today").to.equal(true)
			end
		end)

		it(
			"says when it opens, then today's door, then the next door's time, then all done",
			function()
				local soon = AdventViewRules.headline("Dec 12, 10:00 AM", nil, nil)
				expect(soon.kind).to.equal("soon")
				expect(soon.text).to.equal("Opens Dec 12, 10:00 AM")
				local ready = AdventViewRules.headline(nil, 15, "7:00 PM")
				expect(ready.kind).to.equal("ready")
				expect(ready.text).to.equal("Door 15 is ready!")
				expect(AdventViewRules.headline(nil, nil, "7:00 PM").text).to.equal(
					"Next door 7:00 PM"
				)
				expect(AdventViewRules.headline(nil, nil, nil).kind).to.equal("done")
			end
		)

		it("names the oldest waiting door first with adventOldest (issue 3289)", function()
			-- 16 December 13:00 UTC with adventTwoDays: doors 15 and 16 both wait, 14 is missed
			local at = AdventRules.DECEMBER_1 + 15 * DAY + 13 * 3600
			local doors = AdventRules.doors({ 12, 13 }, at, true, true)
			expect(AdventViewRules.ready(doors, true)).to.equal(15)
			expect(AdventViewRules.ready(doors, false)).to.equal(16) -- as before
			expect(AdventViewRules.ready(doors, true)).to.equal(
				AdventRules.today({ 12, 13 }, at, true, true)
			)
			local after = AdventRules.doors({ 12, 13, 15 }, at, true, true)
			expect(AdventViewRules.ready(after, true)).to.equal(16)
			local done = AdventRules.doors({ 12, 13, 15, 16 }, at, true, true)
			expect(AdventViewRules.ready(done, true)).to.equal(nil)
			expect(AdventViewRules.ready({}, true)).to.equal(nil)
		end)

		it("finds the doors that just opened, for the pop", function()
			local at = AdventRules.DECEMBER_1 + 14 * DAY + 9 * 3600
			local before = AdventRules.doors({ 12, 13 }, at, true)
			local after = AdventRules.doors({ 12, 13, 15 }, at, true)
			local fresh = AdventViewRules.newlyOpened(before, after)
			expect(#fresh).to.equal(1)
			expect(fresh[1]).to.equal(15)
			expect(#AdventViewRules.newlyOpened({}, after)).to.equal(0)
		end)

		it("lays every door out whole on a phone held sideways (issue 2484)", function()
			-- 667 by 375 at the smallest scale (0.75): a short screen; doors of 64 px (48 real) or 59 (44 real)
			local phone = AdventViewRules.layout(24, 809, 180, 6, 64, 59, true)
			expect(phone.scrolls).to.equal(false)
			expect(phone.columns).to.equal(12)
			expect(phone.side >= 59).to.equal(true)
			expect(phone.width <= 809).to.equal(true)
			local calm = AdventViewRules.layout(24, 809, 208, 6, 64, 59, true)
			expect(calm.scrolls).to.equal(false)
			expect(calm.height <= 208).to.equal(true)
			expect(calm.side >= 59).to.equal(true)
			expect(calm.width <= 809).to.equal(true)
			-- a desktop keeps big doors, eight across in three lines
			local desk = AdventViewRules.layout(24, 692, 380, 10, 48, 44, false)
			expect(desk.scrolls).to.equal(false)
			expect(desk.columns).to.equal(8)
			expect(desk.side >= 48).to.equal(true)
			-- a tall screen keeps six across in four lines
			local tall = AdventViewRules.layout(24, 692, 600, 10, 48, 44, false)
			expect(tall.columns).to.equal(6)
		end)
	end)
end
