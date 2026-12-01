--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

return function()
	local DAY = AdventRules.DAY
	local START = AdventRules.start(2026)

	local function record(): { [string]: any }
		return { year = 0, opened = {}, day = 0, caught = 0 }
	end

	local function count(states: { string }, letter: string): number
		local n = 0
		for _, state in states do
			if state == letter then
				n += 1
			end
		end
		return n
	end

	describe("AdventRules (issue 1394)", function()
		it("is off by default and has 24 prizes, nothing for Robux", function()
			expect(LiveFlags.OFF_BY_DEFAULT[AdventRules.FLAG]).to.equal(true)
			expect(#AdventRules.PRIZES).to.equal(AdventRules.DOORS)
			for door = 1, AdventRules.DOORS do
				expect(#AdventRules.lines(door) >= 1).to.equal(true)
				expect(AdventRules.textFor(door) ~= "").to.equal(true)
			end
		end)

		it("opens door 1 on Dec 1 at 17:00 UTC and closes on Jan 3 at 17:00 UTC", function()
			expect(START).to.equal(1796144400) -- 2026-12-01T17:00:00Z
			expect(AdventRules.close(2026)).to.equal(1798995600) -- 2027-01-03T17:00:00Z
			expect(AdventRules.season(START - 1)).to.equal(nil)
			expect(AdventRules.season(START)).to.equal(2026)
			expect(AdventRules.season(AdventRules.close(2026) - 1)).to.equal(2026) -- January counts for 2026
			expect(AdventRules.season(AdventRules.close(2026))).to.equal(nil)
			expect(AdventRules.season(START - 30 * DAY)).to.equal(nil)
		end)

		it("moves today's door on every 24 h and stops at 24", function()
			expect(AdventRules.today(2026, START)).to.equal(1)
			expect(AdventRules.today(2026, START + DAY - 1)).to.equal(1)
			expect(AdventRules.today(2026, START + DAY)).to.equal(2)
			expect(AdventRules.today(2026, START + 23 * DAY)).to.equal(24)
			expect(AdventRules.today(2026, START + 30 * DAY)).to.equal(24)
		end)

		it("readies only today's door on time, and nothing later", function()
			local states = AdventRules.states(record(), 2026, START + 2 * DAY + 5)
			expect(states[3]).to.equal(AdventRules.READY)
			expect(states[4]).to.equal(AdventRules.LATER)
			-- doors 1 and 2 were missed: both ready as catch-up, lowest first
			expect(states[1]).to.equal(AdventRules.READY)
			expect(states[2]).to.equal(AdventRules.READY)
			expect(AdventRules.readyCount(states)).to.equal(3)
		end)

		it("lets a late player open today's door and 2 missed ones a day", function()
			local advent = record()
			local now = START + 9 * DAY + 60 -- door 10 is today, doors 1 to 9 missed
			expect(AdventRules.readyCount(AdventRules.states(advent, 2026, now))).to.equal(3)
			expect(AdventRules.open(advent, 10, now)).to.equal(AdventRules.PRIZES[10]) -- today's never counts
			expect(AdventRules.open(advent, 1, now)).to.equal(AdventRules.PRIZES[1])
			expect(AdventRules.open(advent, 2, now)).to.equal(AdventRules.PRIZES[2])
			expect(AdventRules.open(advent, 3, now)).to.equal(nil) -- two catch-ups today already
			expect(AdventRules.readyCount(AdventRules.states(advent, 2026, now))).to.equal(0)
			-- the next day: door 11 and two more missed ones
			local later = now + DAY
			local states = AdventRules.states(advent, 2026, later)
			expect(states[11]).to.equal(AdventRules.READY)
			expect(states[3]).to.equal(AdventRules.READY)
			expect(states[4]).to.equal(AdventRules.READY)
			expect(states[5]).to.equal(AdventRules.LATER)
			expect(count(states, AdventRules.OPENED)).to.equal(3)
		end)

		it("never opens a door twice, a later door, or anything outside the calendar", function()
			local advent = record()
			expect(AdventRules.open(advent, 1, START + 10)).to.equal(AdventRules.PRIZES[1])
			expect(AdventRules.open(advent, 1, START + 20)).to.equal(nil)
			expect(AdventRules.open(advent, 2, START + 20)).to.equal(nil) -- tomorrow's
			expect(AdventRules.open(record(), 1, START - 10)).to.equal(nil)
			expect(AdventRules.open(record(), 24, AdventRules.close(2026))).to.equal(nil)
			expect(AdventRules.open(record(), 0, START + 10)).to.equal(nil)
			expect(AdventRules.open(record(), 25, START + 10)).to.equal(nil)
		end)

		it("starts a record from another year afresh", function()
			local advent = { year = 2025, opened = { 1, 2, 3 }, day = 4, caught = 2 }
			expect(AdventRules.open(advent, 1, START + 10)).to.equal(AdventRules.PRIZES[1])
			expect(advent.year).to.equal(2026)
			expect(#advent.opened).to.equal(1)
		end)

		it("ignores junk in a damaged record", function()
			local advent = { year = 2026, opened = { "x", 99, 1.5, -1 }, day = 0, caught = 0 }
			local states = AdventRules.states(advent, 2026, START + 10)
			expect(states[1]).to.equal(AdventRules.READY)
			expect(count(states, AdventRules.OPENED)).to.equal(0)
		end)

		it("sends the states as 24 letters and reads only those back", function()
			local states = AdventRules.states(record(), 2026, START + 3 * DAY)
			local text = AdventRules.encode(states)
			expect(#text).to.equal(24)
			local back = AdventRules.decode(text)
			expect(back ~= nil and back[4] == AdventRules.READY).to.equal(true)
			expect(AdventRules.decode("short")).to.equal(nil)
			expect(AdventRules.decode(string.rep("x", 24))).to.equal(nil)
			expect(AdventRules.decode(nil)).to.equal(nil)
		end)

		it("writes a short prize on each tile", function()
			expect(AdventRules.lines(1)[1]).to.equal("200 coins")
			expect(AdventRules.lines(4)[1]).to.equal("Lucky Hour")
			expect(AdventRules.lines(4)[2]).to.equal("10 min")
			expect(AdventRules.lines(12)[1]).to.equal("Star crate")
			expect(AdventRules.lines(12)[2]).to.equal("+750 coins")
			expect(AdventRules.lines(16)[1]).to.equal("2 crates")
			expect(AdventRules.lines(18)[1]).to.equal("Next bow")
		end)

		it("has the advent record in a new save", function()
			local save = SaveSchema.template(0)
			expect(save.advent.year).to.equal(0)
			expect(#save.advent.opened).to.equal(0)
		end)
	end)
end
