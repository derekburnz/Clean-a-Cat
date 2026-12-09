--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local LeaveLineRules = require(Shared:WaitForChild("LeaveLineRules"))

local function state(over: { [string]: any }): LeaveLineRules.State
	local s: { [string]: any } =
		{ checkin = false, ready = nil, days = 0 }
	for key, value in over do
		s[key] = value
	end
	return (s :: any) :: LeaveLineRules.State
end

return function()
	describe("LeaveLineRules", function()
		it("says nothing that is not true", function()
			expect(LeaveLineRules.bottom(state({}))).to.equal(nil)
			expect(LeaveLineRules.bottom(state({ checkin = true, days = 0 }))).to.equal(nil)
		end)

		it("has no tip jar line any more (issue 2311)", function()
			expect((LeaveLineRules :: any).top).to.equal(nil)
			expect((LeaveLineRules :: any).awayText).to.equal(nil)
		end)

		it("names tomorrow's check in gift, or the one waiting now", function()
			expect(LeaveLineRules.bottom(state({ checkin = true, days = 1 }))).to.equal(
				`Come back tomorrow for day 2: {CheckinRules.REWARDS[2].text}!`
			)
			expect(LeaveLineRules.bottom(state({ checkin = true, days = 7 }))).to.equal(
				`Come back tomorrow for day 1: {CheckinRules.REWARDS[1].text}!`
			)
			expect(LeaveLineRules.bottom(state({ checkin = true, ready = 3, days = 2 }))).to.equal(
				"Your check in gift is waiting in Gifts!"
			)
		end)

		it("never hurries or blames", function()
			local lines: { string? } = {
				LeaveLineRules.bottom(state({ checkin = true, days = 3 })),
				LeaveLineRules.bottom(state({ checkin = true, ready = 1, days = 0 })),
			}
			for index = 1, 2 do
				local text: string = lines[index] or ""
				local lower = string.lower(text)
				for _, word in
					{ "hurry", "miss", "lose", "only", "last chance", "don't leave", "sad" }
				do
					expect(string.find(lower, word, 1, true)).to.equal(nil)
				end
			end
		end)
		it("names the next of Design's rewards with checkinPlus on (issue 1286)", function()
			local line =
				LeaveLineRules.bottom(state({ checkin = true, days = 6, plus = true, week = 2 }))
			expect(line).to.equal("Come back tomorrow for day 7: Star crate + 2000 coins!")
			local old = LeaveLineRules.bottom(state({ checkin = true, days = 6 }))
			expect(old).to.equal(`Come back tomorrow for day 7: {CheckinRules.REWARDS[7].text}!`)
		end)
	end)

	describe("LeaveLineRules leave screen (issue 1569)", function()
		it("counts only what was added this visit", function()
			expect(LeaveLineRules.earned(100, 140)).to.equal(40)
			expect(LeaveLineRules.earned(140, 100)).to.equal(0)
			expect(LeaveLineRules.earned(0 / 0, 5)).to.equal(0)
		end)
		it("writes the visit's coins with commas, and nothing for none", function()
			expect(LeaveLineRules.visitText(820)).to.equal("+820")
			expect(LeaveLineRules.visitText(12345)).to.equal("+12,345")
			expect(LeaveLineRules.visitText(1000000)).to.equal("+1,000,000")
			expect(LeaveLineRules.visitText(0)).to.equal(nil)
		end)
	end)
end
