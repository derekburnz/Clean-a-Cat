--!strict
return function()
	local GuideRules = require(game:GetService("ReplicatedStorage").Shared.GuideRules)

	-- every switch on but guideSmall, goalPace, goalLevelWord and goalEnd, which have their own cases below, and
	-- shampooGoal and muddyGoalGone, whose cases are in ShampooGoalRules.spec and BoardsGoalGone.spec,
	-- and shampooEarly (ShampooEarly.spec)
	local function allOn(flag: string): boolean
		return flag ~= GuideRules.SMALL_FLAG
			and flag ~= GuideRules.PACE_FLAG
			and flag ~= GuideRules.WORD_FLAG
			and flag ~= GuideRules.END_FLAG
			and flag ~= GuideRules.SHAMPOO_FLAG
			and flag ~= GuideRules.GONE.dirty1
			and flag ~= "shampooEarly"
			and flag ~= GuideRules.TEN_FLAG -- QuestTen.spec
	end

	local function paced(flag: string): boolean
		return flag ~= GuideRules.SMALL_FLAG
			and flag ~= GuideRules.END_FLAG
			and flag ~= GuideRules.SHAMPOO_FLAG
			and flag ~= GuideRules.GONE.dirty1
			and flag ~= "shampooEarly"
			and flag ~= GuideRules.TEN_FLAG -- QuestTen.spec
	end

	local function allSmall(_flag: string): boolean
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
			-- (issue 2305) a tub goal is done once the tub is finished; started has its own key
			expect(state.thirdTub).to.equal(false)
			expect(state.thirdTubStarted).to.equal(true)
			expect(state.fourthTub).to.equal(false)
			expect(state.fourthTubStarted).to.equal(true)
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

		it(
			"shrinks the counting goals and their pay in place with guideSmall on (issue 1746)",
			function()
				local function small(id: string): GuideRules.Step
					for index, step in GuideRules.STEPS do
						if step.id == id then
							return GuideRules.stepAt(index, true) :: GuideRules.Step
						end
					end
					error(id)
				end
				expect(small("wash3").goal).to.equal(2)
				expect(small("wash3").coins).to.equal(15)
				expect(small("wash3").text).to.equal("Wash 2 cats")
				expect(small("wash10").goal).to.equal(5)
				expect(small("wash10").coins).to.equal(20)
				expect(small("bows3").goal).to.equal(2)
				expect(small("bows3").coins).to.equal(20)
				expect(small("bows3").text).to.equal("Put a bow on 2 cats")
				expect(small("wash50").goal).to.equal(20)
				expect(small("wash50").coins).to.equal(100)
				-- every step is the same step at the same place: same id, picture, fact and switches
				for index, usual in GuideRules.STEPS do
					local now = GuideRules.stepAt(index, true) :: GuideRules.Step
					expect(now.id).to.equal(usual.id)
					expect(now.picture).to.equal(usual.picture)
					expect(now.counts).to.equal(usual.counts)
					expect(now.flags).to.equal(usual.flags)
					if GuideRules.SMALL[usual.id] == nil then
						expect(now).to.equal(usual)
					else
						-- coins a cat never drop
						expect(now.coins / now.goal >= usual.coins / usual.goal).to.equal(true)
					end
				end
				-- off, nothing changes
				expect(GuideRules.stepAt(1)).to.equal(GuideRules.STEPS[1])
				expect(GuideRules.stepAt(1, false)).to.equal(GuideRules.STEPS[1])
			end
		)

		it("goes on with 25, then 25 more, 100 at most with guideSmall on", function()
			local n = #GuideRules.STEPS
			local first = GuideRules.stepAt(n + 1, true) :: GuideRules.Step
			expect(first.goal).to.equal(25)
			expect(first.coins).to.equal(50)
			expect(first.text).to.equal("Wash 25 cats")
			expect((GuideRules.stepAt(n + 2, true) :: GuideRules.Step).goal).to.equal(50)
			expect((GuideRules.stepAt(n + 4, true) :: GuideRules.Step).goal).to.equal(100)
			expect((GuideRules.stepAt(n + 40, true) :: GuideRules.Step).goal).to.equal(100)
		end)

		it("counts to the smaller goal and pays the smaller pay once", function()
			local guide = { at = 1, count = 1 }
			expect(GuideRules.count(guide, { wash = 1, any = 1 }, allSmall)).to.equal(true)
			expect(guide.count).to.equal(2)
			local done = GuideRules.settle(guide, GuideRules.state(owned()), allSmall)
			expect(#done >= 1).to.equal(true)
			expect(done[1].id).to.equal("wash3")
			expect(done[1].coins).to.equal(15)
			-- with the switch off the same save needs its third cat
			local usual = { at = 1, count = 1 }
			GuideRules.count(usual, { wash = 1, any = 1 }, allOn)
			expect(#GuideRules.settle(usual, GuideRules.state(owned()), allOn)).to.equal(0)
			expect(usual.count).to.equal(2)
		end)

		it(
			"ends a step whose count is already past the smaller goal, once, and never lowers a count",
			function()
				local guide = { at = 5, count = 7 } -- wash10 with 7 washed as the switch goes on
				local everything = owned()
				everything.workers.Jo = { level = 1 }
				everything.tools.BubbleSoap = true
				everything.stations.SecondTub = true
				local state = GuideRules.state(everything)
				expect(GuideRules.count(guide, { wash = 1, any = 1 }, allSmall)).to.equal(false)
				expect(guide.count).to.equal(7)
				local done = GuideRules.settle(guide, state, allSmall)
				expect(done[1].id).to.equal("wash10")
				expect(done[1].coins).to.equal(20)
				expect(guide.at > 5).to.equal(true)
				expect(guide.count).to.equal(0)
				expect(#GuideRules.settle(guide, state, allSmall)).to.equal(0)
			end
		)

		it(
			"ends with the fixed goals under goalEnd: Wash N cats never counts or pays (issue 3734)",
			function()
				local function ending(flag: string): boolean
					return allOn(flag) or flag == GuideRules.END_FLAG
				end
				local n = #GuideRules.STEPS
				local guide = { at = n + 1, count = 0 }
				expect(GuideRules.ended(GuideRules.stepAt(guide.at), ending)).to.equal(true)
				expect(GuideRules.ended(GuideRules.stepAt(guide.at), allOn)).to.equal(false)
				expect(GuideRules.ended(GuideRules.stepAt(1), ending)).to.equal(false)
				expect(GuideRules.count(guide, { wash = 500, any = 500 }, ending)).to.equal(false)
				expect(guide.count).to.equal(0)
				expect(#GuideRules.settle(guide, {}, ending)).to.equal(0)
				expect(GuideRules.ready(guide, {}, ending)).to.equal(false)
				expect(guide.at).to.equal(n + 1)
				-- a fixed wash goal still counts
				local early = { at = 16, count = 0 }
				expect(GuideRules.count(early, { any = 1 }, ending)).to.equal(true)
			end
		)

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

		it(
			"waits for Claim with guideClaim and lets a player tap through what is done (issue 1895)",
			function()
				local guide = GuideRules.new()
				local has = owned()
				expect(GuideRules.ready(guide, GuideRules.state(has), allOn)).to.equal(false)
				expect(GuideRules.claim(guide, GuideRules.state(has), allOn)).to.equal(nil)
				GuideRules.count(guide, { wash = 3 }, allOn)
				expect(GuideRules.ready(guide, GuideRules.state(has), allOn)).to.equal(true)
				expect(guide.at).to.equal(1) -- nothing moves until the tap
				-- Jo is hired already: the next step shows Claim at once and pays
				has.workers.Jo = { level = 1 }
				local first = GuideRules.claim(guide, GuideRules.state(has), allOn)
				expect(first ~= nil and first.id).to.equal("wash3")
				expect(guide.at).to.equal(2)
				expect(guide.count).to.equal(0)
				local second = GuideRules.claim(guide, GuideRules.state(has), allOn)
				expect(second ~= nil and second.id).to.equal("hireJo")
				-- the Bubble Soap is not bought: no third claim
				expect(GuideRules.claim(guide, GuideRules.state(has), allOn)).to.equal(nil)
				expect(guide.at).to.equal(3)
			end
		)

		it("skips a step whose switch is off before a Claim (guideClaim)", function()
			local guide = { at = 2, count = 0 }
			local function noWorkers(flag: string): boolean
				return flag ~= "workers" and flag ~= GuideRules.SMALL_FLAG
			end
			expect(GuideRules.ready(guide, GuideRules.state(owned()), noWorkers)).to.equal(false)
			expect(guide.at).to.equal(3)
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
	describe("GuideRules.PATH (goalPath, issue 2182)", function()
		local base = GuideRules.PATH_BASE

		local function place(id: string): number
			for index, step in GuideRules.PATH do
				if step.id == id then
					return index
				end
			end
			error(`no PATH step {id}`)
		end

		it("holds the path in order, every id once, paying 2,810 coins in all", function()
			local coins = 0
			local seen: { [string]: boolean } = {}
			for _, step in GuideRules.PATH do
				coins += step.coins
				expect(seen[step.id]).to.equal(nil)
				seen[step.id] = true
			end
			expect(coins).to.equal(2810)
			expect(GuideRules.PATH[1].id).to.equal("wash1")
			expect(GuideRules.PATH[#GuideRules.PATH].id).to.equal("garden")
			-- the tier ups come before what they open, the visitor before the crate it gives
			expect(place("hireJo") < place("sponge2")).to.equal(true)
			expect(place("special1") < place("crate1")).to.equal(true)
			expect(place("seats1") < place("spaTier2")).to.equal(true)
			expect(place("counter1") < place("spaTier2")).to.equal(true)
			expect(place("spaTier2") < place("thirdTub")).to.equal(true)
			expect(place("thirdTub") < place("hotel")).to.equal(true)
			expect(place("spaTier3") < place("fourthTub")).to.equal(true)
			expect(seen.bows3).to.equal(nil)
		end)

		it("starts a new save on PATH's first goal, and stepAt reads PATH from at alone", function()
			local guide = GuideRules.new(true)
			expect(guide.at).to.equal(base + 1)
			expect(GuideRules.onPath(guide.at)).to.equal(true)
			local first = GuideRules.stepAt(guide.at) :: GuideRules.Step
			expect(first.id).to.equal("wash1")
			-- guideSmall leaves PATH's goals alone
			local small = GuideRules.stepAt(base + place("wash5"), true) :: GuideRules.Step
			expect(small.goal).to.equal(5)
			-- past the end: Wash N cats, the guideSmall rounds when it is on
			local more = GuideRules.stepAt(base + #GuideRules.PATH + 1, true) :: GuideRules.Step
			expect(more.id).to.equal("washMore")
			expect(more.goal).to.equal(GuideRules.SMALL_MORE_FIRST)
		end)

		it("pays Wash a cat, then Hire Jo once he is hired", function()
			-- (firstLoud makes the first goal Wash 4 cats, firstTwo Wash 2 cats: FirstLoudRules.spec.luau)
			local function on(flag: string): boolean
				return flag ~= GuideRules.LOUD_FLAG and flag ~= GuideRules.TWO_FLAG and allOn(flag)
			end
			local guide = GuideRules.new(true)
			local save = owned()
			GuideRules.settle(guide, GuideRules.state(save), on, true)
			GuideRules.count(guide, { wash = 1, any = 1 }, on)
			expect(ids(GuideRules.settle(guide, GuideRules.state(save), on))).to.equal("wash1")
			save.workers.Jo = { level = 1 }
			expect(ids(GuideRules.settle(guide, GuideRules.state(save), on))).to.equal("hireJo")
			expect(guide.at).to.equal(base + place("playGift"))
		end)

		it("reads PATH's own state steps from the save", function()
			local save = owned()
			save.playGifts = { got = 1 }
			save.checkin = { lastDay = 20000, days = 1 }
			save.builds = { a = { item = "WaitSeats1" } }
			save.stations = { Counter1 = true, SpaTier2 = true }
			save.readyBuilds = { SpaTier3 = 1 }
			local state = GuideRules.state(save)
			expect(state.playGift).to.equal(true)
			expect(state.checkin).to.equal(true)
			-- (issue 2305) a build the next goal needs is done once finished; started is its own key, for the funnel
			expect(state.seats1).to.equal(false)
			expect(state.seats1Started).to.equal(true)
			expect(state.counter1).to.equal(true)
			expect(state.spaTier2).to.equal(true)
			expect(state.spaTier3).to.equal(false)
			expect(state.spaTier3Started).to.equal(true)
			expect(state.hotel).to.equal(false)
			save.expansionUnlocked = true
			expect(GuideRules.state(save).hotel).to.equal(true)
		end)

		it("skips the tier goals while spaTiers is off", function()
			local function noTiers(flag: string): boolean
				return flag ~= "spaTiers" and flag ~= GuideRules.SMALL_FLAG
			end
			local guide = { at = base + place("spaTier2"), count = 0 }
			GuideRules.settle(guide, GuideRules.state(owned()), noTiers, true)
			expect(guide.at).to.equal(base + place("thirdTub"))
		end)

		it("moves a save to the same goal on PATH, keeping its count", function()
			local guide = { at = 12, count = 0 } -- STEPS 12, special1
			expect(GuideRules.STEPS[12].id).to.equal("special1")
			expect(GuideRules.follow(guide, true)).to.equal(true)
			expect(guide.at).to.equal(base + place("special1"))
			expect(GuideRules.follow(guide, true)).to.equal(false)
		end)

		it("moves a save whose goal PATH lacks to its next goal PATH has, at 0", function()
			local guide = { at = 1, count = 2 } -- STEPS 1, wash3: not on PATH; STEPS 2 is hireJo
			GuideRules.follow(guide, true)
			expect(guide.at).to.equal(base + place("hireJo"))
			expect(guide.count).to.equal(0)
			local bows = { at = 6, count = 1 } -- bows3, then dirty1
			GuideRules.follow(bows, true)
			expect(bows.at).to.equal(base + place("dirty1"))
		end)

		it("keeps the Wash N cats round and its count across the lists, both ways", function()
			local guide = { at = #GuideRules.STEPS + 3, count = 7 }
			GuideRules.follow(guide, true)
			expect(guide.at).to.equal(base + #GuideRules.PATH + 3)
			expect(guide.count).to.equal(7)
			GuideRules.follow(guide, false)
			expect(guide.at).to.equal(#GuideRules.STEPS + 3)
			expect(guide.count).to.equal(7)
		end)

		it("moves back to STEPS when the switch goes off, to the next goal STEPS has", function()
			local guide = { at = base + place("playGift"), count = 0 } -- playGift, then sponge2
			GuideRules.follow(guide, false)
			expect(guide.at).to.equal(2 + 1) -- STEPS 3, sponge2
			expect(GuideRules.STEPS[guide.at].id).to.equal("sponge2")
			local last = { at = base + place("spaTier3"), count = 0 } -- spaTier3, then fourthTub
			GuideRules.follow(last, false)
			expect(GuideRules.STEPS[last.at].id).to.equal("fourthTub")
		end)

		it(
			"swaps Wash 5 cats for Upgrade the Brush in place with toolLevels (issue 2915)",
			function()
				local at = base + place("wash5")
				expect((GuideRules.stepAt(at, false, false) :: GuideRules.Step).id).to.equal(
					"wash5"
				)
				local swapped = GuideRules.stepAt(at, false, true) :: GuideRules.Step
				expect(swapped.id).to.equal("brush2")
				expect(swapped.text).to.equal("Upgrade the Brush")
				expect(swapped.coins).to.equal(25)
				-- STEPS is never swapped, and nothing after the swap moves
				expect(GuideRules.stepAt(at + 1, false, true)).to.equal(
					GuideRules.PATH[place("wash5") + 1]
				)
				-- a save on it finishes once the Pro Brush (the Brush's level 2) is bought
				local save = owned()
				local guide = { at = at, count = 3 }
				expect(#GuideRules.settle(guide, GuideRules.state(save), allOn)).to.equal(0)
				save.tools.ProBrush = true
				expect(ids(GuideRules.settle(guide, GuideRules.state(save), allOn))).to.equal(
					"brush2"
				)
				expect(guide.at).to.equal(at + 1)
				-- with the switch off it is Wash 5 cats again, and counts washes
				local function noLevels(flag: string): boolean
					return flag ~= GuideRules.LEVELS_FLAG and flag ~= GuideRules.SHAMPOO_FLAG
				end
				local counting = { at = at, count = 0 }
				expect(GuideRules.count(counting, { wash = 1, any = 1 }, noLevels)).to.equal(true)
				for _, swap in GuideRules.LEVEL_SWAPS do
					expect(table.find(swap.flags, GuideRules.LEVELS_FLAG) ~= nil).to.equal(true)
				end
			end
		)

		it("lets a Claim pay a goal the save had done before it came (guideClaim)", function()
			local save = owned()
			save.workers.Jo = { level = 1 }
			local guide = { at = base + place("hireJo"), count = 0 }
			local step = GuideRules.claim(guide, GuideRules.state(save), allOn) :: GuideRules.Step
			expect(step.id).to.equal("hireJo")
			expect(guide.at).to.equal(base + place("playGift"))
		end)
	end)

	-- Issue 2305 (Derek 2026-12-08: "it asked for garden upgrade once, but it wasn't even in the game"): walk each list
	-- as a save would, against the real build tables and switches. Every goal that is shown must name a real thing,
	-- and a build goal must be startable the moment it comes (BuildRules.canStart with coins to spare and the builder
	-- free), from what the goals before it finished. A goal for something not offered must be skipped.
	describe("every goal can be done when it comes (issue 2305)", function()
		local BuildRules = require(game:GetService("ReplicatedStorage").Shared.BuildRules)
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
		local TelemetryRules = require(game:GetService("ReplicatedStorage").Shared.TelemetryRules)

		local function offeredFor(isOn: (string) -> boolean, roomy: boolean): GuideRules.Offered
			local set: { [string]: boolean } = {}
			for _, id in BuildRules.offered(isOn, roomy) do
				set[id] = true
			end
			return function(id: string): boolean
				return set[id] == true
			end
		end

		local function without(...: string): (string) -> boolean
			local off = { ... }
			return function(flag: string): boolean
				return flag ~= GuideRules.SMALL_FLAG and table.find(off, flag) == nil
			end
		end

		-- Walks `list` with the switches `isOn` on a plot (`roomy`: big or walk-in). Returns the ids shown, and the
		-- first build goal that could not be started when it came, with the reason.
		local function walk(
			list: { GuideRules.Step },
			isOn: (string) -> boolean,
			roomy: boolean
		): ({ string }, string?)
			local offered = offeredFor(isOn, roomy)
			local stations: { [string]: boolean } = {}
			local shown: { string } = {}
			for _, step in list do
				if GuideRules.available(step, isOn, offered) then
					table.insert(shown, step.id)
					local id = step.build
					if id then
						local ok, why = BuildRules.canStart(
							{
								coins = math.huge,
								stations = stations,
								builds = {},
							} :: any,
							id,
							isOn
						)
						if not ok then
							return shown, `{step.id}: {why}`
						end
						-- a goal done on start leaves its build running: no later goal may count on it
						if step.built then
							stations[id] = true
						end
					end
				end
			end
			return shown, nil
		end

		local SETS: { { name: string, isOn: (string) -> boolean } } = {
			{ name = "dev (all on)", isOn = without() },
			{ name = "spaTiers off", isOn = without("spaTiers") },
			{ name = "buildLines and spaTiers off", isOn = without("buildLines", "spaTiers") },
			{ name = "catHotel off", isOn = without("catHotel") },
			{ name = "waitSeats off", isOn = without("waitSeats") },
			{ name = "hotelWing off", isOn = without("hotelWing") },
			{ name = "buildCatalogue off", isOn = without("buildCatalogue") },
		}

		it("names only real switches and real builds", function()
			local switches: { [string]: boolean } = {}
			for _, name in LiveFlags.KEYS do
				switches[name] = true
			end
			for _, list in { GuideRules.STEPS, GuideRules.PATH } do
				for _, step in list do
					for _, flag in step.flags do
						expect(`{step.id}:{flag}:{switches[flag] == true}`).to.equal(
							`{step.id}:{flag}:true`
						)
					end
					if step.build then
						expect(BuildRules.ITEMS[step.build] ~= nil).to.equal(true)
					end
				end
			end
		end)

		it(
			"asks for every PATH build only once it can be started, on either plot and switch set",
			function()
				for _, set in SETS do
					for _, roomy in { false, true } do
						local _, stuck = walk(GuideRules.PATH, set.isOn, roomy)
						expect(`{set.name}, big {roomy}: {stuck or "ok"}`).to.equal(
							`{set.name}, big {roomy}: ok`
						)
					end
				end
			end
		)

		it(
			"asks for every STEPS build only once it can be started while spaTiers is off",
			function()
				for _, set in SETS do
					if not set.isOn("spaTiers") then
						for _, roomy in { false, true } do
							local _, stuck = walk(GuideRules.STEPS, set.isOn, roomy)
							expect(`{set.name}, big {roomy}: {stuck or "ok"}`).to.equal(
								`{set.name}, big {roomy}: ok`
							)
						end
					end
				end
			end
		)

		it(
			"puts every save on PATH while spaTiers is on, as STEPS asks for the Third Tub before its tier",
			function()
				expect(GuideRules.pathOn(without("goalPath"))).to.equal(true)
				expect(GuideRules.pathOn(without("goalPath", "spaTiers"))).to.equal(false)
				expect(GuideRules.pathOn(without("spaTiers"))).to.equal(true)
				local _, stuck = walk(GuideRules.STEPS, without(), false)
				expect(stuck ~= nil).to.equal(true) -- the reason pathOn takes spaTiers
			end
		)

		it(
			"skips the Garden where the hotel wing parks it, and keeps it on the small plot",
			function()
				local big = walk(GuideRules.PATH, without(), true)
				local small = walk(GuideRules.PATH, without(), false)
				expect(table.find(big, "garden")).to.equal(nil)
				expect(table.find(small, "garden") ~= nil).to.equal(true)
				-- a save at the Garden on a big plot moves on to Wash N cats, with Claim on and off
				local base = GuideRules.PATH_BASE
				local at = base + #GuideRules.PATH
				expect(GuideRules.PATH[#GuideRules.PATH].id).to.equal("garden")
				local offered = offeredFor(without(), true)
				local guide = { at = at, count = 0 }
				expect(GuideRules.ready(guide, GuideRules.state(owned()), without(), offered)).to.equal(
					false
				)
				expect(guide.at).to.equal(at + 1)
				expect((GuideRules.stepAt(guide.at) :: GuideRules.Step).id).to.equal("washMore")
				local settled = { at = at, count = 0 }
				GuideRules.settle(settled, GuideRules.state(owned()), without(), false, offered)
				expect(settled.at).to.equal(at + 1)
			end
		)

		it(
			"waits for a tier up to finish before the next goal, and the funnel still logs its start",
			function()
				local save = owned()
				save.builds = { room = { item = "SpaTier2" } }
				local state = GuideRules.state(save)
				expect(state.spaTier2).to.equal(false)
				expect(state.spaTier2Started).to.equal(true)
				local facts = TelemetryRules.v3Facts({
					suds = 0,
					stars = 0,
					tools = {},
					bows = {},
					stations = {},
					workers = {},
					pets = {},
					funnel = {},
				}, state, nil, { box = 1, done = 2 })
				expect(facts.spa_tier_2_started).to.equal(true)
				expect(facts.spa_tier_2).to.equal(false)
				save.builds = { station = { item = "ThirdTub" } }
				save.stations = { SpaTier2 = true }
				local later = GuideRules.state(save)
				expect(later.thirdTub).to.equal(false)
				expect(later.thirdTubStarted).to.equal(true)
				expect(later.spaTier2).to.equal(true)
			end
		)

		it(
			"paces the list with goalPace: the hotel after Spa Level 2, smaller wash goals (issue 3368)",
			function()
				local function at(id: string): number
					for index, step in GuideRules.PATH do
						if step.id == id then
							return GuideRules.PATH_BASE + index
						end
					end
					error(id)
				end
				local function id(index: number, pace: boolean): string
					return (GuideRules.stepAt(index, false, false, pace) :: GuideRules.Step).id
				end
				local tier2 = at("spaTier2")
				expect(id(tier2 + 1, false)).to.equal("thirdTub")
				expect(id(tier2 + 1, true)).to.equal("hotel")
				expect(id(tier2 + 2, true)).to.equal("thirdTub")
				expect(id(tier2 + 2, false)).to.equal("hotel")
				-- the dirty goal grows and the 20 cat goal is 10, a helper's wash counting
				local mud = GuideRules.stepAt(at("dirty1"), false, false, true) :: GuideRules.Step
				expect(mud.goal).to.equal(2)
				expect(mud.counts).to.equal("dirty")
				local ten = GuideRules.stepAt(at("wash20"), false, false, true) :: GuideRules.Step
				expect(ten.goal).to.equal(10)
				expect(ten.counts).to.equal("any")
				-- the endless rounds: 5, 7, 9, then 10 at most
				local n = #GuideRules.PATH + GuideRules.PATH_BASE
				local goals = {}
				for k = 1, 6 do
					table.insert(
						goals,
						(GuideRules.stepAt(n + k, false, false, true) :: GuideRules.Step).goal
					)
				end
				expect(table.concat(goals, ",")).to.equal("5,7,9,10,10,10")
				-- nothing moves with the switch off
				expect(GuideRules.stepAt(at("wash20")) :: any).to.equal(
					GuideRules.PATH[#GuideRules.PATH - 5]
				)
				-- a save at the hotel goal counts a mud wash by hand and finishes through settle
				local counting = { at = at("dirty1"), count = 0 }
				expect(GuideRules.count(counting, { wash = 1, any = 1, dirty = 1 }, paced)).to.equal(
					true
				)
				expect(counting.count).to.equal(1)
			end
		)

		it("says Level in place of Tier with goalLevelWord (issue 3370)", function()
			local base = GuideRules.PATH_BASE
			for index, step in GuideRules.PATH do
				if step.id == "spaTier2" then
					local plain = GuideRules.stepAt(base + index) :: GuideRules.Step
					expect(plain.text).to.equal("Reach Spa Tier 2")
					local worded =
						GuideRules.stepAt(base + index, false, false, false, true) :: GuideRules.Step
					expect(worded.text).to.equal("Reach Spa Level 2")
					expect(worded.id).to.equal("spaTier2")
				end
			end
		end)
	end)
end
