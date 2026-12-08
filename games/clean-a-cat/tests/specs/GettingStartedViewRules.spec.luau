--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local GettingStartedViewRules = require(Shared:WaitForChild("GettingStartedViewRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))

return function()
	local function on(): boolean
		return true
	end
	local function off(): boolean
		return false
	end
	local function only(...: string): (flag: string) -> boolean
		local set: { [string]: boolean } = {}
		for _, name in { ... } do
			set[name] = true
		end
		return function(flag: string): boolean
			return set[flag] == true
		end
	end

	describe("GuideViewRules.line place and total (gettingStarted, issue 2210)", function()
		it("gives the place on the path and its length", function()
			local line = GuideViewRules.line(GuideRules.PATH_BASE + 5, 0)
			assert(line, "a line")
			expect(line.place).to.equal(5)
			expect(line.total).to.equal(#GuideRules.PATH)
		end)

		it("gives the place on the old list", function()
			local line = GuideViewRules.line(2, 0)
			assert(line, "a line")
			expect(line.place).to.equal(2)
			expect(line.total).to.equal(#GuideRules.STEPS)
		end)

		it("gives none for a Wash N cats past the list", function()
			local line = GuideViewRules.line(GuideRules.PATH_BASE + #GuideRules.PATH + 1, 0)
			assert(line, "a line")
			expect(line.place).to.equal(nil)
			expect(line.total).to.equal(nil)
		end)
	end)

	describe("GettingStartedViewRules.shows and header", function()
		it("shows only with the switch on and a step on the list", function()
			local line = GuideViewRules.line(GuideRules.PATH_BASE + 3, 0)
			local past = GuideViewRules.line(GuideRules.PATH_BASE + #GuideRules.PATH + 2, 0)
			expect(GettingStartedViewRules.shows(line, on)).to.equal(true)
			expect(GettingStartedViewRules.shows(line, off)).to.equal(false)
			expect(GettingStartedViewRules.shows(past, on)).to.equal(false)
			expect(GettingStartedViewRules.shows(nil, on)).to.equal(false)
		end)

		it("says the place out of the total", function()
			local line = GuideViewRules.line(GuideRules.PATH_BASE + 5, 0)
			expect(GettingStartedViewRules.header(line)).to.equal(`5 / {#GuideRules.PATH}`)
			expect(GettingStartedViewRules.header(nil)).to.equal(nil)
		end)
	end)

	describe("GettingStartedViewRules.days", function()
		it("hides with the check in card off", function()
			expect(GettingStartedViewRules.days(1, 0, nil, off)).to.equal(nil)
		end)

		it("ticks the days taken and marks the one waiting", function()
			local days = GettingStartedViewRules.days(3, 2, nil, only(CheckinRules.FLAG))
			assert(days, "a row")
			expect(#days.dots).to.equal(CheckinRules.DAYS)
			expect(days.dots[1].got).to.equal(true)
			expect(days.dots[2].got).to.equal(true)
			expect(days.dots[3].got).to.equal(false)
			expect(days.dots[3].today).to.equal(true)
			expect(days.dots[4].today).to.equal(false)
		end)

		it("hides once the first card is done", function()
			expect(GettingStartedViewRules.days(nil, 7, nil, only(CheckinRules.FLAG))).to.equal(nil)
			expect(GettingStartedViewRules.days(1, 7, 1.5, only(CheckinRules.FLAG))).to.equal(nil)
			expect(GettingStartedViewRules.days(1, 0, 1.5, only(CheckinRules.FLAG))).to.equal(nil)
		end)

		it("ends in the day 7 prize's picture for each reward list", function()
			for _, flags in
				{
					only(CheckinRules.FLAG),
					only(CheckinRules.FLAG, CheckinRules.PLUS_FLAG),
					only(CheckinRules.FLAG, CheckinRules.BEST_FLAG),
				}
			do
				local days = GettingStartedViewRules.days(1, 0, nil, flags)
				assert(days, "a row")
				expect(type(days.prize)).to.equal("string")
				expect(#days.prize > 0).to.equal(true)
			end
		end)

		it("reads junk as nothing", function()
			local days = GettingStartedViewRules.days("x", -4, "y", only(CheckinRules.FLAG))
			assert(days, "a row")
			for _, dot in days.dots do
				expect(dot.got).to.equal(false)
				expect(dot.today).to.equal(false)
			end
		end)
	end)
end
