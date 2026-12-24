--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any

	local BASE = GuideRules.VARIETY_BASE

	local function on(_: string): boolean
		return true
	end
	local function before(flag: string): boolean
		return flag ~= GuideRules.GONE_FLAG
	end
	local function place(): number
		for index, which in GuideRules.VARIETY do
			if which.id == GuideRules.GONE_STEP then
				return index
			end
		end
		error("no Top Players board goal")
	end

	describe("boardsGoalGone (issue 4185)", function()
		it("keeps the goal with the switch off", function()
			local at = BASE + place()
			local goal = GuideRules.stepNow(at, before)
			expect(goal.text).to.equal("Visit the Top Players board")
			expect(GuideRules.available(goal, before)).to.equal(true)
			local guide = { at = at, count = 0 }
			expect(GuideRules.ready(guide, {}, before)).to.equal(false)
			expect(guide.at).to.equal(at)
		end)

		it("moves a save on the goal to the next one, with no pay", function()
			local at = BASE + place()
			expect(GuideRules.available(GuideRules.stepNow(at, on), on)).to.equal(false)
			-- goals wait for Claim (guideClaim): the check passes the goal
			local guide = { at = at, count = 0 }
			expect(GuideRules.ready(guide, {}, on)).to.equal(false)
			expect(guide.at).to.equal(at + 1)
			expect(GuideRules.stepNow(guide.at, on).id).never.to.equal(GuideRules.GONE_STEP)
			-- and with goals that pay by themselves
			local settled = { at = at, count = 0 }
			expect(#GuideRules.settle(settled, {}, on)).to.equal(0)
			expect(settled.at).to.equal(at + 1)
			-- a save that had visited the board gets no pay for it either
			local visited = { at = at, count = 0 }
			expect(GuideRules.claim(visited, { visitBoards = true }, on)).to.equal(nil)
			expect(visited.at).to.equal(at + 1)
		end)

		it("is never shown to a save that comes to it", function()
			local at = BASE + place() - 1
			local guide = { at = at, count = 0 }
			local earlier = GuideRules.stepNow(at, on)
			local state = { [earlier.id] = true }
			local paid = GuideRules.claim(guide, state, on)
			expect(paid.id).to.equal(earlier.id)
			expect(GuideRules.ready(guide, {}, on)).to.equal(false)
			expect(guide.at).to.equal(BASE + place() + 1)
		end)

		it("removes no other goal", function()
			for index, which in GuideRules.VARIETY do
				if which.id ~= GuideRules.GONE_STEP then
					local now = GuideRules.stepNow(BASE + index, on)
					expect(GuideRules.available(now, on)).to.equal(
						GuideRules.available(GuideRules.stepNow(BASE + index, before), before)
					)
				end
			end
		end)
	end)
end
