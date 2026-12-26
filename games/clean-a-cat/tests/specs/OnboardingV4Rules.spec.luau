--!strict
return function()
	local GuideRules = require(game:GetService("ReplicatedStorage").Shared.GuideRules)
	local OnboardingV4Rules = require(game:GetService("ReplicatedStorage").Shared.OnboardingV4Rules)
	local TelemetryRules = require(game:GetService("ReplicatedStorage").Shared.TelemetryRules)

	-- live's switches for the quests' order (goals_v2)
	local ON: { [string]: boolean } = {
		guideQuest = true,
		goalPath = true,
		spaTiers = true,
		goalVariety = true,
		goalPace = true,
		toolLevels = true,
		firstTwo = true,
		shampooGoal = true,
		shampooEarly = true,
		visitorGoalGone = true,
		spaSupplies = true,
		indexEarly = true,
		boardsGoalGone = true,
		newsGoalGone = true,
		fuseGoalGone = true,
		muddyGoalGone = true,
		crateGoalGone = true,
	}
	local function isOn(flag: string): boolean
		return ON[flag] == true
	end
	local BASE = GuideRules.VARIETY_BASE

	local function placeOf(id: string): number
		for index = 1, #GuideRules.EARLY_LIST do
			local which = GuideRules.stepNow(BASE + index, isOn)
			if which and which.id == id then
				return BASE + index
			end
		end
		error(`no quest {id}`)
	end
	local function questsAt(id: string, count: number?): any
		return OnboardingV4Rules.quests({ at = placeOf(id), count = count or 0 }, isOn)
	end
	local function number(name: string): number
		for step = 1, OnboardingV4Rules.COUNT do
			if OnboardingV4Rules.name(step) == name then
				return step
			end
		end
		error(`no step {name}`)
	end
	-- a save that logged every step up to `name`
	local function loggedTo(name: string): { [string]: boolean }
		local logged: { [string]: boolean } = {}
		for step = 1, number(name) do
			logged[`onboarding_v4:{step}`] = true
		end
		return logged
	end
	local function did(logged: { [string]: boolean }, ...: string)
		for _, name in { ... } do
			expect(OnboardingV4Rules.remember(logged, name)).to.equal(true)
		end
	end
	-- the name of the last step sent now, or nil for none
	local function sent(logged: any, facts: any, quests: any): string?
		local due = OnboardingV4Rules.due(logged, {}, facts, quests, nil, nil)
		return if #due > 0 then OnboardingV4Rules.name(due[#due]) else nil
	end

	describe("OnboardingV4Rules (switch onboardingV4, issue 4601)", function()
		it("keeps onboarding_v3's first 25 steps, name for name", function()
			expect(OnboardingV4Rules.OPENING).to.equal(25)
			for step = 1, 25 do
				expect(OnboardingV4Rules.name(step)).to.equal(
					TelemetryRules.ONBOARDING_V3_STEPS[step].name
				)
			end
			expect(OnboardingV4Rules.name(25)).to.equal("first_recap_closed")
			expect(OnboardingV4Rules.name(29)).to.equal("helper_hired")
		end)

		it("has valid names, each once, within Roblox's 100 steps", function()
			local seen: { [string]: boolean } = {}
			for step = 1, OnboardingV4Rules.COUNT do
				local name = OnboardingV4Rules.name(step) :: string
				expect(TelemetryRules.validName(name)).to.equal(true)
				expect(seen[name]).to.equal(nil)
				seen[name] = true
			end
			expect(OnboardingV4Rules.COUNT).to.equal(85)
		end)

		it("asks for the quests in the order players get them", function()
			local last = 0
			for _, which in OnboardingV4Rules.PATH do
				if which.goal then
					local place = placeOf(which.goal)
					expect(place > last).to.equal(true)
					last = place
				end
			end
		end)

		it("has no step for a quest taken off the list", function()
			for _, which in OnboardingV4Rules.PATH do
				if which.goal then
					expect(GuideRules.GONE[which.goal]).to.equal(nil)
				end
			end
		end)

		it(
			"sends each quest once and in order when it pays the moment it is done (mainQuestPays)",
			function()
				local logged = loggedTo("first_recap_closed")
				expect(OnboardingV4Rules.paidWash(logged)).to.equal("cat1_paid")
				did(logged, OnboardingV4Rules.paidWash(logged) :: string)
				local last = OnboardingV4Rules.OPENING
				for place = BASE + 1, BASE + #GuideRules.EARLY_LIST + 1 do
					local quests = OnboardingV4Rules.quests({ at = place, count = 0 }, isOn)
					local due = OnboardingV4Rules.due(logged, {}, {}, quests, nil, nil)
					for _, step in due do
						expect(step).to.equal(last + 1)
						last = step
						logged[`onboarding_v4:{step}`] = true
					end
					-- paid now is counted now: the step of every quest behind the guide is sent, none ahead of it
					local at = OnboardingV4Rules.PATH[last - OnboardingV4Rules.OPENING + 1]
					if at and at.goal then
						expect(quests.passed[at.goal]).to.equal(nil)
					end
				end
				expect(last).to.equal(OnboardingV4Rules.COUNT)
			end
		)

		it("reads only states and windows the game has", function()
			local states = GuideRules.state({
				workers = {},
				tools = {},
				stations = {},
				builds = {},
				pets = {},
				indexClaims = {},
			})
			for _, which in OnboardingV4Rules.PATH do
				if which.state then
					expect(states[which.state]).to.equal(false)
				end
			end
			for _, name in OnboardingV4Rules.WINDOWS do
				expect(number(name) > 25).to.equal(true)
			end
		end)

		it("starts only for a brand new save that never began onboarding_v3", function()
			expect(OnboardingV4Rules.mayStart({}, true)).to.equal(true)
			expect(OnboardingV4Rules.mayStart({}, false)).to.equal(false)
			expect(OnboardingV4Rules.mayStart({ ["onboarding_v3:1"] = true }, true)).to.equal(false)
		end)

		it("counts the opening by onboarding_v3's rules, and no quest before step 25", function()
			local logged = loggedTo("cat_in_tub")
			expect(OnboardingV4Rules.due(logged, {}, {}, questsAt("wash1"), "scrubbed", false)).to.deepEqual({
				18,
			})
			expect(
				OnboardingV4Rules.due(
					logged,
					{ checkin_claimed = true },
					{ checkin = true },
					questsAt("wash1"),
					nil,
					nil
				)
			).to.deepEqual({})
			logged = loggedTo("first_coins")
			expect(OnboardingV4Rules.due(logged, {}, {}, questsAt("hireJo"), "recap_closed", true)).to.deepEqual({
				25,
				26,
			})
		end)

		it("goes on when the first recap's report was lost", function()
			local logged = loggedTo("first_coins")
			did(logged, "cat2_taken")
			expect(sent(logged, {}, questsAt("hireJo"))).to.equal("first_quest_paid")
		end)

		it("tells the ways to the first hire apart", function()
			local logged = loggedTo("first_recap_closed")
			expect(sent(logged, {}, questsAt("wash1", 2))).to.equal(nil) -- done, not paid
			expect(sent(logged, {}, questsAt("hireJo"))).to.equal("first_quest_paid")
			did(logged, "helpers_opened")
			expect(sent(logged, {}, questsAt("hireJo"))).to.equal("helpers_opened")
			did(logged, "hire_tapped")
			expect(sent(logged, {}, questsAt("hireJo"))).to.equal("hire_tapped")
			expect(sent(logged, { hireJo = true }, questsAt("hireJo"))).to.equal("helper_hired")
		end)

		it("never fills in a hire from what came after it, and sends that once hired", function()
			local logged = loggedTo("first_quest_paid")
			did(logged, "cat2_taken", "cat2_in_tub", "cat2_mud_off")
			local facts: { [string]: boolean } = { playGift = true, crate1 = true }
			expect(sent(logged, facts, questsAt("hireJo"))).to.equal(nil)
			facts.hireJo = true
			expect(sent(logged, facts, questsAt("playGift"))).to.equal("cat2_mud_off")
		end)

		it("follows the second and third cat, and nothing of the first", function()
			local logged = loggedTo("helper_hired")
			expect(OnboardingV4Rules.washStep(logged, "scrubbed", false)).to.equal(nil)
			expect(OnboardingV4Rules.paidWash(logged)).to.equal("cat1_paid")
			expect(OnboardingV4Rules.washStep(logged, "recap_closed", true)).to.equal(nil)
			-- a device's word before the server saw the cat taken
			expect(OnboardingV4Rules.washStep(logged, "foamed", true)).to.equal(nil)
			expect(OnboardingV4Rules.washStep(logged, "cat_taken", false)).to.equal("cat2_taken")
			did(logged, "cat2_taken")
			expect(OnboardingV4Rules.washStep(logged, "rinsed", true)).to.equal("cat2_rinsed")
			did(logged, "cat2_rinsed")
			expect(sent(logged, {}, questsAt("playGift"))).to.equal("cat2_rinsed")
			did(logged, OnboardingV4Rules.paidWash(logged) :: string)
			expect(OnboardingV4Rules.washStep(logged, "recap_closed", true)).to.equal(
				"cat2_recap_closed"
			)
			expect(OnboardingV4Rules.washStep(logged, "cat_taken", false)).to.equal("cat3_taken")
			expect(sent(logged, {}, questsAt("playGift"))).to.equal("cat2_paid")
			expect(OnboardingV4Rules.washedWord(logged)).to.equal("washed_2")
			for _ = 1, 9 do
				OnboardingV4Rules.paidWash(logged)
			end
			expect(OnboardingV4Rules.washedWord(logged)).to.equal("washed_5_up")
		end)

		it("counts a quest with a count when it is full, before its reward is paid", function()
			local logged = loggedTo("play_gift_taken")
			expect(sent(logged, {}, questsAt("shampooBuy"))).to.equal(nil)
			expect(sent(logged, {}, questsAt("shampooBuy", 1))).to.equal("shampoo_bought")
		end)

		it("counts a quest that is off as passed, so it is no wall", function()
			local logged = loggedTo("pet_with_helper")
			-- the town is off: the guide passed the Market quest over
			expect(sent(logged, {}, questsAt("seats1"))).to.equal("market_done")
			-- the shampoo quests are not in the list at all
			local usual = ON.shampooEarly
			ON.shampooEarly = false
			local quests = OnboardingV4Rules.quests({ at = BASE + 4, count = 0 }, isOn)
			expect(sent(loggedTo("play_gift_taken"), {}, quests)).to.equal("shampoo_bought")
			ON.shampooEarly = usual
		end)

		it("waits while the quests are not read, and remembers only known details", function()
			local logged = loggedTo("first_recap_closed")
			expect(sent(logged, { hireJo = true }, nil)).to.equal(nil)
			expect(OnboardingV4Rules.remember(logged, "helper_hired")).to.equal(false)
			expect(OnboardingV4Rules.remember(logged, "nonsense")).to.equal(false)
			expect(OnboardingV4Rules.remember({}, "hire_tapped")).to.equal(false) -- not in the funnel
			did(logged, "hire_tapped")
			expect(OnboardingV4Rules.remember(logged, "hire_tapped")).to.equal(false)
		end)

		it("logs the whole path to its end", function()
			local logged = loggedTo("first_recap_closed")
			local quests = OnboardingV4Rules.quests(
				{ at = BASE + #GuideRules.EARLY_LIST + 1, count = 0 },
				isOn
			)
			expect(OnboardingV4Rules.paidWash(logged)).to.equal("cat1_paid")
			did(logged, OnboardingV4Rules.paidWash(logged) :: string)
			expect(sent(logged, {}, quests)).to.equal("fourth_tub_built")
		end)
	end)
end
