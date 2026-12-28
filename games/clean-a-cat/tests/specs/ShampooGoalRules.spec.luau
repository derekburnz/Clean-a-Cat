--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoalFunnelRules = require(Shared:WaitForChild("GoalFunnelRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules")) :: any
	local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules")) :: any

	local function reader(values: { [string]: any }): (string) -> any
		return function(name: string): any
			return values[name]
		end
	end
	local function on(flag: string): boolean
		return flag ~= "shampooEarly" and flag ~= "questTen" -- (issue 4293) its other order is in ShampooEarly.spec
	end
	local function off(_: string): boolean
		return false
	end
	-- every switch but the goal's own
	local function before(flag: string): boolean
		return flag ~= ShampooGoalRules.FLAG
	end
	-- the goal's switch with the supplies off
	local function noSupplies(flag: string): boolean
		return flag ~= "spaSupplies"
	end
	local function place(list: { { id: string } }): number
		for index, which in list do
			if which.id == ShampooGoalRules.IN_PLACE_OF then
				return index
			end
		end
		error("no Wash 5 cats")
	end

	describe("ShampooGoalRules (shampooGoal, issue 4167)", function()
		it("stands in the brush goal's place on both lists, and nothing else moves", function()
			for _, list in
				{
					{ base = GuideRules.PATH_BASE, steps = GuideRules.PATH },
					{ base = GuideRules.VARIETY_BASE, steps = GuideRules.VARIETY },
				}
			do
				local at = list.base + place(list.steps)
				expect(GuideRules.stepNow(at, before).id).to.equal("brush2")
				local goal = GuideRules.stepNow(at, on)
				expect(goal.id).to.equal("shampoo1")
				expect(goal.text).to.equal("Use Bubble Shampoo on a cat")
				expect(goal.goal).to.equal(1)
				expect(goal.counts).to.equal("shampoo")
				expect(goal.picture).to.equal("SupplyShampoo")
				expect(goal.coins >= GuideRules.stepNow(at, before).coins).to.equal(true)
				for index = 1, #list.steps do
					if index ~= place(list.steps) then
						expect(GuideRules.stepNow(list.base + index, on).id).to.equal(
							GuideRules.stepNow(list.base + index, before).id
						)
					end
				end
			end
			-- the old list before the spa tiers has no such place
			for index = 1, #GuideRules.STEPS do
				expect(GuideRules.stepNow(index, on).id).never.to.equal("shampoo1")
			end
		end)

		it("keeps the old goal with the supplies off or the switch off", function()
			local at = GuideRules.PATH_BASE + place(GuideRules.PATH)
			expect(GuideRules.stepNow(at, noSupplies).id).to.equal("brush2")
			expect(GuideRules.stepNow(at, off).id).to.equal("wash5")
			expect(ShampooGoalRules.on(noSupplies)).to.equal(false)
			expect(ShampooGoalRules.on(on)).to.equal(true)
		end)

		it("counts only a wash that spent a Bubble Shampoo use", function()
			local at = GuideRules.VARIETY_BASE + place(GuideRules.VARIETY)
			local guide = { at = at, count = 0 }
			-- a plain hand wash, a helper's wash, a crate: nothing
			expect(GuideRules.count(guide, { wash = 1, any = 1, shampoo = 0 }, on)).to.equal(false)
			expect(GuideRules.count(guide, { any = 1 }, on)).to.equal(false)
			expect(GuideRules.count(guide, { crate = 1 }, on)).to.equal(false)
			expect(GuideRules.ready(guide, {}, on)).to.equal(false)
			-- owning the Pro Brush or the shampoo does not finish it
			expect(GuideRules.ready(guide, { brush2 = true, shampoo1 = true }, on)).to.equal(false)
			expect(#GuideRules.settle(guide, { brush2 = true }, on)).to.equal(0)
			expect(guide.at).to.equal(at)
			-- the wash with shampoo on it
			expect(GuideRules.count(guide, { wash = 1, any = 1, shampoo = 1 }, on)).to.equal(true)
			expect(GuideRules.ready(guide, {}, on)).to.equal(true)
			local paid = GuideRules.claim(guide, {}, on)
			expect(paid.id).to.equal("shampoo1")
			expect(paid.coins).to.equal(ShampooGoalRules.COINS)
			expect(guide.at).to.equal(at + 1)
		end)

		it("tops the coins up to one pack for a save with no shampoo", function()
			expect(ShampooGoalRules.price(on)).to.equal(360) -- supplyShop: three times 120
			expect(ShampooGoalRules.price(off)).to.equal(120)
			expect(ShampooGoalRules.topUp(0, 0, 360)).to.equal(360)
			expect(ShampooGoalRules.topUp(100, 0, 360)).to.equal(260)
			expect(ShampooGoalRules.topUp(99.5, 0, 360)).to.equal(261)
			expect(ShampooGoalRules.topUp(360, 0, 360)).to.equal(0)
			expect(ShampooGoalRules.topUp(5000, 0, 360)).to.equal(0)
			-- some held already: nothing to buy
			expect(ShampooGoalRules.topUp(0, 2, 360)).to.equal(0)
			-- a damaged value gives nothing
			expect(ShampooGoalRules.topUp(nil, 0, 360)).to.equal(0)
			expect(ShampooGoalRules.topUp(0 / 0, 0, 360)).to.equal(0)
			expect(ShampooGoalRules.topUp(0, 0, 0)).to.equal(0)
			expect(ShampooGoalRules.giftText(260)).to.equal("Gift: +260 coins for Bubble Shampoo")
		end)

		it("leads through Buy, Use and the cat", function()
			local stage = ShampooGoalRules.stage
			expect(stage(reader({ Coins = 360, Supplies = "" }), on)).to.equal("buy")
			expect(stage(reader({ Coins = 359, Supplies = "" }), on)).to.equal("earn")
			expect(stage(reader({ Supplies = "SpeedySoap:3" }), on)).to.equal("earn")
			expect(stage(reader({ Coins = 0, Supplies = "BubbleShampoo:10" }), on)).to.equal("use")
			expect(stage(
				reader({
					Supplies = "BubbleShampoo:10,SpeedySoap:1",
					SupplyReady = "SpeedySoap",
				}),
				on
			)).to.equal("use")
			expect(
				stage(reader({ Supplies = "BubbleShampoo:10", SupplyReady = "BubbleShampoo" }), on)
			).to.equal("cat")
			expect(stage(
				reader({
					Supplies = "BubbleShampoo:1,SpeedySoap:1",
					SupplyReady = "BubbleShampoo,SpeedySoap",
				}),
				on
			)).to.equal("cat")
			-- ready words left over with none held: nothing to use
			expect(stage(reader({ Coins = 400, SupplyReady = "BubbleShampoo" }), on)).to.equal(
				"buy"
			)
			expect(ShampooGoalRules.button("buy")).to.equal("Buy")
			expect(ShampooGoalRules.button("use")).to.equal("Use")
			expect(ShampooGoalRules.button("cat")).to.equal(nil)
			expect(ShampooGoalRules.button("earn")).to.equal(nil)
			expect(ShampooGoalRules.button(nil)).to.equal(nil)
		end)

		it("gives a stage only for its own goal with the switch on", function()
			local get = reader({ Coins = 500 })
			expect(ShampooGoalRules.stageFor("shampoo1", get, on)).to.equal("buy")
			expect(ShampooGoalRules.stageFor("brush2", get, on)).to.equal(nil)
			expect(ShampooGoalRules.stageFor(nil, get, on)).to.equal(nil)
			expect(ShampooGoalRules.stageFor("shampoo1", get, before)).to.equal(nil)
			expect(ShampooGoalRules.stageFor("shampoo1", get, noSupplies)).to.equal(nil)
		end)

		it("Go opens the Supplies tab on the Bubble Shampoo row", function()
			local where = GuideViewRules.go("shampoo1", on)
			expect(where.window).to.equal("Supplies")
			expect(where.spot).to.equal("line")
			expect(GuideViewRules.target("shampoo1").supply).to.equal("BubbleShampoo")
		end)

		it("draws the goal card's line", function()
			local at = GuideRules.VARIETY_BASE + place(GuideRules.VARIETY)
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
				true
			)
			expect(line.id).to.equal("shampoo1")
			expect(line.text).to.equal("Use Bubble Shampoo on a cat")
			expect(line.picture).to.equal("SupplyShampoo")
			expect(line.progress).to.equal("0 / 1")
			expect(line.reward).to.equal(`+{ShampooGoalRules.COINS}`)
			local brush = GuideViewRules.line(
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
				false
			)
			expect(brush.id).to.equal("brush2")
		end)

		it("the goals funnel counts it as the step of its place", function()
			local at = GuideRules.VARIETY_BASE + place(GuideRules.VARIETY)
			local step: number? = nil
			for index, which in GoalFunnelRules.STEPS do
				if which.goal == "brush2" then
					step = index
				end
			end
			assert(step, "no brush step in the funnel")
			local logged: { [string]: boolean } = {}
			for index = 1, step - 1 do
				logged[GoalFunnelRules.key(index)] = true
			end
			-- on the shampoo goal: its step is not due yet; past it: due
			expect(#GoalFunnelRules.due(logged, at, true, on)).to.equal(0)
			local due = GoalFunnelRules.due(logged, at + 1, true, on)
			expect(due[1]).to.equal(step)
		end)
	end)
end
