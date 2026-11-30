--!strict
-- Issue 1239 (switch oddsLook): the "good" crate reads as the Cute crate; the kind stays "good".
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateRules = require(Shared:WaitForChild("CrateRules")) :: any
	local CheckinRules = require(Shared:WaitForChild("CheckinRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("Cute crate (issue 1239)", function()
		it("names the good crate by the switch", function()
			expect(CrateRules.goodName(function()
				return false
			end)).to.equal("Good crate")
			expect(CrateRules.goodName(function(name: string): boolean
				return name == "oddsLook"
			end)).to.equal("Cute crate")
		end)

		it("keeps the kind good for the save, the remotes and the odds", function()
			expect(table.find(CrateRules.KINDS, "good") ~= nil).to.equal(true)
			expect(CheckinRules.REWARDS[2].crate).to.equal("good")
		end)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CrateRules.LOOK_FLAG]).to.equal(true)
		end)
	end)
end
