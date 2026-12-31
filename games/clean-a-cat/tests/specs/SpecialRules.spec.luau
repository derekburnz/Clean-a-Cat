--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local DirtStepRules = require(Shared:WaitForChild("DirtStepRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))
local SpecialRules = require(Shared:WaitForChild("SpecialRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local function always(value: number): () -> number
	return function()
		return value
	end
end

return function()
	describe("SpecialRules", function()
		it(
			"cuts the arrival cards and marks only the first visitor's star with starOnly on",
			function()
				local function on(key: string): boolean
					return key == SpecialRules.STAR_FLAG
				end
				local function off(_key: string): boolean
					return false
				end
				expect(SpecialRules.announces(off)).to.equal(true)
				expect(SpecialRules.announces(on)).to.equal(false)
				expect(SpecialRules.firstMark(on, true)).to.equal(true)
				expect(SpecialRules.firstMark(on, false)).to.equal(false)
				expect(SpecialRules.firstMark(on, nil)).to.equal(false)
				expect(SpecialRules.firstMark(on, "true")).to.equal(false)
				expect(SpecialRules.firstMark(off, true)).to.equal(false)
			end
		)

		it("brings the first visitor at 4:00 of play, never right at a join", function()
			expect(SpecialRules.dueAt(10, 0, false, always(0))).to.equal(240)
			expect(SpecialRules.dueAt(500, 480, false, always(0))).to.equal(510)
		end)

		it("brings later ones 8 to 15 minutes of play after the last", function()
			expect(SpecialRules.dueAt(1000, 0, true, always(0))).to.equal(1000 + 480)
			expect(SpecialRules.dueAt(1000, 0, true, always(0.999999)) < 1000 + 900 + 0.01).to.equal(
				true
			)
		end)

		it("brings them every 5 to 10 minutes with the VIP Room built", function()
			expect(SpecialRules.dueAt(1000, 0, true, always(0), true)).to.equal(1000 + 300)
			expect(SpecialRules.dueAt(1000, 0, true, always(0.999999), true) < 1000 + 600 + 0.01).to.equal(
				true
			)
			-- the scripted first one is not moved by the room
			expect(SpecialRules.dueAt(10, 0, false, always(0), true)).to.equal(240)
		end)

		it("with moreSpecials brings one 2 to 4 minutes after a join, then every 5 to 8", function()
			local function due(value: number, met: boolean, often: number?): number
				return SpecialRules.dueAt(1000, 1000, true, always(value), false, often, true, met)
					- 1000
			end
			expect(due(0, false)).to.equal(120)
			expect(due(0.5, false)).to.equal(180)
			expect(due(0.999999, false) < 240.01).to.equal(true)
			expect(due(0, true)).to.equal(300)
			expect(due(0.5, true)).to.equal(390)
			expect(due(0.999999, true) < 480.01).to.equal(true)
			-- never slower than the VIP Room's or a live event's pace was, and the scripted first one does not move
			expect(due(1, true) <= SpecialRules.VIP_EVERY_MAX).to.equal(true)
			expect(due(0, true, 2)).to.equal(150)
			expect(SpecialRules.dueAt(10, 0, false, always(0), false, 1, true, false)).to.equal(240)
		end)

		it(
			"with specialSoon brings the first at 1:50, one soon after a join, then every 3 to 5",
			function()
				local function due(
					played: number,
					joined: number,
					done: boolean,
					value: number,
					met: boolean?
				)
					return SpecialRules.dueAt(
						played,
						joined,
						done,
						always(value),
						true,
						1,
						true,
						met,
						true
					)
				end
				expect(due(10, 0, false, 0)).to.equal(110)
				expect(due(500, 480, false, 0)).to.equal(510) -- never right at a join
				expect(due(1000, 1000, true, 0, false) - 1000).to.equal(60)
				expect(due(1000, 1000, true, 1, false) - 1000).to.equal(120)
				expect(due(1000, 0, true, 0, true) - 1000).to.equal(180)
				expect(due(1000, 0, true, 1, true) - 1000).to.equal(300)
				-- the first one is in line by the time the counter's second place opens
				expect(SpecialRules.SOON_FIRST_AT < SpaRules.TUTORIAL_TWO_AT).to.equal(true)
			end
		)

		it("with specialSoon makes only the first visitor's wash a short one", function()
			local top = DirtRules.SPECIAL_LEVEL
			expect(SpecialRules.dirtFor(true, true, top)).to.equal(SpecialRules.SOON_FIRST_DIRT)
			-- the device goes by the level alone, not by the needs, so it must be one that has no blow dry
			expect(DirtStepRules.dries(SpecialRules.SOON_FIRST_DIRT, true)).to.equal(false)
			expect(SpecialRules.dirtFor(false, true, top)).to.equal(top)
			expect(SpecialRules.dirtFor(true, false, top)).to.equal(top)
		end)

		it("with specialSoon keeps the sure crate for the second visitor's cat", function()
			local cats = CatRules.specialsFor(true)
			local index = { [cats[1]] = { washed = true, resident = false } }
			expect(SpecialRules.washed({})).to.equal(0)
			expect(SpecialRules.washed({ [CatRules.ROSTER.Epic[1]] = index[cats[1]] })).to.equal(0)
			expect(SpecialRules.washed(index)).to.equal(1)
			expect(SpecialRules.crateWaits(false, true, 1, true)).to.equal(true)
			expect(SpecialRules.crateWaits(false, true, 2, true)).to.equal(false) -- the second, another cat
			expect(SpecialRules.crateWaits(false, false, 1, true)).to.equal(false) -- the second, the same cat again
			expect(SpecialRules.crateWaits(true, true, 1, true)).to.equal(false)
			expect(SpecialRules.crateWaits(false, true, 1, false)).to.equal(false)
		end)

		it("gives many visits the number of visitors tuning.md says (issue 4703)", function()
			local random = Random.new(4703)
			local function next(): number
				return random:NextNumber()
			end
			-- visitors met in a visit of `minutes`, each a minute at the spa, and the share of visits with none
			local function visits(
				minutes: number,
				more: boolean,
				sooner: boolean?
			): (number, number)
				local met, none = 0, 0
				for _ = 1, 4000 do
					local now, here = 0, 0
					while true do
						now =
							SpecialRules.dueAt(now, 0, true, next, false, 1, more, here > 0, sooner)
						if now > minutes * 60 then
							break
						end
						here += 1
						now += 60
					end
					met += here
					none += if here == 0 then 1 else 0
				end
				return met / 4000, none / 4000
			end
			local function near(value: number, want: number): boolean
				return math.abs(value - want) < 0.06
			end
			local before, noneBefore = visits(10, false)
			local after, noneAfter = visits(10, true)
			expect(near(before, 0.29)).to.equal(true)
			expect(near(noneBefore, 0.71)).to.equal(true)
			expect(near(after, 1.33)).to.equal(true)
			expect(noneAfter).to.equal(0)
			expect(near((visits(30, false)), 2.02)).to.equal(true)
			expect(near((visits(30, true)), 4.05)).to.equal(true)
			for minutes, want in { [5] = 1.00, [10] = 2.04, [20] = 4.11, [30] = 6.15 } do
				expect(near((visits(minutes, true, true)), want)).to.equal(true)
			end
		end)

		it("brings one soon while the goal asks for a visitor (specialGoal, issue 1940)", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			local GuideRules = require(game:GetService("ReplicatedStorage").Shared.GuideRules)
			expect(LiveFlags.OFF_BY_DEFAULT[SpecialRules.GOAL_FLAG]).to.equal(true)
			-- the goal it names is a real one, and it counts special washes
			local found = false
			for _, step in GuideRules.STEPS do
				if step.id == SpecialRules.GOAL_STEP then
					found = true
					expect(step.counts).to.equal("special")
				end
			end
			expect(found).to.equal(true)
			local soon = SpecialRules.GOAL_SOON
			-- due in ten minutes, the goal wants one: within GOAL_SOON of play now
			expect(SpecialRules.soon(1000 + 600, 1000, true)).to.equal(1000 + soon)
			-- already nearer than that: unchanged, and a later look never pushes it back
			expect(SpecialRules.soon(1000 + 10, 1000, true)).to.equal(1010)
			expect(SpecialRules.soon(1000 + soon, 1005, true)).to.equal(1000 + soon)
			-- the goal is another one: the usual wait
			expect(SpecialRules.soon(1600, 1000, false)).to.equal(1600)
			expect(SpecialRules.soon(1600, 0 / 0, true)).to.equal(1600)
			-- and one hand wash of a visitor's cat finishes the goal
			local guide = GuideRules.new()
			for at, step in GuideRules.STEPS do
				if step.id == SpecialRules.GOAL_STEP then
					guide.at = at
				end
			end
			local function on(flag: string): boolean
				return flag ~= "visitorGoalGone" -- (issue 4280) with it on the goal is off the track
			end
			expect(GuideRules.count(guide, { wash = 1, any = 1, special = 0 }, on)).to.equal(false)
			expect(GuideRules.count(guide, { wash = 1, any = 1, special = 1 }, on)).to.equal(true)
			local done = GuideRules.settle(guide, {}, on, false)
			expect(done[1].id).to.equal(SpecialRules.GOAL_STEP)
		end)

		it("always gives the first visitor's crate, then about one in twenty", function()
			expect(SpecialRules.dropsCrate(false, always(0.99))).to.equal(true)
			expect(SpecialRules.dropsCrate(true, always(0.04))).to.equal(true)
			expect(SpecialRules.dropsCrate(true, always(0.05))).to.equal(false)
		end)

		it("picks only special cats, each with the same visitor", function()
			for _, value in { 0, 0.3, 0.6, 0.9999 } do
				local cat = SpecialRules.pickCat(always(value))
				expect(CatRules.isSpecial(cat)).to.equal(true)
				expect(table.find(SpecialRules.LOOKS, SpecialRules.lookFor(cat)) ~= nil).to.equal(
					true
				)
			end
			expect(SpecialRules.lookFor("Bathtile")).to.equal(SpecialRules.lookFor("Bathtile"))
		end)
	end)

	describe("Special cats in the shared rules", function()
		it("are their own rarity, rarest, outside the rolls and the main index", function()
			local cat = CatRules.SPECIAL_CATS[1]
			expect(CatRules.rarityOf(cat)).to.equal(CatRules.SPECIAL)
			expect(table.find(CatRules.RARITIES, CatRules.SPECIAL)).to.equal(nil)
			expect(CatRules.rank(CatRules.SPECIAL)).to.equal(#CatRules.ALL_RARITIES)
			for _, rarity in CatRules.RARITIES do
				expect(table.find(CatRules.ROSTER[rarity], cat)).to.equal(nil)
			end
		end)

		it("pay the most, always at dirt level 4", function()
			local cat = CatRules.SPECIAL_CATS[1]
			expect(CatRules.pay(cat).coins).to.equal(120)
			expect(CatRules.pay(cat).tip).to.equal(20)
			expect(DirtRules.roll(cat, always(0))).to.equal(DirtRules.SPECIAL_LEVEL)
		end)

		it("get the full recap card, which survives the client's check", function()
			local cat = CatRules.SPECIAL_CATS[2]
			local recap = RecapRules.make(cat, CatRules.pay(cat), 0, 100, true)
			expect(recap.full).to.equal(true)
			expect(recap.rarity).to.equal(CatRules.SPECIAL)
			expect(RecapRules.clean(recap)).to.be.ok()
		end)

		it("are never taken by a worker in any mode", function()
			-- SpaService marks a visitor's place reserved in the line the workers see
			local line: { WorkerRules.Entry } = {
				{ kind = CatRules.SPECIAL_CATS[1], dirt = 4, left = 0.05, reserved = true },
			}
			for _, mode in WorkerRules.MODES do
				expect(WorkerRules.pick(mode, line)).to.equal(nil)
			end
		end)
	end)
end
