--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateGoalRules = require(Shared:WaitForChild("CrateGoalRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules")) :: any

	local function reader(values: { [string]: any }): (string) -> any
		return function(name: string): any
			return values[name]
		end
	end
	local function on(flag: string): boolean
		return flag ~= "shampooEarly" -- (issue 4293) its other order is in ShampooEarly.spec
	end
	local function off(_: string): boolean
		return false
	end
	local function place(): number
		for index, which in GuideRules.VARIETY do
			if which.id == CrateGoalRules.STEP then
				return GuideRules.VARIETY_BASE + index
			end
		end
		error("no crate goal")
	end

	describe("CrateGoalRules (crateGoal, issue 4024)", function()
		it("with a crate held Go leads to the Pets window as before", function()
			expect(CrateGoalRules.stands("crates3", reader({ Crates_normal = 1 }), on)).to.equal(
				nil
			)
			expect(CrateGoalRules.stands("crates3", reader({ Crates_gift = 2 }), on)).to.equal(nil)
		end)

		it("with none held it leads to the free pet stand, then the Market", function()
			local free = CrateGoalRules.stands("crates3", reader({ Crates_normal = 0 }), on)
			expect(free[1]).to.equal("Gift")
			expect(free[2]).to.equal("Stall")
			local taken = CrateGoalRules.stands("crates3", reader({ GiftClaimed = true }), on)
			expect(#taken).to.equal(1)
			expect(taken[1]).to.equal("Stall")
		end)

		it("Open a crate follows the rule once the visitor goal is gone (issue 4280)", function()
			local function kept(flag: string): boolean
				return flag ~= CrateGoalRules.VISITOR_GONE_FLAG
			end
			expect(CrateGoalRules.stands("crate1", reader({}), kept)).to.equal(nil)
			expect(CrateGoalRules.stands("crate1", reader({}), on)[1]).to.equal("Gift")
			expect(CrateGoalRules.stands("crate1", reader({ Crates_normal = 1 }), on)).to.equal(nil)
		end)

		it("leaves other goals and the switch off alone", function()
			expect(CrateGoalRules.stands("petJo", reader({}), on)).to.equal(nil)
			expect(CrateGoalRules.stands(nil, reader({}), on)).to.equal(nil)
			expect(CrateGoalRules.stands("crates3", reader({}), off)).to.equal(nil)
		end)

		it("the goal is one crate with the switch on, three with it off", function()
			local function flags(flag: string): boolean
				return flag == "pets" or flag == CrateGoalRules.FLAG
			end
			local at = place()
			expect(GuideRules.stepNow(at, off).goal).to.equal(3)
			local one = GuideRules.stepNow(at, flags)
			expect(one.goal).to.equal(1)
			expect(one.id).to.equal("crates3")
			local guide = { at = at, count = 0 }
			GuideRules.count(guide, { crate = 1 }, flags)
			expect(GuideRules.ready(guide, {}, flags)).to.equal(true)
			-- a save already past one crate is done, not stuck
			expect(GuideRules.ready({ at = at, count = 2 }, {}, flags)).to.equal(true)
			local line = GuideViewRules.line(at, 0, nil, nil, nil, nil, nil, nil, nil, true)
			expect(line.text).to.equal("Open 1 crate")
			expect(line.progress).to.equal("0 / 1")
		end)
	end)
end
