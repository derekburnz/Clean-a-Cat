--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoalFunnelRules = require(Shared:WaitForChild("GoalFunnelRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules")) :: any
	local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules")) :: any

	local BASE = GuideRules.VARIETY_BASE

	-- what dev runs: every goal switch on, guideSmall aside
	local function on(flag: string): boolean
		return flag ~= GuideRules.SMALL_FLAG and flag ~= "questTen" -- (questTen) the older lists
	end
	local function without(off: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= off and on(flag)
		end
	end
	local before = without("shampooEarly")

	-- the goals a player gets, in order
	local function shown(isOn: (string) -> boolean): { string }
		local ids: { string } = {}
		for index = 1, #GuideRules.VARIETY do
			local goal = GuideRules.stepNow(BASE + index, isOn)
			if GuideRules.available(goal, isOn) then
				table.insert(ids, goal.id)
			end
		end
		return ids
	end
	local function placeNow(id: string, isOn: (string) -> boolean): number
		for index = 1, #GuideRules.VARIETY do
			if GuideRules.stepNow(BASE + index, isOn).id == id then
				return index
			end
		end
		error(`no goal {id}`)
	end

	describe("shampooEarly (issue 4293)", function()
		it("puts buying and using shampoo right after the play gift, before any build", function()
			expect(table.concat(shown(on), ",")).to.equal(
				"wash1,hireJo,playGift,shampooBuy,shampoo1,sponge2,secondTub,checkin,indexClaim,crate1,petJo,"
					.. "visitStall,seats1,counter1,findGift,joLevel2,spaTier2,hotel,thirdTub,hireSam,wash20,"
					.. "counter2,seats2,spaTier3,fourthTub,garden"
			)
		end)

		it("keeps the length and every place from Open 1 crate on", function()
			expect(#GuideRules.EARLY_LIST).to.equal(#GuideRules.VARIETY)
			for index = 1, #GuideRules.VARIETY do
				if index <= 3 or index >= 15 then
					expect(GuideRules.EARLY_LIST[index]).to.equal(GuideRules.VARIETY[index])
				end
			end
		end)

		it(
			"changes nothing without its switch, the shampoo goal, supplies or the visitor removal",
			function()
				for _, flag in { "shampooEarly", "shampooGoal", "spaSupplies", "visitorGoalGone" } do
					local isOn = without(flag)
					expect(ShampooGoalRules.early(isOn)).to.equal(false)
					expect(GuideRules.stepNow(BASE + 4, isOn).id).to.equal("sponge2")
				end
				-- the list with no variety goals keeps its order
				expect(GuideRules.stepNow(GuideRules.PATH_BASE + 4, on).id).to.equal("sponge2")
			end
		)

		it("the buy goal counts only a pack bought in the Supplies tab", function()
			local guide = { at = BASE + placeNow("shampooBuy", on), count = 0 }
			expect(GuideRules.count(guide, { wash = 1, any = 1, shampoo = 1 }, on)).to.equal(false)
			expect(GuideRules.ready(guide, {}, on)).to.equal(false)
			expect(GuideRules.count(guide, { shampooBuy = 1 }, on)).to.equal(true)
			expect(GuideRules.ready(guide, {}, on)).to.equal(true)
			expect(GuideRules.claim(guide, {}, on).id).to.equal("shampooBuy")
			expect(GuideRules.stepNow(guide.at, on).id).to.equal("shampoo1")
		end)

		it("leads to Buy whatever is held, or to a cat while the coins are short", function()
			local function reader(coins: number): (string) -> any
				return function(name: string): any
					return ({ Coins = coins, Supplies = "BubbleShampoo:3" } :: any)[name]
				end
			end
			expect(ShampooGoalRules.stageFor("shampooBuy", reader(360), on)).to.equal("buy")
			expect(ShampooGoalRules.stageFor("shampooBuy", reader(359), on)).to.equal("earn")
			expect(ShampooGoalRules.stageFor("shampooBuy", reader(360), before)).to.equal(nil)
			expect(GuideViewRules.go("shampooBuy", on).window).to.equal("Supplies")
			expect(GuideViewRules.target("shampooBuy").supply).to.equal("BubbleShampoo")
		end)

		it("a save part way as the switch goes on repeats at most its last two goals", function()
			-- every goal before the place is done, as a save that walked there
			for index = 1, #GuideRules.VARIETY do
				local state: { [string]: boolean } = {}
				for earlier = 1, index - 1 do
					state[GuideRules.stepNow(BASE + earlier, before).id] = true
				end
				local guide = { at = BASE + index, count = 0 }
				local again = 0
				while GuideRules.ready(guide, state, on) do
					GuideRules.claim(guide, state, on)
					again += 1
				end
				expect(again <= 2).to.equal(true)
				-- and it lands on a goal still to do
				local now = GuideRules.stepNow(guide.at, on)
				expect(GuideRules.available(now, on)).to.equal(true)
				expect(state[now.id]).to.equal(nil)
			end
		end)

		it("draws the card with the new order and count", function()
			local function line(place: number): any
				return GuideViewRules.line(
					BASE + place,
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
					true,
					true
				)
			end
			expect(line(4).text).to.equal("Buy Bubble Shampoo")
			expect(line(4).progress).to.equal("0 / 1")
			expect(line(5).text).to.equal("Use Bubble Shampoo on a cat")
			local at, total = GuideRules.counted(GuideRules.EARLY_LIST, #GuideRules.EARLY_LIST, on)
			expect(at).to.equal(26)
			expect(total).to.equal(26)
		end)

		-- Red here means the goals changed. A funnel that has sent on live is never edited: the new list gets a new name.
		local plans: { [string]: (string) -> boolean } =
			{ goals_v2 = without("crateGoalGone"), goals_v3 = on }
		for name, isOn in plans do
			it(`sends its own funnel, {name}, one step a goal in the same order`, function()
				local funnel, steps = GoalFunnelRules.plan(isOn)
				expect(funnel).to.equal(name)
				local ids = shown(isOn)
				if name == "goals_v3" then
					expect(table.remove(ids)).to.equal("garden") -- never offered beside the hotel wing (issue 4612)
				end
				expect(#steps).to.equal(#ids + 1)
				for index, id in ids do
					expect(steps[index + 1].goal).to.equal(id)
				end
				-- a save walking the whole list sends every step once, in order
				local logged: { [string]: boolean } = {}
				local sent: { number } = {}
				local guide = { at = BASE + 1, count = 0 }
				for _ = 1, #ids + 1 do
					for _, step in GoalFunnelRules.due(logged, guide.at, true, isOn) do
						logged[GoalFunnelRules.key(step, funnel)] = true
						table.insert(sent, step)
					end
					guide.at += 1
					GuideRules.ready(guide, {}, isOn) -- past the goals off the track
				end
				expect(#sent).to.equal(#steps)
				for index, step in sent do
					expect(step).to.equal(index)
				end
				-- a save already past its first goal does not start it
				expect(#GoalFunnelRules.due({}, BASE + 6, true, isOn)).to.equal(0)
			end)
		end

		it("keeps goals_v1 without the early shampoo goals, crate goal gone or not", function()
			expect((GoalFunnelRules.plan(before))).to.equal("goals_v1")
		end)

		it("a save part way through goals_v2 never mixes into goals_v3 (issue 4592)", function()
			local logged: { [string]: boolean } = {}
			for step = 1, 12 do
				logged[GoalFunnelRules.key(step, "goals_v2")] = true
			end
			for place = 2, #GuideRules.VARIETY + 1 do
				expect(#GoalFunnelRules.due(logged, BASE + place, true, on)).to.equal(0)
			end
			local v2, v3 = GoalFunnelRules.V2_STEPS, GoalFunnelRules.V3_STEPS
			expect(#v3).to.equal(#v2 - 2) -- without open_more_crates and start_garden
			expect(v3[16].name).to.equal("find_your_gift")
			for _, step in v3 do
				expect(step.name).never.to.equal("open_more_crates")
			end
		end)
	end)
end
