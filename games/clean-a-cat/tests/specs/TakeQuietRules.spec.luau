--!strict
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local GuideRules = require(ReplicatedStorage.Shared.GuideRules)
	local TakeQuietRules = require(ReplicatedStorage.Shared.TakeQuietRules)

	local function on(_flag: string): boolean
		return true
	end
	local function off(flag: string): boolean
		return flag ~= TakeQuietRules.FLAG
	end

	describe("TakeQuietRules (takeQuiet)", function()
		it("repeats on every list's first goal", function()
			expect(TakeQuietRules.repeats(1, on)).to.equal(true)
			expect(TakeQuietRules.repeats(GuideRules.PATH_BASE + 1, on)).to.equal(true)
			expect(TakeQuietRules.repeats(GuideRules.VARIETY_BASE + 1, on)).to.equal(true)
		end)

		it("stops repeating past the first goal, at goal 8 and past the list", function()
			expect(TakeQuietRules.repeats(GuideRules.PATH_BASE + 2, on)).to.equal(false)
			expect(TakeQuietRules.repeats(GuideRules.VARIETY_BASE + 8, on)).to.equal(false)
			expect(TakeQuietRules.repeats(GuideRules.VARIETY_BASE + 500, on)).to.equal(false)
		end)

		it("repeats as before with the switch off or no guide place", function()
			expect(TakeQuietRules.repeats(GuideRules.VARIETY_BASE + 8, off)).to.equal(true)
			expect(TakeQuietRules.repeats(nil, on)).to.equal(true)
			expect(TakeQuietRules.repeats(0 / 0, on)).to.equal(true)
		end)
	end)
end
