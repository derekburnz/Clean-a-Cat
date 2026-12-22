--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayRules = require(Shared:WaitForChild("DayRules"))
local DayViewRules = require(Shared:WaitForChild("DayViewRules"))

return function()
	describe("DayViewRules.picture", function()
		it("gives every event a picture", function()
			for _, entry in DayRules.WITH_BUILD do
				expect(DayViewRules.picture(entry.id) ~= nil).to.equal(true)
			end
		end)

		it("gives nothing for an unknown id", function()
			expect(DayViewRules.picture("Nope")).to.equal(nil)
			expect(DayViewRules.picture(nil)).to.equal(nil)
		end)
	end)

	describe("DayViewRules.short", function()
		it("gives every event a short name of at most 12 letters and no time", function()
			for _, entry in DayRules.WITH_BUILD do
				local words, picture = DayViewRules.short({
					event = entry.id,
					ends = 900,
					next = "BowDay",
					nextAt = 2000,
				})
				expect(words).to.equal(DayViewRules.SHORT[entry.id])
				expect(#(words :: string) <= 12).to.equal(true)
				expect((words :: string):find("%d")).to.equal(nil)
				expect(picture).to.equal(DayViewRules.picture(entry.id))
			end
		end)

		it("calls Speedy Build Day Speedy Day", function()
			expect((DayViewRules.short({ event = "BuildDay", ends = 900 }))).to.equal("Speedy Day")
		end)

		it("says Soon with the present in a gap, and nothing with no event", function()
			local words, picture = DayViewRules.short({ nextAt = 2000 })
			expect(words).to.equal(DayViewRules.SOON)
			expect(picture).to.equal(DayViewRules.SURPRISE_PICTURE)
			expect((DayViewRules.short({}))).to.equal(nil)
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

	describe("DayViewRules.soon", function()
		it("reads seconds in the last minute only", function()
			expect(DayViewRules.soon(42)).to.equal("42s")
			expect(DayViewRules.soon(0.2)).to.equal("1s")
			expect(DayViewRules.soon(-3)).to.equal("1s")
			expect(DayViewRules.soon(60)).to.equal("1m")
			expect(DayViewRules.soon(4 * 60 + 10)).to.equal("5m")
		end)
	end)

	describe("DayViewRules.steady", function()
		local swap = DayViewRules.SWAP_SECONDS
		local now = 1000 * swap
		local state: DayViewRules.State =
			{ event = "LuckyDay", ends = now + 12 * 60, next = "BowDay", nextAt = now + 17 * 60 }

		it("shows the running event the whole time, never the next one", function()
			for step = 0, 3 do
				local text, picture = DayViewRules.steady(state, now + step * swap)
				expect(text).to.equal("Lucky Day 12m left")
				expect(picture).to.equal("Sparkle")
			end
		end)

		it("keeps the next event a surprise in a gap", function()
			local text, picture =
				DayViewRules.steady({ next = "BowDay", nextAt = now + 4 * 60 }, now)
			expect(text).to.equal("Next event in 4m")
			expect(picture).to.equal(DayViewRules.SURPRISE_PICTURE)
			expect(string.find(text :: string, "Bow", 1, true)).to.equal(nil)
		end)

		it("counts seconds in the last minute", function()
			local text = DayViewRules.steady({ next = "BowDay", nextAt = now + 30 }, now)
			expect(text).to.equal("Next event in 30s")
		end)

		it("shows nothing with the switch off", function()
			expect(DayViewRules.steady({}, now)).to.equal(nil)
		end)
	end)

	describe("DayViewRules.started", function()
		it("names an event that has just started", function()
			expect(DayViewRules.started(nil, "BowDay")).to.equal("BowDay")
			expect(DayViewRules.started("LuckyDay", "BowDay")).to.equal("BowDay")
		end)

		it("starts nothing for the same event, a gap or an unknown id", function()
			expect(DayViewRules.started("BowDay", "BowDay")).to.equal(nil)
			expect(DayViewRules.started("BowDay", nil)).to.equal(nil)
			expect(DayViewRules.started(nil, "Nope")).to.equal(nil)
		end)
	end)

	describe("DayViewRules.timeLeft", function()
		it("counts down the running event honestly", function()
			local ends = 1000 + 2 * 3600 + 14 * 60
			local state: DayViewRules.State = {
				event = "BigTips",
				ends = ends,
				next = "BowDay",
				nextAt = 99999,
			}
			expect(DayViewRules.timeLeft(state, 1000)).to.equal("2h 14m left")
			expect(DayViewRules.timeLeft(state, ends - 42)).to.equal("42s left")
			expect(DayViewRules.timeLeft(state, ends - 0.2)).to.equal("1s left")
		end)

		it("says when the next one starts in a gap, without its name", function()
			local text = DayViewRules.timeLeft({ next = "BowDay", nextAt = 1000 + 4 * 60 }, 1000)
			expect(text).to.equal("in 4m")
		end)

		it("shows nothing with no event and no next one", function()
			expect(DayViewRules.timeLeft({}, 1000)).to.equal(nil)
			expect(DayViewRules.timeLeft({ event = "Nope", ends = 2000 }, 1000)).to.equal(nil)
		end)

		it("keeps every running line short enough for the top bar", function()
			for _, entry in DayRules.WITH_BUILD do
				local text =
					DayViewRules.timeLeft({ event = entry.id, ends = 1000 + 71 * 3600 }, 1000)
				expect(#(text :: string) <= 12).to.equal(true)
			end
		end)
	end)

	describe("DayViewRules.kicker", function()
		it("says it is today's event while one runs, and coming soon in a gap", function()
			expect(DayViewRules.kicker({ event = "BigTips", ends = 2000 })).to.equal(
				"Today's event"
			)
			expect(DayViewRules.kicker({ nextAt = 2000 })).to.equal("Coming soon")
			expect(DayViewRules.kicker({})).to.equal(nil)
		end)
	end)

	describe("DayViewRules.hello", function()
		it("says the event started and what it does, with a picture, for every event", function()
			for _, entry in DayRules.WITH_BUILD do
				local title, says, picture = DayViewRules.hello(entry.id)
				expect(string.find(title :: string, " started!", 1, true) ~= nil).to.equal(true)
				expect(#(says :: string) > 0 and #(says :: string) <= 22).to.equal(true)
				expect(picture).to.equal(DayViewRules.PICTURES[entry.id])
			end
		end)

		it("takes its numbers from the rules", function()
			local _, lucky = DayViewRules.hello("LuckyDay")
			expect(lucky).to.equal("2x rare cats")
			local _, build = DayViewRules.hello("BuildDay")
			expect(build).to.equal("Builds go 5x faster")
		end)

		it("says nothing for no event", function()
			expect(DayViewRules.hello(nil)).to.equal(nil)
			expect(DayViewRules.hello("Nope")).to.equal(nil)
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
