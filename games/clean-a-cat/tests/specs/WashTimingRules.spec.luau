--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FiveStarRules = require(Shared:WaitForChild("FiveStarRules"))
local HeartRules = require(Shared:WaitForChild("HeartRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))
local WashTimingRules = require(Shared:WaitForChild("WashTimingRules"))

return function()
	describe("WashTimingRules", function()
		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WashTimingRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, WashTimingRules.FLAG) ~= nil).to.equal(true)
		end)

		it("keeps its floors under the fastest honest play measured (issue 2949)", function()
			expect(WashTimingRules.STEP_FLOOR <= 1).to.equal(true)
			expect(WashTimingRules.SCRUB_FLOOR <= 0.5).to.equal(true)
			-- under the client's own gap, so a client never sends faster than the server allows
			expect(WashTimingRules.STROKE_GAP < SpaRules.MIN_STROKE_GAP).to.equal(true)
		end)

		it("calls a scrub rushed only well under the fastest hand scrub after the tub", function()
			expect(WashTimingRules.scrubRushed(100, 100)).to.equal(true)
			expect(WashTimingRules.scrubRushed(100, 100.4)).to.equal(true)
			expect(WashTimingRules.scrubRushed(100, 100.5)).to.equal(false)
			expect(WashTimingRules.scrubRushed(100, 101)).to.equal(false)
			expect(WashTimingRules.scrubRushed(nil, 100)).to.equal(false)
		end)

		it("measures the brushing as a whole, so one bunched pair is fine", function()
			-- 3 strokes all at once: rushed
			expect(WashTimingRules.brushRushed(10, 10, 3)).to.equal(true)
			-- 8 strokes at 0.2 s gaps with the last two arriving together (6 gaps' time over 7 gaps): not rushed
			expect(WashTimingRules.brushRushed(10, 10 + 0.2 * 6, 8)).to.equal(false)
			expect(WashTimingRules.brushRushed(10, 10 + 0.3, 3)).to.equal(false)
			expect(WashTimingRules.brushRushed(10, 10.29, 3)).to.equal(true)
			expect(WashTimingRules.brushRushed(nil, 10, 3)).to.equal(false)
			expect(WashTimingRules.brushRushed(10, 10, 1)).to.equal(false)
		end)

		it("pays a rushed or too fast wash as a slow one", function()
			expect(WashTimingRules.graded(60, 4, true)).to.equal(0)
			expect(WashTimingRules.graded(3.9, 4, false)).to.equal(0)
			expect(WashTimingRules.graded(0 / 0, 4, false)).to.equal(0)
			local earned = FiveStarRules.earned(WashTimingRules.graded(1, 4, false), 4, 1)
			expect(earned[2]).to.equal(false)
			expect(earned[3]).to.equal(false)
			expect(earned[5]).to.equal(false)
			expect(HeartRules.grade(WashTimingRules.graded(1, 4, false), 4)).to.equal(1)
		end)

		it("never takes a star from a fast honest wash", function()
			-- 1.5 s a step is under the old 2 s floor but over the measured floor: every speed star
			local seconds = WashTimingRules.graded(6, 4, false)
			expect(seconds).to.equal(HeartRules.MIN_STEP_SECONDS * 4)
			local earned = FiveStarRules.earned(seconds, 4, 1)
			expect(FiveStarRules.score(earned)).to.equal(5)
			expect(HeartRules.grade(seconds, 4)).to.equal(3)
			-- a slower wash keeps its own seconds
			expect(WashTimingRules.graded(40, 4, false)).to.equal(40)
		end)

		it("clears its marks when a cat starts over", function()
			local cat = SpaRules.newCat(1, 0)
			cat.firstStrokeAt = 5
			cat.rushed = true
			SpaRules.restart(cat)
			expect(cat.firstStrokeAt).to.equal(nil)
			expect(cat.rushed).to.equal(nil)
		end)
	end)
end
