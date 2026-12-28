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
		crates3 = "Open 1 crate",
	}

	local function on(flag: string): boolean
		return flag ~= "shampooEarly" and flag ~= "questTen" -- (issue 4293) its other order is in ShampooEarly.spec
	end
	local function place(id: string): number
		for index, which in GuideRules.VARIETY do
			if which.id == id then
				return index
			end
		end
		error(`no goal {id}`)
	end

	describe("goals taken off the track (issues 4185, 4280, 4291, 4592)", function()
		it("has one switch for each of the six goals", function()
			expect(GuideRules.GONE.visitBoards).to.equal("boardsGoalGone")
			expect(GuideRules.GONE.visitBoard).to.equal("newsGoalGone")
			expect(GuideRules.GONE.fuse1).to.equal("fuseGoalGone")
			expect(GuideRules.GONE.special1).to.equal("visitorGoalGone")
			expect(GuideRules.GONE.dirty1).to.equal("muddyGoalGone")
			expect(GuideRules.GONE.crates3).to.equal("crateGoalGone")
			local count = 0
			for _ in GuideRules.GONE do
				count += 1
			end
			expect(count).to.equal(6)
		end)

		for id, flag in GuideRules.GONE do
			-- every switch on but the six that remove a goal
			local function before(name: string): boolean
				for _, other in GuideRules.GONE do
					if other == name then
						return false
					end
				end
				return on(name)
			end
			-- only this goal's switch of the six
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
			local at, total = GuideRules.counted(list, place("indexClaim"), none)
			expect(at).to.equal(place("indexClaim"))
			expect(total).to.equal(#list)
			-- the visitor, the muddy and the crate goal come before it, the other three after
			at, total = GuideRules.counted(list, place("indexClaim"), on)
			expect(at).to.equal(place("indexClaim") - 3)
			expect(total).to.equal(#list - 6)
			at, total = GuideRules.counted(list, #list, on)
			expect(at).to.equal(total)
		end)

		it("with all six on a save still walks to the end of the list", function()
			local guide = { at = BASE + place("visitBoards"), count = 0 }
			GuideRules.ready(guide, {}, on)
			expect(GuideRules.GONE[GuideRules.stepNow(guide.at, on).id]).to.equal(nil)
		end)

		it("pays a crate goal finished before the switch went on, once (issue 4592)", function()
			local at = BASE + place("crates3")
			-- waiting for its Claim as the switch goes on
			local guide = { at = at, count = 1 }
			expect(GuideRules.ready(guide, {}, on)).to.equal(true)
			local paid = GuideRules.claim(guide, {}, on)
			expect(paid.id).to.equal("crates3")
			expect(paid.coins).to.equal(60)
			expect(guide.at > at).to.equal(true)
			expect(GuideRules.claim(guide, {}, on)).to.equal(nil)
			-- and with goals that pay by themselves
			local settled = { at = at, count = 1 }
			local done = GuideRules.settle(settled, {}, on)
			expect(#done).to.equal(1)
			expect(done[1].id).to.equal("crates3")
			expect(#GuideRules.settle(settled, {}, on)).to.equal(0)
			-- a crate opened after it went counts for nothing
			local fresh = { at = at, count = 0 }
			expect(GuideRules.count(fresh, { crate = 1 }, on)).to.equal(false)
			expect(GuideRules.ready(fresh, {}, on)).to.equal(false)
			expect(GuideRules.stepNow(fresh.at, on).id).never.to.equal("crates3")
		end)
	end)
end
