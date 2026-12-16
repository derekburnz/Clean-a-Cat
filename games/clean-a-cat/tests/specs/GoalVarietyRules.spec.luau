--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GoalVarietyRules = require(Shared:WaitForChild("GoalVarietyRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))

local function flags(names: { string }): (name: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, name in names do
		on[name] = true
	end
	return function(name: string): boolean
		return on[name] == true
	end
end

return function()
	describe("GuideRules.VARIETY (goalVariety, issue 3365)", function()
		it(
			"is PATH plus the variety goals, every id once, gift right after the check in",
			function()
				local seen: { [string]: boolean } = {}
				for _, step in GuideRules.VARIETY do
					expect(seen[step.id]).to.equal(nil)
					seen[step.id] = true
				end
				for _, step in GuideRules.PATH do
					expect(seen[step.id]).to.equal(true)
				end
				local at = 0
				for index, step in GuideRules.VARIETY do
					if step.id == "checkin" then
						at = index
					end
				end
				expect(GuideRules.VARIETY[at + 1].id).to.equal("findGift")
			end
		)

		it("picks the list from the switches", function()
			expect(GuideRules.baseFor(flags({}))).to.equal(0)
			expect(GuideRules.baseFor(flags({ "goalPath" }))).to.equal(GuideRules.PATH_BASE)
			expect(GuideRules.baseFor(flags({ "goalVariety" }))).to.equal(0)
			expect(GuideRules.baseFor(flags({ "goalPath", "goalVariety" }))).to.equal(
				GuideRules.VARIETY_BASE
			)
			expect(GuideRules.baseFor(flags({ "spaTiers", "goalVariety" }))).to.equal(
				GuideRules.VARIETY_BASE
			)
		end)

		it("moves a save between PATH and VARIETY without losing its place", function()
			local guide = { at = GuideRules.PATH_BASE + 8, count = 0 }
			local before = GuideRules.PATH[8].id
			expect(GuideRules.follow(guide, GuideRules.VARIETY_BASE)).to.equal(true)
			expect(GuideRules.VARIETY[guide.at - GuideRules.VARIETY_BASE].id).to.equal(before)
			expect(GuideRules.follow(guide, GuideRules.PATH_BASE)).to.equal(true)
			expect(GuideRules.PATH[guide.at - GuideRules.PATH_BASE].id).to.equal(before)
			expect(GuideRules.follow(guide, true)).to.equal(false)
		end)

		it("counts opened crates on the crate goal and skips it without pets", function()
			local on = flags({ "pets", "goalVariety", "goalPath", "townRing" })
			local index = 0
			for found, step in GuideRules.VARIETY do
				if step.id == "crates3" then
					index = found
				end
			end
			local guide = { at = GuideRules.VARIETY_BASE + index, count = 0 }
			for _ = 1, 3 do
				GuideRules.count(guide, { crate = 1 }, on)
			end
			expect(guide.count).to.equal(3)
			expect(#GuideRules.settle(guide, {}, on, false)).to.equal(1)
			local off = { at = GuideRules.VARIETY_BASE + index, count = 0 }
			GuideRules.settle(off, {}, flags({ "goalVariety" }), false)
			expect(off.at > GuideRules.VARIETY_BASE + index).to.equal(true)
		end)

		it("reads the gift and the stands from the save", function()
			local state = GuideRules.state({
				workers = {},
				tools = {},
				stations = {},
				builds = {},
				pets = {},
				indexClaims = {},
				goalMore = { gift = true, stands = { Stall = true, Evil = true } },
			})
			expect(state.findGift).to.equal(true)
			expect(state.visitStall).to.equal(true)
			expect(state.visitBoards).to.equal(false)
		end)
	end)

	describe("GoalVarietyRules", function()
		it("cleans a damaged goalMore", function()
			expect(next(GoalVarietyRules.clean("x") :: any)).to.equal(nil)
			local more =
				GoalVarietyRules.clean({ gift = 1, stands = { Board = true, Nope = true } })
			expect(more.gift).to.equal(nil)
			expect((more.stands :: any).Board).to.equal(true)
			expect((more.stands :: any).Nope).to.equal(nil)
		end)

		it("measures flat distance to a box", function()
			local frame = CFrame.new(10, 5, 0)
			local size = Vector3.new(4, 8, 4)
			expect(GoalVarietyRules.boxDistance(Vector3.new(10, 0, 0), frame, size)).to.equal(0)
			expect(GoalVarietyRules.boxDistance(Vector3.new(16, 0, 0), frame, size)).to.equal(4)
			expect(GoalVarietyRules.within(Vector3.new(3, 9, 4), Vector3.new(0, 0, 0), 5)).to.equal(
				true
			)
			expect(GoalVarietyRules.within(Vector3.new(4, 0, 4), Vector3.new(0, 0, 0), 5)).to.equal(
				false
			)
		end)

		it("takes the nearest spot", function()
			local spots = { Vector3.new(50, 0, 0), Vector3.new(10, 3, 0), Vector3.new(-30, 0, 0) }
			expect(GoalVarietyRules.nearest(Vector3.new(0, 0, 0), spots)).to.equal(spots[2])
			expect(GoalVarietyRules.nearest(Vector3.new(0, 0, 0), {})).to.equal(nil)
		end)
	end)
end
