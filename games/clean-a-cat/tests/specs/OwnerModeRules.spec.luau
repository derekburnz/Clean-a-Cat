--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerModeRules = require(Shared:WaitForChild("OwnerModeRules"))

return function()
	describe("OwnerModeRules (issues 3385, 3386 and 4714)", function()
		it("has both switches, off by default", function()
			for _, flag in { OwnerModeRules.MODE_FLAG, OwnerModeRules.SPECTATE_FLAG } do
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
				expect(table.find(LiveFlags.KEYS, flag) ~= nil).to.equal(true)
			end
		end)

		it("has the play time switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[OwnerModeRules.TIME_FLAG]).to.equal(true)
		end)

		it("shows a play time as a clock", function()
			expect(OwnerModeRules.clock(0)).to.equal("0:00")
			expect(OwnerModeRules.clock(7.9)).to.equal("0:07")
			expect(OwnerModeRules.clock(754)).to.equal("12:34")
			expect(OwnerModeRules.clock(3599)).to.equal("59:59")
			expect(OwnerModeRules.clock(3754)).to.equal("1:02:34")
			for _, bad in { -5, 0 / 0 } do
				expect(OwnerModeRules.clock(bad)).to.equal("0:00")
			end
		end)

		it("says this visit and the total, and nothing before the answer is in", function()
			local function both(total: number?, visit: number?): string
				local a, b = OwnerModeRules.timeWords(total, visit)
				return `{a} | {b}`
			end
			expect(both(nil, nil)).to.equal("This visit ... | Total ...")
			expect(both(754, 60)).to.equal("This visit 1:00 | Total 12:34")
			expect(both(367500, 3754)).to.equal("This visit 1:02:34 | Total 102h 05m")
			expect(both(95, 95)).to.equal("This visit 1:35 | Total 1:35 (new)")
		end)

		it("reads only on and off as a mode", function()
			expect(OwnerModeRules.parseMode("on")).to.equal(true)
			expect(OwnerModeRules.parseMode("off")).to.equal(false)
			for _, bad in { "ON", "", 1, true, {}, "on " } do
				expect(OwnerModeRules.parseMode(bad)).to.equal(nil)
			end
		end)

		it("reads only a whole number above 0 as a target", function()
			expect(OwnerModeRules.parseTarget(12)).to.equal(12)
			for _, bad in { 0, -3, 1.5, math.huge, 0 / 0, "12", true, {} } do
				expect(OwnerModeRules.parseTarget(bad)).to.equal(nil)
			end
		end)

		it("keeps owner mode on unless it was saved off", function()
			expect(OwnerModeRules.stored(nil)).to.equal(true)
			expect(OwnerModeRules.stored({ on = true })).to.equal(true)
			expect(OwnerModeRules.stored({ on = false })).to.equal(false)
			expect(OwnerModeRules.stored("junk")).to.equal(true)
		end)

		it("never grants Lou", function()
			expect(OwnerModeRules.grants("Lou")).to.equal(false)
			expect(OwnerModeRules.grants("DoubleCoins")).to.equal(true)
		end)

		it("steps through the players and wraps", function()
			local ids = { 3, 5, 9 }
			expect(OwnerModeRules.step(ids, nil, 1)).to.equal(3)
			expect(OwnerModeRules.step(ids, nil, -1)).to.equal(9)
			expect(OwnerModeRules.step(ids, 5, 1)).to.equal(9)
			expect(OwnerModeRules.step(ids, 9, 1)).to.equal(3)
			expect(OwnerModeRules.step(ids, 3, -1)).to.equal(9)
			expect(OwnerModeRules.step(ids, 4, 1)).to.equal(3) -- left: start again
			expect(OwnerModeRules.step({}, 4, 1)).to.equal(nil)
		end)
	end)
end
