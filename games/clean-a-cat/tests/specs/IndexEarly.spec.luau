--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CatRules = require(Shared:WaitForChild("CatRules")) :: any
	local GoalFunnelRules = require(Shared:WaitForChild("GoalFunnelRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules")) :: any
	local IndexMilestones = require(Shared:WaitForChild("IndexMilestones")) :: any

	local THIRTY = CatRules.rosterFor(true) -- Common 9, Uncommon 7, Rare 6, Epic 5, Legendary 3
	local BASE = GuideRules.VARIETY_BASE

	local function on(flag: string): boolean
		return flag ~= "shampooEarly" and flag ~= "questTen" -- (issue 4293) its other order is in ShampooEarly.spec
	end
	local function before(flag: string): boolean
		return flag ~= GuideRules.EARLY_FLAG and on(flag)
	end
	local function place(id: string): number
		for index, which in GuideRules.VARIETY do
			if which.id == id then
				return index
			end
		end
		error(`no goal {id}`)
	end
	local function washed(cats: { string }): { [string]: any }
		local index = {}
		for _, cat in cats do
			index[cat] = { washed = true }
		end
		return index
	end
	local function keys(list: { { key: string } }): { [string]: any }
		local out = {}
		for _, milestone in list do
			out[milestone.key] = milestone
		end
		return out
	end

	describe("indexEarly (issue 4182): easy first Index rewards", function()
		it("adds two first steps only with the switch on", function()
			expect(#IndexMilestones.list(THIRTY, false, false)).to.equal(14)
			local list = IndexMilestones.list(THIRTY, false, true)
			expect(#list).to.equal(16)
			local all = keys(list)
			expect(all["Index.start"].need).to.equal(1)
			expect(all["Index.start"].reward.coins).to.equal(50)
			expect(all["Common.start"].need).to.equal(3)
			expect(all["Common.start"].reward.coins).to.equal(100)
			-- each comes first in its group, so the Index shows it as the next reward
			expect(list[1].key).to.equal("Common.start")
			local firstWhole: string? = nil
			for _, milestone in list do
				if milestone.group == IndexMilestones.WHOLE then
					firstWhole = milestone.key
					break
				end
			end
			expect(firstWhole).to.equal("Index.start")
			-- the steps that were there keep their numbers
			expect(all["Common.half"].need).to.equal(5)
			expect(all["Index.third"].need).to.equal(10)
		end)

		it("has a reward ready after one washed cat, whatever its rarity", function()
			for _, rarity in CatRules.RARITIES do
				local index = washed({ THIRTY[rarity][1] })
				expect(IndexMilestones.claimable(index, {}, THIRTY, "Index.start", false, true)).never.to.equal(
					nil
				)
			end
			expect(IndexMilestones.claimable({}, {}, THIRTY, "Index.start", false, true)).to.equal(
				nil
			)
		end)

		it("pays each first step once", function()
			local common = THIRTY.Common
			local index = washed({ common[1], common[2] })
			local claims: { [string]: boolean } = {}
			expect(IndexMilestones.claim(index, claims, THIRTY, "Common.start", false, true)).to.equal(
				nil
			)
			index = washed({ common[1], common[2], common[3] })
			local reward = IndexMilestones.claim(index, claims, THIRTY, "Common.start", false, true)
			expect(reward.coins).to.equal(100)
			expect(claims["Common.start"]).to.equal(true)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Common.start", false, true)).to.equal(
				nil
			)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Index.start", false, true).coins).to.equal(
				50
			)
		end)

		it("keeps a claim of a first step in the save with the switch off", function()
			expect(IndexMilestones.isKey("Index.start")).to.equal(true)
			expect(IndexMilestones.isKey("Common.start")).to.equal(true)
			local kept = IndexMilestones.clean({ ["Index.start"] = true, ["Common.start"] = true })
			expect(kept["Index.start"]).to.equal(true)
			expect(kept["Common.start"]).to.equal(true)
		end)
	end)

	describe("indexEarly (issue 4182): the Index goal comes early", function()
		it(
			"trades places with Find your gift on the variety list, and nothing else moves",
			function()
				local early, late = place("findGift"), place("indexClaim")
				expect(early).to.equal(7)
				expect(late > early + 5).to.equal(true)
				expect(GuideRules.stepNow(BASE + early, before).id).to.equal("findGift")
				expect(GuideRules.stepNow(BASE + late, before).id).to.equal("indexClaim")
				expect(GuideRules.stepNow(BASE + early, on).id).to.equal("indexClaim")
				expect(GuideRules.stepNow(BASE + late, on).id).to.equal("findGift")
				-- right after the check in gift
				expect(GuideRules.stepNow(BASE + early - 1, on).id).to.equal("checkin")
				for index = 1, #GuideRules.VARIETY do
					if index ~= early and index ~= late then
						expect(GuideRules.stepNow(BASE + index, on).id).to.equal(
							GuideRules.stepNow(BASE + index, before).id
						)
					end
				end
			end
		)

		it("leaves the list without the gift hunt alone", function()
			for index = 1, #GuideRules.PATH do
				expect(GuideRules.stepNow(GuideRules.PATH_BASE + index, on).id).to.equal(
					GuideRules.stepNow(GuideRules.PATH_BASE + index, before).id
				)
			end
		end)

		it("is done by a claim, with the first reward", function()
			local at = BASE + place("findGift")
			local guide = { at = at, count = 0 }
			expect(GuideRules.ready(guide, {}, on)).to.equal(false)
			-- finding the gift does not finish the Index goal
			expect(GuideRules.ready(guide, { findGift = true }, on)).to.equal(false)
			expect(GuideRules.ready(guide, { indexClaim = true }, on)).to.equal(true)
			expect(GuideRules.claim(guide, { indexClaim = true }, on).id).to.equal("indexClaim")
			expect(guide.at).to.equal(at + 1)
		end)

		it("draws the goal card's line in the new place", function()
			local at = BASE + place("findGift")
			local line = GuideViewRules.line(
				at,
				0,
				false,
				false,
				true,
				true,
				true,
				true,
				true,
				true,
				true,
				true,
				true
			)
			expect(line.id).to.equal("indexClaim")
			expect(line.text).to.equal("Claim a Cat Index reward")
			expect(GuideViewRules.go("indexClaim", on).window).to.equal("CatIndex")
		end)

		it("keeps the goals funnel in place order", function()
			expect(GoalFunnelRules.placeOf("indexClaim", on, BASE)).to.equal("findGift")
			expect(GoalFunnelRules.placeOf("findGift", on, BASE)).to.equal("indexClaim")
			expect(GoalFunnelRules.placeOf("indexClaim", before, BASE)).to.equal("indexClaim")
			expect(GoalFunnelRules.placeOf("hireJo", on, BASE)).to.equal("hireJo")
			-- the list without the gift hunt trades nothing
			expect(GoalFunnelRules.placeOf("indexClaim", on, GuideRules.PATH_BASE)).to.equal(
				"indexClaim"
			)
			for index = 1, #GuideRules.VARIETY do
				local goal = GuideRules.stepNow(BASE + index, on)
				expect(GoalFunnelRules.STEPS[index + 1].goal).to.equal(
					GoalFunnelRules.placeOf(goal.id, on, BASE)
				)
			end
		end)
	end)
end
