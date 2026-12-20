--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local FirstLoudRules = require(Shared:WaitForChild("FirstLoudRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules")) :: any
	local GoalCardRules = require(Shared:WaitForChild("GoalCardRules")) :: any
	local ScrubFairRules = require(Shared:WaitForChild("ScrubFairRules")) :: any
	local ScrubSpotRules = require(Shared:WaitForChild("ScrubSpotRules")) :: any
	local ScrubRules = require(Shared:WaitForChild("ScrubRules")) :: any
	local WashPace = require(Shared:WaitForChild("WashPace")) :: any

	-- Sweeps straight across a patch WIDE studs wide and its margin, as ScrubController.rubAt counts them (the rub per
	-- step is capped at MAX_RUB_PER_STEP), until the patch clears. `mascot` is Suds.
	local WIDE = 0.6
	local function sweeps(on: boolean, mascot: boolean): number
		local reach = ScrubFairRules.reach(ScrubRules.SPONGE_RADIUS, true)
		local need = ScrubSpotRules.toClear(
			ScrubFairRules.toClear(WashPace.SLOW.rubToClear, true, reach, true),
			reach,
			WIDE,
			true
		)
		need = FirstLoudRules.scrubNeed(need, on, mascot)
		local across = WIDE + 2 * ScrubSpotRules.margin(reach)
		local state = ScrubRules.newState(1, 1)
		local count = 0
		while not state.cleared[1] and count < 1000 do
			count += 1
			local left = across
			while left > 0 and not state.cleared[1] do
				local step = math.min(left, 0.1)
				left -= step
				ScrubRules.rub(state, 1, step, need)
			end
		end
		return count
	end

	local function first(base: number)
		local list = if base == GuideRules.VARIETY_BASE then GuideRules.VARIETY else GuideRules.PATH
		for index, step in list do
			if step.id == FirstLoudRules.GOAL_ID then
				return base + index
			end
		end
		error("no first goal")
	end

	describe("FirstLoudRules (firstLoud, issue 3684)", function()
		it("Suds' patches need a third of the rubbing with the switch on", function()
			expect(FirstLoudRules.scrubNeed(1.5, true, true)).to.be.near(0.5, 1e-9)
			expect(FirstLoudRules.scrubNeed(1.5, false, true)).to.equal(1.5)
			expect(FirstLoudRules.scrubNeed(1.5, true, false)).to.equal(1.5)
		end)

		it("never makes a bad number worse", function()
			local nan = 0 / 0
			expect(
				FirstLoudRules.scrubNeed(nan, true, true)
					~= FirstLoudRules.scrubNeed(nan, true, true)
			).to.equal(true)
			expect(FirstLoudRules.scrubNeed(0, true, true)).to.equal(0)
		end)

		it(
			"replay: Suds' patch clears in about a third of the sweeps; customers unchanged",
			function()
				local usual = sweeps(false, true)
				local loud = sweeps(true, true)
				expect(usual >= 2).to.equal(true)
				expect(loud <= math.ceil(usual / FirstLoudRules.SCRUB)).to.equal(true)
				expect(sweeps(true, false)).to.equal(sweeps(false, false))
			end
		)

		it("the path's first goal is Wash 4 cats only with the switch on", function()
			for _, base in { GuideRules.PATH_BASE, GuideRules.VARIETY_BASE } do
				local at = first(base)
				local off = GuideRules.stepAt(at, false, false, false, false, false)
				local on = GuideRules.stepAt(at, false, false, false, false, true)
				expect(off.goal).to.equal(1)
				expect(on.goal).to.equal(FirstLoudRules.GOAL)
				expect(on.counts).to.equal("wash")
				expect(on.text).to.equal("Wash 4 cats")
			end
			-- the old STEPS list and every other step stay as they were
			expect(GuideRules.stepAt(1, false, false, false, false, true)).to.equal(
				GuideRules.STEPS[1]
			)
			local second = first(GuideRules.PATH_BASE) + 1
			expect(GuideRules.stepAt(second, false, false, false, false, true)).to.equal(
				GuideRules.stepAt(second, false, false, false, false, false)
			)
		end)

		it("stepNow reads the switch", function()
			local at = first(GuideRules.PATH_BASE)
			local function isOn(flag: string): boolean
				return flag == FirstLoudRules.FLAG
			end
			expect(GuideRules.stepNow(at, isOn).goal).to.equal(FirstLoudRules.GOAL)
		end)

		it("Suds' wash is the first goal's head start, never down, only on that goal", function()
			local id = FirstLoudRules.GOAL_ID
			expect(FirstLoudRules.headStart(0, id, true, true)).to.equal(1)
			expect(FirstLoudRules.headStart(2, id, true, true)).to.equal(2)
			expect(FirstLoudRules.headStart(0, id, false, true)).to.equal(0)
			expect(FirstLoudRules.headStart(0, id, true, false)).to.equal(0)
			expect(FirstLoudRules.headStart(0, "hireJo", true, true)).to.equal(0)
			expect(FirstLoudRules.headStart(0, nil, true, true)).to.equal(0)
		end)

		it("the card's bar opens 25 to 30 percent full", function()
			local at = first(GuideRules.PATH_BASE)
			local head = FirstLoudRules.headStart(0, FirstLoudRules.GOAL_ID, true, true)
			local line = GuideViewRules.line(at, head, false, false, false, false, false, true)
			expect(line.progress).to.equal("1 / 4")
			local fill = GoalCardRules.fill(line.progress, line.ready)
			expect(fill >= 0.25 and fill <= 0.3).to.equal(true)
			-- off: the one-go goal, an empty bar
			local off = GuideViewRules.line(at, 0, false, false, false, false, false, false)
			expect(off.progress).to.equal("0 / 1")
		end)

		it("a wash after the head start counts on from it", function()
			local isOn = function(flag: string): boolean
				return flag == FirstLoudRules.FLAG
			end
			local guide = { at = first(GuideRules.PATH_BASE), count = 0 }
			guide.count = FirstLoudRules.headStart(guide.count, FirstLoudRules.GOAL_ID, true, true)
			GuideRules.count(guide, { wash = 1 }, isOn)
			expect(guide.count).to.equal(2)
		end)
	end)
end
