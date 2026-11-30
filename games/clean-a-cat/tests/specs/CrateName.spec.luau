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

		it(
			"names the check in card's and the leave line's good crate by the switch, plus on or off",
			function()
				local LeaveLineRules = require(Shared:WaitForChild("LeaveLineRules")) :: any
				local function cute(name: string): boolean
					return name == "oddsLook"
				end
				local function plain(_name: string): boolean
					return false
				end
				for _, plus in { false, true } do
					local good = CheckinRules.rewards(plus)[2]
					expect(good.crate).to.equal("good")
					expect(CheckinRules.textFor(good, 1, cute)).to.equal("Cute crate")
					expect(CheckinRules.textFor(good, 1, plain)).to.equal("Good crate")
					local leave = {
						checkin = true,
						days = 1,
						plus = plus,
						week = 1,
						helpers = false,
						jar = false,
					}
					expect(LeaveLineRules.bottom(leave, cute)).to.equal(
						"Come back tomorrow for day 2: Cute crate!"
					)
					expect(LeaveLineRules.bottom(leave, plain)).to.equal(
						"Come back tomorrow for day 2: Good crate!"
					)
				end
			end
		)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CrateRules.LOOK_FLAG]).to.equal(true)
		end)
	end)
end
