--!strict
-- The funnel quest_steps_v1 (switch questSteps, issue 5135): its steps against the ten Main Quests, what fills in what,
-- and who is in it.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules")) :: any
	local QuestStepRules = require(Shared:WaitForChild("QuestStepRules")) :: any
	local TelemetryRules = require(Shared:WaitForChild("TelemetryRules")) :: any

	local function on(flag: string): boolean
		return flag ~= GuideRules.SMALL_FLAG
	end
	local STEPS, TEN, BASE = QuestStepRules.STEPS, GuideRules.TEN, GuideRules.TEN_BASE

	local function send(logged: { [string]: boolean }, place: number, finished: number?): string
		local names = {}
		for _, index in QuestStepRules.due(logged, place, finished or place) do
			logged[QuestStepRules.key(index)] = true
			table.insert(names, STEPS[index].name)
		end
		return table.concat(names, ",")
	end
	-- a save that sent every step up to `name`
	local function upTo(name: string): { [string]: boolean }
		local logged: { [string]: boolean } = {}
		for index, which in STEPS do
			logged[QuestStepRules.key(index)] = true
			if which.name == name then
				return logged
			end
		end
		error(`no step {name}`)
	end

	describe("QuestStepRules (questSteps, issue 5135)", function()
		it("follows the ten in order: shown first, finished last, each once", function()
			local seen: { [string]: boolean } = {}
			local quest = 1
			for index, which in STEPS do
				expect(TelemetryRules.validName(which.name)).to.equal(true)
				expect(seen[which.name]).to.equal(nil)
				seen[which.name] = true
				expect(which.quest).to.equal(quest)
				if which.kind == "goal" then
					expect(STEPS[index + 1].kind).to.equal(if quest < #TEN then "shown" else "mark")
					quest += 1
				end
			end
			expect(quest).to.equal(#TEN + 1)
			expect(#STEPS).to.equal(45)
		end)

		it("has the window Go opens for every quest but the wash", function()
			for place, quest in TEN do
				local windows = QuestStepRules.WINDOWS[quest.id]
				local has = false
				for _, which in STEPS do
					has = has or (which.quest == place and which.kind == "window")
				end
				expect(has).to.equal(windows ~= nil)
				if quest.id == "wash1" then
					expect(windows).to.equal(nil)
				elseif quest.id ~= "visitStall" then -- the Market is walked to
					local go = GuideViewRules.go(quest.id, on).window
					expect(table.find(windows, go) ~= nil).to.equal(true)
				end
			end
		end)

		it("has a coins step for each build, and only there", function()
			for place, quest in TEN do
				local has = false
				for _, which in STEPS do
					has = has or (which.quest == place and which.kind == "coins")
				end
				expect(has).to.equal(quest.build ~= nil)
			end
		end)

		it("takes new saves on their first quest only", function()
			expect(QuestStepRules.follows({}, BASE + 1, true)).to.equal(true)
			expect(QuestStepRules.follows({}, BASE + 1, false)).to.equal(false)
			expect(QuestStepRules.follows({}, BASE + 2, true)).to.equal(false)
			expect(QuestStepRules.follows({}, GuideRules.VARIETY_BASE + 1, true)).to.equal(false)
			expect(QuestStepRules.follows({ ["goals_v3:1"] = true }, BASE + 1, true)).to.equal(
				false
			)
			local logged = upTo("q4_shown")
			expect(QuestStepRules.follows(logged, BASE + 4, true)).to.equal(true)
			expect(QuestStepRules.follows(upTo("final_scene_seen"), BASE + 11, true)).to.equal(
				false
			)
		end)

		it("sends a detail as it happens and fills in the ones before it", function()
			local logged: { [string]: boolean } = {}
			expect(send(logged, 1)).to.equal("first_quest_shown")
			QuestStepRules.remember(logged, 1, "q1_cat_taken")
			expect(send(logged, 1)).to.equal("q1_cat_taken")
			QuestStepRules.remember(logged, 1, "q1_mud_off")
			expect(send(logged, 1)).to.equal("q1_cat_in_tub,q1_mud_off")
			expect(send(logged, 1)).to.equal("")
		end)

		it("counts a finished quest before its pay, and the next one shown after it", function()
			local logged = upTo("q2_hire_tapped")
			expect(send(logged, 2, 3)).to.equal("q2_done_hire_jo")
			expect(send(logged, 3, 3)).to.equal("q3_shown")
		end)

		it("never fills in a quest that is not finished", function()
			local logged = upTo("q4_shown")
			logged["quest_steps_v1:did_q5_daily_opened"] = true
			expect(send(logged, 4)).to.equal("")
		end)

		it(
			"takes a detail only for the quest on the card, and none before the funnel began",
			function()
				local logged = upTo("q3_shown")
				QuestStepRules.remember(logged, 3, "q2_hire_tapped")
				QuestStepRules.remember(logged, 3, "q4_build_opened")
				expect(logged["quest_steps_v1:did_q2_hire_tapped"]).to.equal(nil)
				expect(logged["quest_steps_v1:did_q4_build_opened"]).to.equal(nil)
				local new: { [string]: boolean } = {}
				QuestStepRules.remember(new, 1, "q1_cat_taken")
				expect(next(new)).to.equal(nil)
			end
		)

		it("counts the Build window only once the coins are there", function()
			local logged = upTo("q9_shown")
			QuestStepRules.rememberKind(logged, 9, "window")
			expect(send(logged, 9)).to.equal("")
			QuestStepRules.rememberKind(logged, 9, "coins")
			expect(send(logged, 9)).to.equal("q9_enough_coins")
			QuestStepRules.rememberKind(logged, 9, "window")
			expect(send(logged, 9)).to.equal("q9_build_opened")
			-- quest 3 has no coins step: its window counts at once
			local shampoo = upTo("q3_shown")
			QuestStepRules.rememberKind(shampoo, 3, "window")
			expect(send(shampoo, 3)).to.equal("q3_supplies_opened")
		end)

		it("counts both crate windows, and a build only with its price", function()
			expect(table.concat(QuestStepRules.WINDOWS.crate1, ",")).to.equal("CrateShelf,Crate")
			local BuildRules = require(Shared:WaitForChild("BuildRules")) :: any
			for place, quest in TEN do
				if quest.build then
					local price = BuildRules.item(quest.build, on).price or 0
					expect(QuestStepRules.enough(place, price, on)).to.equal(true)
					expect(QuestStepRules.enough(place, price - 1, on)).to.equal(false)
				else
					expect(QuestStepRules.enough(place, 0, on)).to.equal(true)
				end
			end
		end)

		it("ends with the final scene", function()
			local logged = upTo("q10_done_cat_hotel")
			expect(send(logged, 11)).to.equal("")
			QuestStepRules.remember(logged, 11, "final_scene_seen")
			expect(send(logged, 11)).to.equal("final_scene_seen")
		end)
	end)
end
