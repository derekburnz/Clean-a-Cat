--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayRules = require(Shared:WaitForChild("DayRules"))
local DayViewRules = require(Shared:WaitForChild("DayViewRules"))

return function()
	describe("DayViewRules.picture", function()
		it("gives every event a picture", function()
			for _, entry in DayRules.EVENTS do
				expect(DayViewRules.picture(entry.id) ~= nil).to.equal(true)
			end
		end)

		it("gives nothing for an unknown id", function()
			expect(DayViewRules.picture("Nope")).to.equal(nil)
			expect(DayViewRules.picture(nil)).to.equal(nil)
		end)
	end)

	describe("DayViewRules.left", function()
		it("reads hours and minutes", function()
			expect(DayViewRules.left(2 * 3600 + 14 * 60)).to.equal("2h 14m")
			expect(DayViewRules.left(41 * 60)).to.equal("41m")
			expect(DayViewRules.left(3600)).to.equal("1h 0m")
		end)

		it("rounds up and never says 0", function()
			expect(DayViewRules.left(40 * 60 + 1)).to.equal("41m")
			expect(DayViewRules.left(5)).to.equal("1m")
			expect(DayViewRules.left(-3)).to.equal("1m")
		end)
	end)

	describe("DayViewRules.line", function()
		local swap = DayViewRules.SWAP_SECONDS
		local now = 1000 * swap -- the first half of a swap
		local state: DayViewRules.State =
			{ event = "LuckyDay", ends = now + 80 * 60, next = "BowDay", nextAt = now + 140 * 60 }

		it("shows the running event and its time left first", function()
			local text, picture = DayViewRules.line(state, now)
			expect(text).to.equal("Lucky Day 1h 20m left")
			expect(picture).to.equal("Sparkle")
		end)

		it("shows the next event on the other half of the swap", function()
			local text, picture = DayViewRules.line(state, now + swap)
			expect(text).to.equal("Next: Bow Day in 2h 20m")
			expect(picture).to.equal("Bow")
		end)

		it("says when the next one comes in a gap", function()
			local text, picture =
				DayViewRules.line({ next = "BigTips", nextAt = now + 41 * 60 }, now)
			expect(text).to.equal("Next event in 41m")
			expect(picture).to.equal(DayViewRules.GAP_PICTURE)
		end)

		it("shows nothing with the switch off", function()
			local text = DayViewRules.line({}, now)
			expect(text).to.equal(nil)
		end)
	end)

	describe("DayViewRules.clock", function()
		it("reads a 12 hour time", function()
			expect(DayViewRules.clock(16, 0)).to.equal("4:00 PM")
			expect(DayViewRules.clock(0, 5)).to.equal("12:05 AM")
			expect(DayViewRules.clock(12, 30)).to.equal("12:30 PM")
			expect(DayViewRules.clock(9, 7)).to.equal("9:07 AM")
		end)
	end)
end
