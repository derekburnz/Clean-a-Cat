--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any

	local BASE = GuideRules.VARIETY_BASE
	local WORDS = {
		visitBoards = "Visit the Top Players board",
		visitBoard = "Visit the What's new board",
		fuse1 = "Fuse three pets",
		special1 = "Wash a special visitor's cat",
		dirty1 = "Wash 2 muddy cats",
	}

	local function on(flag: string): boolean
		return flag ~= "shampooEarly" -- (issue 4293) its other order is in ShampooEarly.spec
	end
	local function place(id: string): number
		for index, which in GuideRules.VARIETY do
			if which.id == id then
				return index
			end
		end
		error(`no goal {id}`)
	end

	describe("goals taken off the track (issues 4185, 4280, 4291)", function()
		it("has one switch for each of the five goals", function()
			expect(GuideRules.GONE.visitBoards).to.equal("boardsGoalGone")
			expect(GuideRules.GONE.visitBoard).to.equal("newsGoalGone")
			expect(GuideRules.GONE.fuse1).to.equal("fuseGoalGone")
			expect(GuideRules.GONE.special1).to.equal("visitorGoalGone")
			expect(GuideRules.GONE.dirty1).to.equal("muddyGoalGone")
			local count = 0
			for _ in GuideRules.GONE do
				count += 1
			end
			expect(count).to.equal(5)
		end)

		for id, flag in GuideRules.GONE do
			-- every switch on but the five that remove a goal
			local function before(name: string): boolean
				for _, other in GuideRules.GONE do
					if other == name then
						return false
					end
				end
				return on(name)
			end
			-- only this goal's switch of the five
			local function only(name: string): boolean
				for _, other in GuideRules.GONE do
					if other == name then
						return name == flag
					end
				end
				return on(name)
			end

			it(`{flag}: keeps the goal with the switch off`, function()
				local at = BASE + place(id)
				local goal = GuideRules.stepNow(at, before)
				expect(goal.text).to.equal(WORDS[id])
				expect(GuideRules.available(goal, before)).to.equal(true)
				local guide = { at = at, count = 0 }
				expect(GuideRules.ready(guide, {}, before)).to.equal(false)
				expect(guide.at).to.equal(at)
			end)

			it(`{flag}: moves a save on the goal to the next one, with no pay`, function()
				local at = BASE + place(id)
				expect(GuideRules.available(GuideRules.stepNow(at, only), only)).to.equal(false)
				-- goals wait for Claim (guideClaim): the check passes the goal
				local guide = { at = at, count = 0 }
				expect(GuideRules.ready(guide, {}, only)).to.equal(false)
				expect(guide.at).to.equal(at + 1)
				expect(GuideRules.stepNow(guide.at, only).id).never.to.equal(id)
				-- and with goals that pay by themselves
				local settled = { at = at, count = 0 }
				expect(#GuideRules.settle(settled, {}, only)).to.equal(0)
				expect(settled.at).to.equal(at + 1)
				-- a save that had already done it gets no pay for it either
				local did = { at = at, count = 0 }
				expect(GuideRules.claim(did, { [id] = true }, only)).to.equal(nil)
				expect(did.at).to.equal(at + 1)
			end)

			it(`{flag}: is never shown to a save that comes to it`, function()
				local at = BASE + place(id) - 1
				local earlier = GuideRules.stepNow(at, only)
				local guide = { at = at, count = if earlier.counts then earlier.goal else 0 }
				local paid = GuideRules.claim(guide, { [earlier.id] = true }, only)
				expect(paid.id).to.equal(earlier.id)
				expect(GuideRules.ready(guide, {}, only)).to.equal(false)
				expect(guide.at).to.equal(BASE + place(id) + 1)
			end)

			it(`{flag}: removes no other goal`, function()
				for index, which in GuideRules.VARIETY do
					if which.id ~= id then
						expect(GuideRules.available(GuideRules.stepNow(BASE + index, only), only)).to.equal(
							GuideRules.available(GuideRules.stepNow(BASE + index, before), before)
						)
					end
				end
			end)
		end

		it("counts only the goals left for the card (issue 4291)", function()
			local function none(_: string): boolean
				return false
			end
			local list = GuideRules.VARIETY
			local at, total = GuideRules.counted(list, place("crates3"), none)
			expect(at).to.equal(place("crates3"))
			expect(total).to.equal(#list)
			-- the visitor and the muddy goal come before it, the other three after
			at, total = GuideRules.counted(list, place("crates3"), on)
			expect(at).to.equal(place("crates3") - 2)
			expect(total).to.equal(#list - 5)
			at, total = GuideRules.counted(list, #list, on)
			expect(at).to.equal(total)
		end)

		it("with all five on a save still walks to the end of the list", function()
			local guide = { at = BASE + place("visitBoards"), count = 0 }
			GuideRules.ready(guide, {}, on)
			expect(GuideRules.GONE[GuideRules.stepNow(guide.at, on).id]).to.equal(nil)
		end)
	end)
end
