--!nocheck
-- crateNow (issue 4617): the old purple crate picture is drawn nowhere while the switch is on.
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local function only(...: string): (string) -> boolean
		local on = { ... }
		return function(flag: string): boolean
			return table.find(on, flag) ~= nil
		end
	end

	describe("CrateRules.drawn", function()
		it("draws the Bubble Crate for the plain one, only with the switch", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CrateRules.NOW_FLAG]).to.equal(true)
			local all = only("crateNow", "cratePics", "crateTypes")
			expect(CrateRules.drawn("Crate", all)).to.equal("CrateBubble")
			expect(CrateRules.drawn("Crate", only("cratePics", "crateTypes"))).to.equal("Crate")
			expect(CrateRules.drawn("CrateRoyal", all)).to.equal("CrateRoyal")
			expect(CrateRules.drawn("Gift", all)).to.equal("Gift")
		end)
	end)
end
