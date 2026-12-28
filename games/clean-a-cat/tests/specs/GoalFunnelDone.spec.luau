--!strict
-- goals_v3 counts a goal when it is finished, not when it is claimed (issue 4612). Each test plays a save the way
-- GuideService moves it, and sends what GoalFunnelService would.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildRules = require(Shared:WaitForChild("BuildRules")) :: any
	local GoalFunnelRules = require(Shared:WaitForChild("GoalFunnelRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local QuestClaimRules = require(Shared:WaitForChild("QuestClaimRules")) :: any

	local BASE = GuideRules.VARIETY_BASE

	-- what dev runs: every goal switch on, guideSmall aside
	local function on(flag: string): boolean
		return flag ~= GuideRules.SMALL_FLAG and flag ~= "questTen" -- (questTen) the older lists
	end
	local function v2(flag: string): boolean
		return flag ~= "crateGoalGone" and on(flag)
	end

	-- the builds the Build window has on the plots the game runs, where the hotel wing stands
	local builds: { [string]: boolean } = {}
	for _, id in BuildRules.offered(on, true) do
		builds[id] = true
	end
	local function offered(id: string): boolean
		return builds[id] == true
	end

	type Play = { guide: any, wait: any, state: { [string]: boolean }, logged: { [string]: boolean } }

	local function newPlay(): Play
		return { guide = { at = BASE + 1, count = 0 }, wait = nil, state = {}, logged = {} }
	end

	-- one look of GoalFunnelService: the names sent
	local function look(play: Play, isOn: (string) -> boolean): string
		local funnel, steps = GoalFunnelRules.plan(isOn)
		local finished = nil
		if GoalFunnelRules.follows(play.logged, play.guide.at, isOn) then
			local state = QuestClaimRules.held(table.clone(play.state), play.wait)
			finished = GoalFunnelRules.finishedAt(play.guide, state, play.wait, isOn, offered)
		end
		local names = {}
		for _, step in GoalFunnelRules.due(play.logged, play.guide.at, true, isOn, finished) do
			play.logged[GoalFunnelRules.key(step, funnel)] = true
			table.insert(names, steps[step].name)
		end
		return table.concat(names, ",")
	end

	-- a paid wash by hand, as GuideService.update counts it
	local function wash(play: Play, isOn: (string) -> boolean)
		local facts = { wash = 1, any = 1 }
		if GuideRules.ready(play.guide, play.state, isOn, offered) then
			play.wait = QuestClaimRules.hold(play.wait, play.guide, isOn)
			QuestClaimRules.count(play.wait, play.guide, facts, isOn, offered)
		else
			GuideRules.count(play.guide, facts, isOn, offered)
		end
	end

	-- Suds home and the first customer's cat washed: firstTwo counts Suds as the first of the two
	local function firstWash(play: Play, isOn: (string) -> boolean)
		play.guide.count = GuideRules.stepNow(play.guide.at, isOn).goal - 1
		wash(play, isOn)
	end

	describe("goals_v3 counts a finished goal (issue 4612)", function()
		it("counts the first wash with its Claim still waiting; goals_v2 did not", function()
			local play = newPlay()
			expect(look(play, on)).to.equal("first_goal_shown")
			firstWash(play, on)
			expect(play.guide.at).to.equal(BASE + 1) -- nothing claimed
			expect(look(play, on)).to.equal("wash_first_cats")
			expect(look(play, on)).to.equal("")

			local old = newPlay()
			expect(look(old, v2)).to.equal("first_goal_shown")
			firstWash(old, v2)
			expect(look(old, v2)).to.equal("")
			GuideRules.claim(old.guide, old.state, v2, offered)
			expect(look(old, v2)).to.equal("wash_first_cats")
		end)

		it("does not count a goal before it is finished", function()
			local play = newPlay()
			look(play, on)
			play.guide.count = GuideRules.stepNow(play.guide.at, on).goal - 1
			play.state.hireJo = true -- a later goal done first waits for the ones before it
			expect(look(play, on)).to.equal("")
			wash(play, on)
			expect(look(play, on)).to.equal("wash_first_cats,hire_jo")
		end)

		it("sends nothing again when the finished goals are claimed", function()
			local play = newPlay()
			look(play, on)
			firstWash(play, on)
			play.state.hireJo = true
			expect(look(play, on)).to.equal("wash_first_cats,hire_jo")
			for _ = 1, 2 do
				expect(GuideRules.claim(play.guide, play.state, on, offered)).to.be.ok()
				expect(look(play, on)).to.equal("")
			end
			play.state.playGift = true
			expect(look(play, on)).to.equal("open_play_gift")
		end)

		it("leaves the save's own guide as it is", function()
			local guide = { at = BASE + 1, count = 99 }
			expect(GoalFunnelRules.finishedAt(guide, { hireJo = true }, nil, on, offered)).to.equal(
				BASE + 3
			)
			expect(guide.at).to.equal(BASE + 1)
			expect(guide.count).to.equal(99)
		end)

		it("takes new players only: a save that began an older goals funnel stays out", function()
			for _, funnel in { "goals_v1", "goals_v2" } do
				local play = newPlay()
				play.logged[GoalFunnelRules.key(1, funnel)] = true
				firstWash(play, on)
				expect(look(play, on)).to.equal("")
			end
			local later = newPlay()
			later.guide.at = BASE + 4
			expect(look(later, on)).to.equal("")
		end)

		-- Red here means the quests a player gets and the funnel have parted. Once goals_v3 has sent on live, give the new
		-- list a new funnel name in GoalFunnelRules, never an edit of V3_STEPS.
		it(
			"has one step for each goal a player gets, in order, each sent as it is finished",
			function()
				local funnel, steps = GoalFunnelRules.plan(on)
				expect(funnel).to.equal("goals_v3")
				local play = newPlay()
				expect(look(play, on)).to.equal(steps[1].name)
				local met = 1
				for _ = 1, #GuideRules.VARIETY do
					GuideRules.ready(play.guide, play.state, on, offered) -- past the goals nobody gets
					local goal = GuideRules.stepNow(play.guide.at, on)
					if goal.id == GuideRules.MORE_ID then
						break
					end
					met += 1
					expect(steps[met] and steps[met].goal).to.equal(goal.id)
					expect(look(play, on)).to.equal("")
					if goal.counts then
						play.guide.count = goal.goal
					else
						play.state[goal.id] = true
					end
					expect(look(play, on)).to.equal(steps[met].name)
					GuideRules.claim(play.guide, play.state, on, offered)
				end
				expect(met).to.equal(#steps)
				expect(GoalFunnelRules.follows(play.logged, play.guide.at, on)).to.equal(false)
			end
		)
	end)
end
