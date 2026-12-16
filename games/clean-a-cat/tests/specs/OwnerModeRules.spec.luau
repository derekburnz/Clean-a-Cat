--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerModeRules = require(Shared:WaitForChild("OwnerModeRules"))

return function()
	describe("OwnerModeRules (issues 3385 and 3386)", function()
		it("has both switches, off by default", function()
			for _, flag in { OwnerModeRules.MODE_FLAG, OwnerModeRules.SPECTATE_FLAG } do
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
				expect(table.find(LiveFlags.KEYS, flag) ~= nil).to.equal(true)
			end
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
