--!strict
return function()
	local GoalFunnelRules = require(game:GetService("ReplicatedStorage").Shared.GoalFunnelRules)
	local GuideRules = require(game:GetService("ReplicatedStorage").Shared.GuideRules)
	local TelemetryRules = require(game:GetService("ReplicatedStorage").Shared.TelemetryRules)

	local BASE = GuideRules.VARIETY_BASE

	-- what live and dev run: every goal switch on, guideSmall aside
	local function on(flag: string): boolean
		return flag ~= GuideRules.SMALL_FLAG and flag ~= "shampooEarly" and flag ~= "questTen"
	end

	local function without(off: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off and on(flag)
		end
	end

	local function names(steps: { number }): string
		local out = {}
		for _, step in steps do
			table.insert(out, GoalFunnelRules.STEPS[step].name)
		end
		return table.concat(out, ",")
	end

	local function mark(logged: { [string]: boolean }, steps: { number })
		for _, step in steps do
			logged[GoalFunnelRules.key(step)] = true
		end
	end

	describe("GoalFunnelRules (goalFunnel, issue 4010)", function()
		-- Red here means the goals changed. Once goals_v1 has sent on live, give the new list a new FUNNEL name.
		it("has one step for each fixed goal, in the order players get them", function()
			expect(#GoalFunnelRules.STEPS).to.equal(#GuideRules.VARIETY + 1)
			for place = 1, #GuideRules.VARIETY do
				local goal = GuideRules.stepNow(BASE + place, on)
				-- (shampooGoal) a goal swapped into another's place keeps that place's step
				expect(GoalFunnelRules.STEPS[place + 1].goal).to.equal(
					goal and GoalFunnelRules.placeOf(goal.id, on, BASE)
				)
			end
		end)

		it("has a valid name of its own for every step", function()
			local seen: { [string]: boolean } = {}
			for _, step in GoalFunnelRules.STEPS do
				expect(TelemetryRules.validName(step.name)).to.equal(true)
				expect(seen[step.name]).to.equal(nil)
				seen[step.name] = true
			end
		end)

		it("starts when the first goal shows, and only then", function()
			expect(names(GoalFunnelRules.due({}, BASE + 1, false, on))).to.equal("")
			expect(names(GoalFunnelRules.due({}, BASE + 1, true, on))).to.equal("first_goal_shown")
		end)

		it("leaves out a save already past its first goal, and one on the old list", function()
			expect(names(GoalFunnelRules.due({}, BASE + 2, true, on))).to.equal("")
			expect(names(GoalFunnelRules.due({}, 1, true, on))).to.equal("")
		end)

		it("sends each goal once, as it is done", function()
			local logged: { [string]: boolean } = {}
			for place = 1, #GuideRules.VARIETY + 1 do
				local due = GoalFunnelRules.due(logged, BASE + place, true, on)
				expect(#due).to.equal(1)
				expect(due[1]).to.equal(place)
				mark(logged, due)
				expect(#GoalFunnelRules.due(logged, BASE + place, true, on)).to.equal(0)
			end
			-- past the fixed goals nothing more is sent
			expect(#GoalFunnelRules.due(logged, BASE + #GuideRules.VARIETY + 5, true, on)).to.equal(
				0
			)
		end)

		it("sends every goal passed at once, in order", function()
			local logged = { [GoalFunnelRules.key(1)] = true }
			expect(names(GoalFunnelRules.due(logged, BASE + 4, true, on))).to.equal(
				"wash_first_cats,hire_jo,open_play_gift"
			)
		end)

		it("with goalVariety off, sends its goals with the next goal done", function()
			local isOn = without(GuideRules.VARIETY_FLAG)
			local base = GuideRules.PATH_BASE
			local logged: { [string]: boolean } = {}
			mark(logged, GoalFunnelRules.due(logged, base + 1, true, isOn))
			mark(logged, GoalFunnelRules.due(logged, base + 6, true, isOn))
			-- the check in gift done: "Find your gift" is not in this list, so it waits
			local due = GoalFunnelRules.due(logged, base + 7, true, isOn)
			expect(names(due)).to.equal("claim_check_in_gift")
			mark(logged, due)
			expect(names(GoalFunnelRules.due(logged, base + 8, true, isOn))).to.equal(
				"find_your_gift,wash_special_visitor"
			)
		end)

		it("with goalPace off, never says the hotel is done before it is", function()
			local isOn = without(GuideRules.PACE_FLAG)
			local logged: { [string]: boolean } = {}
			mark(logged, GoalFunnelRules.due(logged, BASE + 1, true, isOn))
			local tub: number? = nil
			for place = 1, #GuideRules.VARIETY do
				local goal = GuideRules.stepNow(BASE + place, isOn)
				if goal and goal.id == "thirdTub" then
					tub = place
				end
			end
			local at = BASE + (tub :: number)
			mark(logged, GoalFunnelRules.due(logged, at, true, isOn))
			expect(names(GoalFunnelRules.due(logged, at + 1, true, isOn))).to.equal("")
			expect(names(GoalFunnelRules.due(logged, at + 2, true, isOn))).to.equal(
				"open_cat_hotel,build_third_tub"
			)
		end)

		it("counts Wash 5 cats as the Brush's step with toolLevels off", function()
			local isOn = without(GuideRules.LEVELS_FLAG)
			local logged: { [string]: boolean } = {}
			mark(logged, GoalFunnelRules.due(logged, BASE + 1, true, isOn))
			mark(logged, GoalFunnelRules.due(logged, BASE + 14, true, isOn))
			expect(names(GoalFunnelRules.due(logged, BASE + 15, true, isOn))).to.equal(
				"upgrade_brush"
			)
		end)
	end)
end
