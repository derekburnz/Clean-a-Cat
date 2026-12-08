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
				local soon = AdventViewRules.headline("Sat 10:00 AM", nil, nil)
				expect(soon.kind).to.equal("soon")
				expect(soon.text).to.equal("Opens Sat 10:00 AM")
				local ready = AdventViewRules.headline(nil, 15, "7:00 PM")
				expect(ready.kind).to.equal("ready")
				expect(ready.text).to.equal("Door 15 is ready!")
				expect(AdventViewRules.headline(nil, nil, "7:00 PM").text).to.equal(
					"Next door 7:00 PM"
				)
				expect(AdventViewRules.headline(nil, nil, nil).kind).to.equal("done")
			end
		)

		it("finds the doors that just opened, for the pop", function()
			local at = AdventRules.DECEMBER_1 + 14 * DAY + 9 * 3600
			local before = AdventRules.doors({ 12, 13 }, at, true)
			local after = AdventRules.doors({ 12, 13, 15 }, at, true)
			local fresh = AdventViewRules.newlyOpened(before, after)
			expect(#fresh).to.equal(1)
			expect(fresh[1]).to.equal(15)
			expect(#AdventViewRules.newlyOpened({}, after)).to.equal(0)
		end)
	end)
end
