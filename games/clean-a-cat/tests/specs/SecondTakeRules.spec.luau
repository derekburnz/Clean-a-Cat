--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GuideRules = require(Shared:WaitForChild("GuideRules"))
	local JoinQuiet = require(Shared:WaitForChild("JoinQuiet"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local MetRules = require(Shared:WaitForChild("MetRules"))
	local Rules = require(Shared:WaitForChild("SecondTakeRules"))
	local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

	local ONE = { takeCat = true, tubCat = true }

	describe("SecondTakeRules (secondTake, issue 4725)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)

		it("comes after the first cat is in the tub and goes with the second one taken", function()
			expect(Rules.next(true, {})).to.equal(false)
			expect(Rules.next(true, { takeCat = true })).to.equal(false)
			expect(Rules.next(true, ONE)).to.equal(true)
			expect(Rules.next(true, { takeCat = true, tubCat = true, takeTwo = true })).to.equal(
				false
			)
			expect(Rules.next(true, nil)).to.equal(false)
			expect(Rules.next(false, ONE)).to.equal(false)
		end)

		it("uses steps the save can keep", function()
			expect(MetRules.clean(Rules.TASK)).to.equal(Rules.TASK)
			expect(ShowHowRules.TASK_SAY[Rules.FIRST] ~= nil).to.equal(true)
			expect(ShowHowRules.TASK_SAY[Rules.TUB] ~= nil).to.equal(true)
		end)

		it("shows when the quest wants a cat or cannot be done yet", function()
			expect(Rules.due("shampoo1", false, true, false)).to.equal(true)
			expect(Rules.due("hireJo", false, false, true)).to.equal(true)
			expect(Rules.due("playGift", false, false, true)).to.equal(true)
		end)

		it("stays away while the quest can be done without a cat, or waits for Claim", function()
			expect(Rules.due("playGift", false, false, false)).to.equal(false)
			expect(Rules.due("hireJo", false, false, false)).to.equal(false)
			expect(Rules.due("shampoo1", true, true, false)).to.equal(false)
		end)

		it("never comes to an older save, whose quests are past these", function()
			local met: { [string]: boolean } = {}
			JoinQuiet.fillMet(met)
			expect(Rules.next(true, met)).to.equal(true) -- on paper its next cat could be its second
			for _, id in { "secondTub", "wash20", GuideRules.MORE_ID } do
				expect(Rules.due(id, false, true, false)).to.equal(false)
			end
			expect(Rules.due(nil, false, true, true)).to.equal(false)
		end)

		it("names the first five quests a new player has", function()
			local function on(flag: string): boolean
				return flag ~= GuideRules.SMALL_FLAG
			end
			local base = GuideRules.VARIETY_BASE
			for place = 1, 6 do
				local step = GuideRules.stepNow(base + place, on)
				expect(Rules.early(if step then step.id else nil)).to.equal(place <= 5)
			end
		end)
	end)
end
