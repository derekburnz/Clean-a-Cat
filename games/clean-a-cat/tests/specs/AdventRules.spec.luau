--!strict
return function()
	local AdventRules = require(game:GetService("ReplicatedStorage").Shared.AdventRules)
	local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	local DAY = 86400
	local START = ChristmasRules.START -- the event start, whatever day it moves to
	local function dec(day: number, hour: number): number
		return AdventRules.DECEMBER_1 + (day - 1) * DAY + hour * 3600
	end

	describe("AdventRules (advent, issue 2178)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, AdventRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[AdventRules.FLAG]).to.equal(true)
		end)

		it("counts door 1 from 1 December 2026, 00:00 UTC", function()
			expect(os.date("!%Y-%m-%d %H:%M", AdventRules.DECEMBER_1)).to.equal("2026-12-01 00:00")
			local from, to = AdventRules.window(15)
			expect(os.date("!%Y-%m-%d %H:%M", from)).to.equal("2026-12-15 00:00")
			expect(to - from).to.equal(DAY)
		end)

		it("runs only with both switches on and inside the event", function()
			expect(AdventRules.running(true, true, START)).to.equal(true)
			expect(AdventRules.running(true, true, START - 1)).to.equal(false)
			expect(AdventRules.running(false, true, START + 10)).to.equal(false)
			expect(AdventRules.running(true, false, START + 10)).to.equal(false)
		end)

		-- the first door is the start's own UTC day: 10 with the Dec 10 00:00 UTC start (issue 2685)
		local FIRST = (START - AdventRules.DECEMBER_1) // DAY + 1

		it("shows the days before the event grey and missed for everyone", function()
			local at = START + 60
			expect(FIRST >= 1 and FIRST < 15).to.equal(true)
			for door = 1, FIRST - 1 do
				expect(AdventRules.state(door, {}, at, true)).to.equal("missed")
				expect(AdventRules.canOpen(door, {}, at, true)).to.equal(nil)
			end
			expect(AdventRules.state(FIRST, {}, at, true)).to.equal("today")
			expect(AdventRules.state(FIRST + 1, {}, at, true)).to.equal("later")
		end)

		it("opens the first door only from the event's start", function()
			expect(AdventRules.state(FIRST, {}, START - 1, true)).to.equal("later")
			expect(AdventRules.canOpen(FIRST, {}, START - 1, true)).to.equal(nil)
			expect(AdventRules.canOpen(FIRST, {}, START, true)).to.equal(FIRST)
			expect(AdventRules.canOpen(FIRST, {}, dec(FIRST, 23), true)).to.equal(FIRST)
			expect(AdventRules.canOpen(FIRST, {}, dec(FIRST + 1, 0), true)).to.equal(nil)
		end)

		it("opens a door only on its own UTC day and only once", function()
			local at = dec(15, 12)
			expect(AdventRules.canOpen(15, {}, at, true)).to.equal(15)
			expect(AdventRules.canOpen(16, {}, at, true)).to.equal(nil)
			expect(AdventRules.canOpen(14, {}, at, true)).to.equal(nil)
			expect(AdventRules.canOpen(15, { 15 }, at, true)).to.equal(nil)
			expect(AdventRules.canOpen(15, {}, at, false)).to.equal(nil)
			expect(AdventRules.canOpen(15, {}, dec(15, 0), true)).to.equal(15)
			expect(AdventRules.canOpen(15, {}, dec(16, 0), true)).to.equal(nil)
		end)

		it("keeps a missed day missed", function()
			-- played on the 13th, away on the 14th, back on the 15th
			local opened = { 13 }
			local at = dec(15, 9)
			expect(AdventRules.state(13, opened, at, true)).to.equal("open")
			expect(AdventRules.state(14, opened, at, true)).to.equal("missed")
			expect(AdventRules.canOpen(14, opened, at, true)).to.equal(nil)
			expect(AdventRules.today(opened, at, true)).to.equal(15)
		end)

		it("turns away anything but a whole door number", function()
			local at = dec(15, 9)
			for _, bad in { 0, 25, -1, 15.5, "15", {}, true, 0 / 0, math.huge } :: { any } do
				expect(AdventRules.canOpen(bad, {}, at, true)).to.equal(nil)
			end
			expect(AdventRules.canOpen(nil, {}, at, true)).to.equal(nil)
		end)

		it("gives the big star on door 24", function()
			expect(AdventRules.ownsStar({ 12, 23 })).to.equal(false)
			expect(AdventRules.ownsStar({ 24 })).to.equal(true)
			expect(AdventRules.canOpen(24, {}, dec(24, 23), true)).to.equal(24)
			local doors = AdventRules.doors({}, dec(24, 1), true)
			expect(doors[24].big).to.equal(true)
			expect(doors[24].icon).to.equal("Star")
		end)

		it("pays no bells and nothing random but the one Bubble Crate", function()
			expect(#AdventRules.REWARDS).to.equal(AdventRules.DOORS)
			local crates = 0
			for _, reward in AdventRules.REWARDS do
				local any = reward :: any
				expect(any.bells).to.equal(nil)
				expect(any.lucky).to.equal(nil)
				expect(any.credit).to.equal(nil)
				if reward.crate then
					crates += 1
					expect(reward.crate).to.equal("normal")
				end
			end
			expect(crates).to.equal(1)
		end)

		it("shows the next door's time only while doors are left", function()
			expect(AdventRules.nextAt(dec(15, 9))).to.equal(dec(16, 0))
			expect(AdventRules.nextAt(START - 3600)).to.equal(START)
			expect(AdventRules.nextAt(dec(24, 9))).to.equal(nil)
		end)

		it(
			"keeps each door open through the next UTC day with adventTwoDays (issue 2965)",
			function()
				expect(table.find(LiveFlags.KEYS, AdventRules.LONG_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[AdventRules.LONG_FLAG]).to.equal(true)
				-- Dec 24, 8 PM ET is Dec 25 01:00 UTC: the star door still opens with the switch, not without it
				local eve = dec(25, 1)
				expect(AdventRules.canOpen(24, {}, eve, true, true)).to.equal(24)
				expect(AdventRules.canOpen(24, {}, eve, true, false)).to.equal(nil)
				expect(AdventRules.canOpen(24, {}, eve, true)).to.equal(nil)
				expect(AdventRules.today({}, eve, true, true)).to.equal(24)
				-- gone once the second UTC day is over
				expect(AdventRules.state(24, {}, dec(26, 0), true, true)).to.equal("missed")
				-- two doors open at once: the older one first, both claimable, the one after still later
				local at = dec(16, 3)
				expect(AdventRules.state(15, {}, at, true, true)).to.equal("today")
				expect(AdventRules.state(16, {}, at, true, true)).to.equal("today")
				expect(AdventRules.state(17, {}, at, true, true)).to.equal("later")
				expect(AdventRules.state(14, {}, at, true, true)).to.equal("missed")
				expect(AdventRules.today({}, at, true, true)).to.equal(15)
				expect(AdventRules.today({ 15 }, at, true, true)).to.equal(16)
				expect(AdventRules.canOpen(15, { 15 }, at, true, true)).to.equal(nil)
				local doors = AdventRules.doors({}, at, true, true)
				expect(doors[15].state).to.equal("today")
				expect(doors[16].state).to.equal("today")
				-- never past the event's end
				local _, to = AdventRules.window(24, true)
				expect(to <= ChristmasRules.FINISH).to.equal(true)
				-- never before the event's start
				local from = AdventRules.window(1, true)
				expect(from >= START).to.equal(true)
			end
		)

		it("opens only today's door by the Eastern date with adventToday (issue 3802)", function()
			local EASTERN: AdventRules.Span = "eastern"
			expect(table.find(LiveFlags.KEYS, AdventRules.TODAY_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[AdventRules.TODAY_FLAG]).to.equal(true)
			expect(AdventRules.span(false, false)).to.equal(false)
			expect(AdventRules.span(true, false)).to.equal(true)
			expect(AdventRules.span(true, true)).to.equal("eastern")
			expect(AdventRules.span(false, true)).to.equal("eastern")
			local from, to = AdventRules.window(21, EASTERN)
			expect(os.date("!%Y-%m-%d %H:%M", from)).to.equal("2026-12-21 05:00")
			expect(to - from).to.equal(DAY)
			-- every moment of the event after the first door has at most one door to open
			for hour = 0, 15 * 24 do
				local at = dec(10, 0) + hour * 3600
				local open = 0
				for door = 1, 24 do
					if AdventRules.state(door, {}, at, true, EASTERN) == "today" then
						open += 1
					end
				end
				expect(open <= 1).to.equal(true)
			end
			-- Dec 21, 10 AM ET (15:00 UTC): door 21 only; door 20, open there under adventTwoDays, is refused
			local at = dec(21, 15)
			expect(AdventRules.canOpen(20, {}, at, true, true)).to.equal(20)
			expect(AdventRules.canOpen(20, {}, at, true, EASTERN)).to.equal(nil)
			expect(AdventRules.state(20, {}, at, true, EASTERN)).to.equal("missed")
			expect(AdventRules.canOpen(21, {}, at, true, EASTERN)).to.equal(21)
			expect(AdventRules.state(22, {}, at, true, EASTERN)).to.equal("later")
			expect(AdventRules.today({}, at, true, EASTERN)).to.equal(21)
			expect(AdventRules.today({ 21 }, at, true, EASTERN)).to.equal(nil)
			expect(AdventRules.nextAt(at, EASTERN)).to.equal(dec(22, 5))
			-- Dec 21, 11 PM ET (Dec 22 04:00 UTC) is still the 21st in the US: door 22 waits
			local late = dec(22, 4)
			expect(AdventRules.canOpen(21, {}, late, true, EASTERN)).to.equal(21)
			expect(AdventRules.canOpen(22, {}, late, true, EASTERN)).to.equal(nil)
			-- the star door lasts all of Christmas Eve in the US, then is gone at midnight ET
			expect(AdventRules.canOpen(24, {}, dec(25, 1), true, EASTERN)).to.equal(24)
			expect(AdventRules.canOpen(23, {}, dec(25, 1), true, EASTERN)).to.equal(nil)
			expect(AdventRules.state(24, {}, dec(25, 5), true, EASTERN)).to.equal("missed")
			local _, last = AdventRules.window(24, EASTERN)
			expect(last <= ChristmasRules.FINISH).to.equal(true)
		end)

		it("misses every door left once 24 December is over", function()
			local at = dec(26, 5)
			for door = 1, 24 do
				expect(AdventRules.state(door, { 20 }, at, true)).to.equal(
					if door == 20 then "open" else "missed"
				)
			end
			expect(AdventRules.today({}, at, true)).to.equal(nil)
		end)

		it("cleans and carries the opened list", function()
			local cleaned = AdventRules.clean({ 13, 12, 12, 0, 25, 3.5, "x" })
			expect(#cleaned).to.equal(2)
			expect(cleaned[1]).to.equal(12)
			expect(AdventRules.encode({ 12, 18 })).to.equal("12,18")
			local back = AdventRules.decode("18,12,99")
			expect(#back).to.equal(2)
			expect(back[1]).to.equal(12)
			expect(#AdventRules.decode(nil)).to.equal(0)
		end)
	end)
end
