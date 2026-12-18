--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellWaitRules = require(Shared:WaitForChild("BellWaitRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("BellWaitRules", function()
		it("is off by default (issue 3507)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[BellWaitRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, BellWaitRules.FLAG) ~= nil).to.equal(true)
		end)

		it("holds the bells while the recap is open or on its way, but not for ever", function()
			expect(BellWaitRules.waits(true, false, 0, true)).to.equal(true)
			expect(BellWaitRules.waits(false, true, 0, true)).to.equal(true)
			expect(BellWaitRules.waits(false, false, 0, true)).to.equal(false)
			expect(BellWaitRules.waits(true, true, BellWaitRules.WAIT_MAX, true)).to.equal(false)
		end)

		it("never holds with the switch off", function()
			expect(BellWaitRules.waits(true, true, 0, false)).to.equal(false)
		end)

		it("shows held bells at once and keeps the usual count otherwise", function()
			expect(BellWaitRules.shows(1, 2, true)).to.equal(true)
			expect(BellWaitRules.shows(1, 2, false)).to.equal(false)
			expect(BellWaitRules.shows(2, 2, false)).to.equal(true)
			expect(BellWaitRules.shows(0, 2, true)).to.equal(false)
		end)
	end)
end
