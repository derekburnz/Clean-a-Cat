--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local OpeningTipRules = require(Shared:WaitForChild("OpeningTipRules"))

return function()
	local function switches(on: { [string]: boolean }): (string) -> boolean
		return function(flag: string): boolean
			return on[flag] == true
		end
	end

	describe("OpeningTipRules", function()
		it("names the same switch as CarryRules", function()
			expect(OpeningTipRules.NO_PILL_FLAG).to.equal(CarryRules.NO_PILL_FLAG)
		end)

		it("counts on from pick up to the tub with boxTip off (issue 2968)", function()
			local isOn = switches({ tubNoPill = true })
			local pick, wash = OpeningTipRules.pick(isOn), OpeningTipRules.wash(isOn)
			expect(pick.step).to.equal(1)
			expect(wash.step).to.equal(2)
			expect(wash.total).to.equal(pick.total)
			expect(wash.say).to.equal(OpeningTipRules.TUB_SAY)
		end)

		it("puts the tub tip last with boxTip on", function()
			local isOn = switches({ tubNoPill = true, boxTip = true })
			expect(OpeningTipRules.OPEN.step).to.equal(1)
			expect(OpeningTipRules.pick(isOn).step).to.equal(2)
			local wash = OpeningTipRules.wash(isOn)
			expect(wash.step).to.equal(3)
			expect(wash.total).to.equal(3)
			expect(wash.say).to.equal(OpeningTipRules.TUB_SAY)
		end)

		it("hides the box's tip only where its arrow meets it, with boxTipClear", function()
			local isOn = switches({ boxTip = true, boxWalkOpen = true, boxTipClear = true })
			expect(OpeningTipRules.open(isOn, true).hidden).to.equal(true)
			expect(OpeningTipRules.open(isOn, false).hidden).to.equal(false)
			expect(OpeningTipRules.open(isOn, true).say).to.equal(OpeningTipRules.WALK_SAY)
			local off = switches({ boxTip = true, boxWalkOpen = true })
			expect(OpeningTipRules.open(off, true).hidden).to.equal(false)
		end)

		it("hides Take him only while its arrow is on the screen, with takeTipClear", function()
			local isOn = switches({ boxTip = true, boxWalkOpen = true, takeTipClear = true })
			expect(OpeningTipRules.pick(isOn, true).hidden).to.equal(true)
			expect(OpeningTipRules.pick(isOn, false).hidden).to.equal(false)
			expect(OpeningTipRules.pick(isOn).hidden).to.equal(false)
			expect(OpeningTipRules.pick(isOn, true).step).to.equal(2)
			local off = switches({ boxTip = true, boxWalkOpen = true })
			expect(OpeningTipRules.pick(off, true).hidden).to.equal(false)
			-- the old "Pick him up" has no arrow, so it always shows
			local old = switches({ boxTip = true, takeTipClear = true })
			expect(OpeningTipRules.pick(old, true).hidden).never.to.equal(true)
		end)

		it("keeps the Wash him tips with tubNoPill off", function()
			expect(OpeningTipRules.wash(switches({})).say).to.equal("Wash him")
			expect(OpeningTipRules.wash(switches({})).step).to.equal(2)
			expect(OpeningTipRules.wash(switches({ boxTip = true })).step).to.equal(3)
		end)
	end)
end
