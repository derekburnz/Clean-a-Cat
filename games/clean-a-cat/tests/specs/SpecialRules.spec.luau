--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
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
