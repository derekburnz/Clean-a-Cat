--!strict
return function()
	local GuideRules = require(game:GetService("ReplicatedStorage").Shared.GuideRules)

	local function allOn(_flag: string): boolean
		return true
	end

	local function owned(): GuideRules.Owned
		return {
			workers = {},
			tools = {},
			stations = {},
			builds = {},
			pets = {},
			indexClaims = {},
		}
	end

	local function ids(done: { GuideRules.Step }): string
		local out = {}
		for _, step in done do
			table.insert(out, step.id)
		end
		return table.concat(out, ",")
	end

	describe("GuideRules (guideQuest, issue 1581)", function()
		it("has Design's eighteen steps, paying 2,005 coins in all", function()
			expect(#GuideRules.STEPS).to.equal(18)
			local coins = 0
			local seen: { [string]: boolean } = {}
			for _, step in GuideRules.STEPS do
				coins += step.coins
				expect(seen[step.id]).to.equal(nil)
				seen[step.id] = true
				expect(step.goal >= 1).to.equal(true)
			end
			expect(coins).to.equal(2005)
			expect(GuideRules.STEPS[1].id).to.equal("wash3")
			expect(GuideRules.STEPS[18].id).to.equal("garden")
		end)

		it("starts a new save on Wash 3 cats at 0, even with cats washed before", function()
			local guide = GuideRules.new()
			local done = GuideRules.settle(guide, GuideRules.state(owned()), allOn, true)
			expect(#done).to.equal(0)
			expect(guide.at).to.equal(1)
			expect(guide.count).to.equal(0)
		end)

		it("counts hand washes, pays the step once and starts the next", function()
			local guide = GuideRules.new()
			local state = GuideRules.state(owned())
			GuideRules.settle(guide, state, allOn, true)
			for _ = 1, 2 do
				expect(GuideRules.count(guide, { wash = 1, any = 1 }, allOn)).to.equal(true)
				expect(#GuideRules.settle(guide, state, allOn)).to.equal(0)
			end
			expect(guide.count).to.equal(2)
			GuideRules.count(guide, { wash = 1, any = 1 }, allOn)
			expect(ids(GuideRules.settle(guide, state, allOn))).to.equal("wash3")
			expect(guide.at).to.equal(2)
			expect(guide.count).to.equal(0)
			expect(#GuideRules.settle(guide, state, allOn)).to.equal(0)
		end)

		it("does not count a helper's wash for a hand wash step", function()
			local guide = GuideRules.new()
			expect(GuideRules.count(guide, { any = 1 }, allOn)).to.equal(false)
			expect(guide.count).to.equal(0)
		end)

		it("pays a state step when it comes true while it is the current one", function()
			local guide = { at = 2, count = 0 }
			local save = owned()
			expect(#GuideRules.settle(guide, GuideRules.state(save), allOn)).to.equal(0)
			save.workers.Jo = { level = 1 }
			expect(ids(GuideRules.settle(guide, GuideRules.state(save), allOn))).to.equal("hireJo")
			expect(guide.at).to.equal(3)
		end)

		it(
			"skips, with no pay, the state steps an old save already did when their turn comes",
			function()
				local save = owned()
				save.workers.Jo = { level = 3 }
				save.tools.BubbleSoap = true
				save.stations.SecondTub = true
				local guide = { at = 1, count = 3 } -- Wash 3 cats just reached
				local done = GuideRules.settle(guide, GuideRules.state(save), allOn)
				expect(ids(done)).to.equal("wash3")
				expect(GuideRules.stepAt(guide.at) and (GuideRules.stepAt(guide.at) :: any).id).to.equal(
					"wash10"
				)
			end
		)

		it("skips a step whose switch is off and never comes back to it", function()
			local function noWorkers(flag: string): boolean
				return flag ~= "workers"
			end
			local guide = { at = 1, count = 3 }
			local done = GuideRules.settle(guide, GuideRules.state(owned()), noWorkers)
			expect(ids(done)).to.equal("wash3")
			expect((GuideRules.stepAt(guide.at) :: any).id).to.equal("sponge2")
			-- and a current step whose switch goes off is passed too
			local held = { at = 2, count = 0 }
			GuideRules.settle(held, GuideRules.state(owned()), noWorkers)
			expect(held.at).to.equal(3)
		end)

		it("reads the state steps from the save", function()
			local save = owned()
			local state = GuideRules.state(save)
			for _, value in state do
				expect(value).to.equal(false)
			end
			save.pets = { { star = 1, slot = "player" } }
			state = GuideRules.state(save)
			expect(state.crate1).to.equal(true)
			expect(state.petJo).to.equal(false)
			expect(state.fuse1).to.equal(false)
			save.pets = { { star = 2, slot = "Jo1" } }
			state = GuideRules.state(save)
			expect(state.petJo).to.equal(true)
			expect(state.fuse1).to.equal(true)
			save.builds.station = { item = "ThirdTub" }
			save.readyBuilds = { FourthTub = 5 }
			save.stations.Garden = true
			save.indexClaims["Common.half"] = true
			save.workers.Jo = { level = 2 }
			save.workers.Sam = { level = 1 }
			state = GuideRules.state(save)
			expect(state.thirdTub).to.equal(true)
			expect(state.fourthTub).to.equal(true)
			expect(state.garden).to.equal(true)
			expect(state.secondTub).to.equal(false)
			expect(state.indexClaim).to.equal(true)
			expect(state.joLevel2).to.equal(true)
			expect(state.hireSam).to.equal(true)
		end)

		it("goes on with Wash N cats for ever: 100, then 50 more each time, 500 at most", function()
			local n = #GuideRules.STEPS
			local first = GuideRules.stepAt(n + 1) :: GuideRules.Step
			expect(first.id).to.equal("washMore")
			expect(first.goal).to.equal(100)
			expect(first.coins).to.equal(200)
			expect(first.text).to.equal("Wash 100 cats")
			expect((GuideRules.stepAt(n + 2) :: GuideRules.Step).goal).to.equal(150)
			expect((GuideRules.stepAt(n + 9) :: GuideRules.Step).goal).to.equal(500)
			expect((GuideRules.stepAt(n + 40) :: GuideRules.Step).goal).to.equal(500)
			local guide = { at = n + 1, count = 99 }
			GuideRules.count(guide, { any = 1 }, allOn)
			expect(ids(GuideRules.settle(guide, {}, allOn))).to.equal("washMore")
			expect(guide.at).to.equal(n + 2)
			expect(guide.count).to.equal(0)
		end)

		it("counts a helper's wash for Wash 50 cats, and never past the goal", function()
			local guide = { at = 16, count = 49 }
			expect(GuideRules.count(guide, { any = 5 }, allOn)).to.equal(true)
			expect(guide.count).to.equal(50)
		end)

		it("makes a damaged guide safe", function()
			expect(GuideRules.clean(nil).at).to.equal(1)
			expect(GuideRules.clean({ at = 0 / 0, count = 2 }).at).to.equal(1)
			expect(GuideRules.clean({ at = 2.5, count = 2 }).at).to.equal(1)
			expect(GuideRules.clean({ at = 4, count = -3 }).count).to.equal(0)
			expect(GuideRules.clean({ at = 4, count = 2 }).count).to.equal(2)
			expect(GuideRules.stepAt("x")).to.equal(nil)
			expect(GuideRules.stepAt(0)).to.equal(nil)
		end)

		it("words one notice for what finished", function()
			expect(GuideRules.noticeText({})).to.equal(nil)
			expect(GuideRules.noticeText({ GuideRules.STEPS[2] })).to.equal(
				"Guide: Hire Jo done! +25 coins"
			)
			expect(GuideRules.noticeText({ GuideRules.STEPS[1], GuideRules.STEPS[2] })).to.equal(
				"Guide: 2 steps done! +45 coins"
			)
		end)
	end)
end
