--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local MudGoalRules = require(Shared:WaitForChild("MudGoalRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any

	describe("MudGoalRules (mudSure, issue 4009)", function()
		it("counts every cat that looks muddy, level 2 and up", function()
			expect(MudGoalRules.counts(1, 0, true)).to.equal(0)
			expect(MudGoalRules.counts(2, 0, true)).to.equal(1)
			expect(MudGoalRules.counts(3, 1, true)).to.equal(1)
			expect(MudGoalRules.counts(4, 1, true)).to.equal(1)
			expect(MudGoalRules.counts(nil, 0, true)).to.equal(0)
		end)

		it("keeps the usual count with the switch off", function()
			expect(MudGoalRules.counts(2, 0, false)).to.equal(0)
			expect(MudGoalRules.counts(3, 1, false)).to.equal(1)
		end)

		it("picks the muddiest waiting cat, the front one on a tie", function()
			expect(MudGoalRules.pick({ 1, 2, 3, 3 })).to.equal(3)
			expect(MudGoalRules.pick({ 2, 1, 2 })).to.equal(1)
			expect(MudGoalRules.pick({ 1, 1 })).to.equal(nil)
			expect(MudGoalRules.pick({})).to.equal(nil)
		end)

		it("two level 2 washes finish the goal Wash 2 muddy cats", function()
			local function isOn(flag: string): boolean
				return flag ~= GuideRules.LEVELS_FLAG
					and flag ~= GuideRules.END_FLAG
					and flag ~= "shampooEarly"
					and flag ~= GuideRules.GONE.dirty1 -- (issue 4291) takes the goal off
			end
			local at = GuideRules.VARIETY_BASE
				+ (function(): number
					for index, which in GuideRules.VARIETY do
						if which.id == GuideRules.DIRTY_STEP then
							return index
						end
					end
					return 0
				end)()
			local guide = { at = at, count = 0 }
			expect(GuideRules.stepNow(at, isOn).goal).to.equal(2)
			for _ = 1, 2 do
				expect(GuideRules.ready(guide, {}, isOn)).to.equal(false)
				GuideRules.count(guide, { dirty = MudGoalRules.counts(2, 0, true) }, isOn)
			end
			expect(guide.count).to.equal(2)
			expect(GuideRules.ready(guide, {}, isOn)).to.equal(true)
		end)
	end)
end
