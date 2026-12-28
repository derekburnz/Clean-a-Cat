--!strict
-- The Main Quest in ten quests (switch questTen, issue 4759; docs/design/clean-a-cat/features/main-quest-ten.md): the
-- list, where a save on an old list lands and that nothing is paid twice, the way back, Go, and the funnel goals_v4.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoalFunnelRules = require(Shared:WaitForChild("GoalFunnelRules")) :: any
	local GuideRules = require(Shared:WaitForChild("GuideRules")) :: any
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules")) :: any
	local OnboardingV4Rules = require(Shared:WaitForChild("OnboardingV4Rules")) :: any
	local QuestArrowRules = require(Shared:WaitForChild("QuestArrowRules")) :: any
	local ShampooFirstRules = require(Shared:WaitForChild("ShampooFirstRules")) :: any
	local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules")) :: any
	local SupplyRules = require(Shared:WaitForChild("SupplyRules")) :: any
	local Wallet = require(Shared:WaitForChild("Wallet")) :: any

	local TEN, BASE = GuideRules.TEN, GuideRules.TEN_BASE
	type IsOn = (string) -> boolean

	-- what dev runs with questTen on, and the same with it off
	local function on(flag: string): boolean
		return flag ~= GuideRules.SMALL_FLAG
	end
	local function but(...: string): IsOn
		local off = { ... }
		return function(flag: string): boolean
			return on(flag) and table.find(off, flag) == nil
		end
	end
	local before = but("questTen")

	local function placeOf(id: string, isOn: IsOn): number
		local base = GuideRules.baseFor(isOn)
		for index = 1, #(GuideRules.listNow(base + 1, isOn)) do
			if GuideRules.stepNow(base + index, isOn).id == id then
				return base + index
			end
		end
		error(`no quest {id}`)
	end

	-- where a save on the old quest `id` lands: the place among the ten, 11 past them
	local function lands(
		id: string,
		state: { [string]: boolean }?,
		count: number?
	): (number, number)
		local guide = { at = placeOf(id, before), count = count or 0 }
		expect(GuideRules.follow(guide, BASE, on, state)).to.equal(true)
		return guide.at - BASE, guide.count
	end

	local function owned(changes: { [string]: any }?): any
		local save: any = {
			workers = {},
			tools = {},
			stations = {},
			builds = {},
			pets = {},
			indexClaims = {},
			playGifts = {},
		}
		for key, value in changes or {} do
			save[key] = value
		end
		return save
	end

	describe("the ten quests (questTen, issue 4759)", function()
		it("are the spec's, in its order, with its words and pay", function()
			local got = {}
			for _, step in TEN do
				table.insert(got, `{step.id}|{step.text}|{step.goal}|{step.coins}`)
			end
			expect(table.concat(got, "\n")).to.equal(table.concat({
				"wash1|Wash 2 cats|2|25",
				"hireJo|Hire Jo|1|60",
				"shampooUse|Use Bubble Shampoo|1|50",
				"secondTub|Build a Second Tub|1|30",
				"checkin|Claim a Daily gift|1|50",
				"crate1|Open a crate|1|50",
				"petJo|Give Jo a pet|1|60",
				"visitStall|Get a Market gift|1|100",
				"spaTier2|Reach Spa Level 2|1|200",
				"hotel|Open the Cat Hotel|1|200",
			}, "\n"))
		end)

		it("fit the card, and only the first asks for a wash", function()
			for index, step in TEN do
				expect(#step.text <= 18).to.equal(true)
				expect(#string.split(step.text, " ") <= 4).to.equal(true)
				expect(step.counts ~= nil).to.equal(index == 1)
			end
		end)

		it("read the same whatever the other goal switches say", function()
			for index, step in TEN do
				expect(GuideRules.stepNow(BASE + index, on)).to.equal(step)
				expect(GuideRules.stepNow(BASE + index, function(_flag)
					return true
				end)).to.equal(step)
				expect(GuideRules.stepNow(BASE + index, function(_flag)
					return false
				end)).to.equal(step)
			end
		end)

		it("are the list only with the switch and the spa levels on", function()
			expect(GuideRules.baseFor(on)).to.equal(BASE)
			expect(GuideRules.baseFor(before)).to.equal(GuideRules.VARIETY_BASE)
			expect(GuideRules.baseFor(but("goalPath", "spaTiers"))).to.equal(0)
		end)

		it("have nothing after them, with goalEnd or without", function()
			for _, isOn in { on, but("goalEnd") } do
				local guide = { at = BASE + #TEN + 1, count = 0 }
				local after = GuideRules.stepNow(guide.at, isOn)
				expect(GuideRules.ended(after, isOn)).to.equal(true)
				expect(GuideRules.count(guide, { wash = 9, any = 9 }, isOn)).to.equal(false)
				expect(GuideRules.ready(guide, {}, isOn)).to.equal(false)
				expect(guide.at).to.equal(BASE + #TEN + 1)
			end
			expect(
				GuideViewRules.line(
					BASE + #TEN + 1,
					0,
					false,
					nil,
					false,
					false,
					false,
					false,
					false
				)
			).to.equal(nil)
		end)

		it("show as 1 to 10 of 10", function()
			for index, step in TEN do
				local line = GuideViewRules.line(BASE + index, 0)
				expect(line.text).to.equal(step.text)
				expect(line.reward).to.equal(`+{step.coins}`)
				expect(line.place).to.equal(index)
				expect(line.total).to.equal(10)
			end
		end)

		it("are paid once each, in order", function()
			local guide = GuideRules.new(BASE)
			guide.count = 2
			local state = GuideRules.state(owned({
				workers = { Jo = { level = 1 } },
				stations = { SecondTub = true, SpaTier2 = true, CatHotel = true },
				pets = { { star = 1, slot = "Jo1" } },
				checkin = { lastDay = 1 },
				supplies = { [SupplyRules.SHAMPOO] = 10 },
				supplyReady = SupplyRules.SHAMPOO,
			}))
			state.visitStall = true
			local coins = 0
			for index = 1, #TEN do
				local step = GuideRules.claim(guide, state, on)
				expect(step).to.equal(TEN[index])
				coins += step.coins
			end
			expect(coins).to.equal(825)
			expect(GuideRules.claim(guide, state, on)).to.equal(nil)
		end)

		it("wait for the hotel to stand, not for its start", function()
			local guide = { at = BASE + 10, count = 0 }
			local started = GuideRules.state(owned({ builds = { { item = "CatHotel" } } }))
			expect(started.hotel).to.equal(true) -- the older lists
			expect(GuideRules.ready(guide, started, on)).to.equal(false)
			local built = GuideRules.state(owned({ stations = { CatHotel = true } }))
			expect(GuideRules.ready(guide, built, on)).to.equal(true)
			local old = GuideRules.state(owned({ expansionUnlocked = true }))
			expect(GuideRules.ready(guide, old, on)).to.equal(true)
		end)
	end)

	describe("Use Bubble Shampoo (questTen)", function()
		local function used(changes: { [string]: any }): boolean
			return GuideRules.state(owned(changes)).shampooUse == true
		end

		it("is done when Use is pressed, or when a first pack is used up", function()
			local ten = { [SupplyRules.SHAMPOO] = 10 }
			expect(used({})).to.equal(false)
			expect(used({ supplies = ten, supplyReady = "" })).to.equal(false)
			expect(used({ supplies = ten, supplyReady = "", shampooFirst = true })).to.equal(false)
			expect(used({ supplies = ten, supplyReady = SupplyRules.SHAMPOO })).to.equal(true)
			expect(used({ supplies = {}, supplyReady = SupplyRules.SHAMPOO })).to.equal(false)
			expect(used({ supplies = {}, supplyReady = "", shampooFirst = true })).to.equal(true)
		end)

		it("has the cheap first pack until it is done", function()
			for place = 1, 3 do
				local save = { guide = { at = BASE + place, count = 0 } }
				expect(ShampooFirstRules.due(save, on)).to.equal(true)
			end
			expect(ShampooFirstRules.due({ guide = { at = BASE + 4, count = 0 } }, on)).to.equal(
				false
			)
			expect(ShampooFirstRules.due({}, on)).to.equal(true) -- a new save
			expect(ShampooFirstRules.due({ shampooFirst = true }, on)).to.equal(false)
		end)

		it("leads to Buy, then to Use, and never to a cat", function()
			local held, ready = "", nil :: string?
			local function get(name: string): unknown
				if name == SupplyRules.ATTRIBUTE then
					return held
				elseif name == SupplyRules.READY_ATTRIBUTE then
					return ready
				elseif name == Wallet.ATTRIBUTE then
					return 85
				elseif name == SupplyRules.FIRST_ATTRIBUTE then
					return true
				elseif name == GuideRules.AT_ATTRIBUTE then
					return BASE + 3
				end
				return nil
			end
			local function button(): string?
				return ShampooGoalRules.button(ShampooGoalRules.stageFor("shampooUse", get, on))
			end
			expect(button()).to.equal("Buy")
			expect(QuestArrowRules.goMayPoint(get, on)).to.equal(false)
			held = `{SupplyRules.SHAMPOO}:10`
			expect(button()).to.equal("Use")
			ready = SupplyRules.SHAMPOO
			expect(button()).to.equal("Use")
			expect(QuestArrowRules.wantsCat(get, on)).to.equal(false)
		end)
	end)

	describe("Go (questTen)", function()
		it("leads each quest to its own place", function()
			local want = {
				wash1 = "line",
				hireJo = "Helpers Jo Hire",
				shampooUse = `Supplies {SupplyRules.SHAMPOO}`,
				secondTub = "Build SecondTub",
				checkin = "Checkin",
				crate1 = "Crate",
				petJo = "Pets Jo1",
				visitStall = "stand:Stall",
				spaTier2 = "Build SpaTier2",
				hotel = "Build CatHotel",
			}
			for _, step in TEN do
				local where = GuideViewRules.go(step.id, on)
				local target = GuideViewRules.target(step.id) or {}
				local words = { where.window or where.spot }
				for _, key in { "helper", "button", "supply", "row", "slot" } do
					table.insert(words, target[key])
				end
				expect(table.concat(words, " ")).to.equal((want :: any)[step.id])
			end
		end)
	end)

	describe("a save from an old list (questTen)", function()
		it("lands where the spec's table says", function()
			local want: { [string]: number } = {
				wash1 = 1,
				hireJo = 2,
				playGift = 3,
				shampooBuy = 3,
				shampoo1 = 3,
				sponge2 = 4,
				secondTub = 4,
				checkin = 5,
				indexClaim = 6,
				crate1 = 6,
				petJo = 7,
				visitStall = 8,
				seats1 = 9,
				counter1 = 9,
				findGift = 9,
				joLevel2 = 9,
				spaTier2 = 9,
				hotel = 10,
				thirdTub = 11,
				hireSam = 11,
				spaTier3 = 11,
				fourthTub = 11,
			}
			for id, place in want do
				local got = lands(id)
				if got ~= place then
					error(`{id} lands on {got}, not {place}`)
				end
			end
		end)

		it("keeps the count of the first quest and no other", function()
			local place, count = lands("wash1", nil, 1)
			expect(place).to.equal(1)
			expect(count).to.equal(1)
			local _, other = lands("wash20", nil, 3)
			expect(other).to.equal(0)
		end)

		it("passes what is done already, up to the first that is not", function()
			-- on "Buy Bubble Soap" with the tub and a daily gift, and a pet for Jo ahead of its turn
			local state = { secondTub = true, checkin = true, petJo = true }
			expect((lands("sponge2", state))).to.equal(6)
			expect((lands("spaTier2", { spaTier2 = true, hotelBuilt = true }))).to.equal(11)
			expect((lands("spaTier2", { spaTier2 = true, hotel = true }))).to.equal(10) -- still being built
		end)

		it("past the old end sees nothing", function()
			for more = 1, 3 do
				local guide =
					{ at = GuideRules.VARIETY_BASE + #GuideRules.EARLY_LIST + more, count = 4 }
				GuideRules.follow(guide, BASE, on, {})
				expect(guide.at).to.equal(BASE + 11)
				expect(guide.count).to.equal(0)
			end
			local first = { at = #GuideRules.STEPS + 1, count = 0 }
			GuideRules.follow(first, BASE, on, {})
			expect(first.at).to.equal(BASE + 11)
		end)

		it("is never asked again for a quest its old list is past, in any order of it", function()
			local orders = {
				before,
				but("questTen", "shampooEarly"),
				but("questTen", "goalPace"),
				but("questTen", "indexEarly"),
				but("questTen", "shampooGoal"),
				but("questTen", "goalVariety"),
				but("questTen", "goalPath", "spaTiers"),
			}
			for _, old in orders do
				local base = GuideRules.baseFor(old)
				local list = GuideRules.listNow(base + 1, old)
				local function new(flag: string): boolean
					return flag == "questTen" or flag == "spaTiers" or old(flag)
				end
				for place = 1, #list + 1 do
					local paid = {}
					for index = 1, place - 1 do
						paid[GuideRules.stepNow(base + index, old).id] = true
					end
					local guide = { at = base + place, count = 0 }
					GuideRules.follow(guide, BASE, new, {})
					for index = guide.at - BASE, #TEN do
						local id = TEN[index].id
						if paid[if id == "shampooUse" then "shampoo1" else id] then
							error(`{id} is paid twice from place {place} of {base}`)
						end
					end
					expect(guide.at > BASE and guide.at <= BASE + 11).to.equal(true)
				end
			end
		end)

		it("goes back to the same quest with the switch off", function()
			for index, step in TEN do
				local guide = { at = BASE + index, count = 0 }
				local old = GuideRules.baseFor(before)
				expect(GuideRules.follow(guide, old, before, {})).to.equal(true)
				local id = if step.id == "shampooUse" then "shampoo1" else step.id
				expect(guide.at).to.equal(placeOf(id, before))
				-- and on again, it is where it was
				GuideRules.follow(guide, BASE, on, {})
				expect(guide.at).to.equal(BASE + index)
			end
			local done = { at = BASE + 11, count = 0 }
			GuideRules.follow(done, GuideRules.VARIETY_BASE, before, {})
			expect(GuideRules.stepNow(done.at, before).id).to.equal(GuideRules.MORE_ID)
			GuideRules.follow(done, BASE, on, {})
			expect(done.at).to.equal(BASE + 11)
		end)

		it("stays put on its own list", function()
			local guide = { at = BASE + 4, count = 0 }
			expect(GuideRules.follow(guide, BASE, on, {})).to.equal(false)
			expect(guide.at).to.equal(BASE + 4)
		end)
	end)

	describe("goals_v4 (questTen)", function()
		local V3, V4 = GoalFunnelRules.V3_FUNNEL, GoalFunnelRules.V4_FUNNEL

		it("has one step for each quest, in order, each sent as it is finished", function()
			local funnel, steps = GoalFunnelRules.plan(on)
			expect(funnel).to.equal("goals_v4")
			expect(#steps).to.equal(#TEN + 1)
			local logged: { [string]: boolean } = {}
			local guide = GuideRules.new(BASE)
			local state: { [string]: boolean } = {}
			local function look(): string
				local names = {}
				local finished = GoalFunnelRules.finishedAt(guide, state, nil, on, nil)
				for _, step in GoalFunnelRules.due(logged, guide.at, true, on, finished) do
					logged[GoalFunnelRules.key(step, funnel)] = true
					table.insert(names, steps[step].name)
				end
				return table.concat(names, ",")
			end
			expect(look()).to.equal("first_goal_shown")
			for index, step in TEN do
				if step.counts then
					guide.count = step.goal
				else
					state[step.holds or step.id] = true
				end
				expect(steps[index + 1].goal).to.equal(step.id)
				expect(look()).to.equal(steps[index + 1].name)
				expect(GuideRules.claim(guide, state, on)).to.equal(step)
				expect(look()).to.equal("")
			end
			expect(GoalFunnelRules.follows(logged, guide.at, on)).to.equal(false)
		end)

		it("takes new saves only", function()
			for _, older in { "goals_v1", "goals_v2", V3 } do
				local logged = { [GoalFunnelRules.key(1, older)] = true }
				expect(#GoalFunnelRules.due(logged, BASE + 1, true, on, BASE + 3)).to.equal(0)
			end
			expect(#GoalFunnelRules.due({}, BASE + 5, true, on, BASE + 6)).to.equal(0) -- moved in further along
			-- its old reward still waits: not on the ten yet
			local old = GuideRules.VARIETY_BASE + 1
			expect(#GoalFunnelRules.due({}, old, true, on, old + 1)).to.equal(0)
		end)

		it("leaves goals_v3 closed for a server from before the switch", function()
			local logged = { [GoalFunnelRules.key(1, V3)] = true }
			local past = GuideRules.VARIETY_BASE + 10004 -- how that server reads place 4 of the ten
			local at = GuideRules.VARIETY_BASE + #GuideRules.EARLY_LIST + 1
			expect(past).to.equal(BASE + 4)
			expect(#GoalFunnelRules.due(logged, at, true, before, at) > 0).to.equal(true)
			GoalFunnelRules.closeV3(logged)
			expect(#GoalFunnelRules.due(logged, at, true, before, at)).to.equal(0)
			expect(logged[GoalFunnelRules.key(1, V4)]).to.equal(nil)
		end)

		it("keeps onboarding_v4's shampoo_used waiting for its quest", function()
			local quests = OnboardingV4Rules.quests({ at = BASE + 3, count = 0 }, on)
			expect(quests.current).to.equal("shampoo1")
			expect(quests.listed.shampoo1).to.equal(true)
			expect(quests.passed.hireJo).to.equal(true)
			expect(quests.listed.playGift).to.equal(nil)
			local after = OnboardingV4Rules.quests({ at = BASE + 4, count = 0 }, on)
			expect(after.passed.shampoo1).to.equal(true)
		end)
	end)
end
