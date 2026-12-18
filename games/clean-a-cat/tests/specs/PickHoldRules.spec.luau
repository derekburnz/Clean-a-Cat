--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PickHoldRules = require(Shared:WaitForChild("PickHoldRules"))

return function()
	describe("PickHoldRules", function()
		it("is off by default (issue 3503)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PickHoldRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, PickHoldRules.FLAG) ~= nil).to.equal(true)
		end)

		it("keeps a face pick in the arms only with the switch on", function()
			expect(PickHoldRules.walksToTub(true, true, true)).to.equal(false)
			expect(PickHoldRules.walksToTub(true, true, false)).to.equal(true)
		end)

		it("still walks Next cat's fetch to the tub", function()
			expect(PickHoldRules.walksToTub(true, false, true)).to.equal(true)
			expect(PickHoldRules.walksToTub(true, false, false)).to.equal(true)
		end)

		it("never walks a cat the player took by hand", function()
			expect(PickHoldRules.walksToTub(false, false, true)).to.equal(false)
			expect(PickHoldRules.walksToTub(false, true, true)).to.equal(false)
		end)
	end)
end
