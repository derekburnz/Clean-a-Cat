--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GoalAutoRules = require(Shared:WaitForChild("GoalAutoRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestClaimRules = require(Shared:WaitForChild("QuestClaimRules"))

-- STEPS with its features on, none of the switches that swap or remove goals.
local PLAIN = {
	[GuideRules.SMALL_FLAG] = true,
	[GuideRules.LEVELS_FLAG] = true,
	[GuideRules.PACE_FLAG] = true,
	[GuideRules.LOUD_FLAG] = true,
	[GuideRules.TWO_FLAG] = true,
	[GuideRules.EARLY_FLAG] = true,
	[GuideRules.SHAMPOO_FLAG] = true,
}
local function isOn(flag: string): boolean
	return not PLAIN[flag]
end

-- The first place on STEPS that `wanted` picks, by the goal there and the one after it.
local function placeOf(wanted: (GuideRules.Step, GuideRules.Step) -> boolean): number
	for at = 1, #GuideRules.STEPS - 1 do
		local here, after = GuideRules.stepNow(at, isOn), GuideRules.stepNow(at + 1, isOn)
		if
			here
			and after
			and GuideRules.available(here, isOn)
			and GuideRules.available(after, isOn)
			and wanted(here, after)
		then
			return at
		end
	end
	error("no such goal on the list")
end

return function()
	describe("QuestClaimRules (questTapClaim, issue 4297)", function()
		it("is off by default and stands on guideClaim", function()
			expect(LiveFlags.OFF_BY_DEFAULT[QuestClaimRules.FLAG]).to.equal(true)
			expect(QuestClaimRules.NEEDS).to.equal(GuideRules.CLAIM_FLAG)
			expect(QuestClaimRules.on(function(flag: string)
				return flag == QuestClaimRules.FLAG
			end)).to.equal(false)
		end)

		it(
			"hands the pay back to goalAutoClaim when the card can not take a touch (issue 4387)",
			function()
				local function without(off: string?): (string) -> boolean
					return function(flag: string)
						return flag ~= off and flag ~= "mainQuestNow" -- (issue 4722) with it the server pays
					end
				end
				expect(QuestClaimRules.on(without(nil))).to.equal(true)
				expect(GoalAutoRules.on(without(nil))).to.equal(false)
				expect(QuestClaimRules.on(without(QuestClaimRules.TOUCH))).to.equal(false)
				expect(GoalAutoRules.on(without(QuestClaimRules.TOUCH))).to.equal(true)
				expect(LiveFlags.OFF_BY_DEFAULT[QuestClaimRules.TOUCH]).to.equal(true)
			end
		)

		it("keeps a finished goal claimable when what finished it is undone", function()
			local at = placeOf(function(here)
				return here.counts == nil
			end)
			local guide: GuideRules.Guide = { at = at, count = 0 }
			local step = GuideRules.stepNow(at, isOn) :: GuideRules.Step
			local done: GuideRules.State = { [step.id] = true }
			expect(GuideRules.ready(guide, done, isOn)).to.equal(true)
			local wait = QuestClaimRules.hold(nil, guide, isOn)
			-- the save no longer has it (and the player left and came back)
			expect(GuideRules.ready(guide, {}, isOn)).to.equal(false)
			expect(GuideRules.ready(guide, QuestClaimRules.held({}, wait), isOn)).to.equal(true)
			local paid = GuideRules.claim(guide, QuestClaimRules.held({}, wait), isOn)
			expect(paid and paid.id).to.equal(step.id)
		end)

		it("counts washes made while a goal waits for the goal after it", function()
			local at = placeOf(function(_, after)
				return after.counts ~= nil and after.goal >= 2
			end)
			local after = GuideRules.stepNow(at + 1, isOn) :: GuideRules.Step
			local step = GuideRules.stepNow(at, isOn) :: GuideRules.Step
			local guide: GuideRules.Guide = { at = at, count = step.goal }
			local wait = QuestClaimRules.hold(nil, guide, isOn) :: QuestClaimRules.Wait
			local facts: GuideRules.Facts = { [after.counts :: string] = 1 }
			QuestClaimRules.count(wait, guide, facts, isOn)
			expect(guide.at).to.equal(at) -- the waiting goal stays
			expect(wait.nextId).to.equal(after.id)
			expect(wait.count).to.equal(1)
			-- kept from one wash to the next, and never past the goal
			for _ = 1, after.goal + 3 do
				wait = QuestClaimRules.hold(wait, guide, isOn) :: QuestClaimRules.Wait
				QuestClaimRules.count(wait, guide, facts, isOn)
			end
			expect(wait.count).to.equal(after.goal)
			expect(GuideRules.claim(guide, { [step.id] = true }, isOn)).to.be.ok()
			QuestClaimRules.start(wait, guide, isOn)
			expect(guide.at).to.equal(at + 1)
			expect(guide.count).to.equal(after.goal)
		end)

		it("gives nothing to a goal it was not counted for", function()
			local at = placeOf(function(here)
				return here.counts ~= nil
			end)
			local guide: GuideRules.Guide = { at = at, count = 0 }
			QuestClaimRules.start({ id = "x", nextId = "y", count = 9 }, guide, isOn)
			expect(guide.count).to.equal(0)
			QuestClaimRules.start(nil, guide, isOn)
			expect(guide.count).to.equal(0)
		end)

		it("starts a new wait for a new goal and reads a damaged save as none", function()
			local guide: GuideRules.Guide = { at = 1, count = 0 }
			local wait = QuestClaimRules.hold({ id = "old", nextId = "x", count = 4 }, guide, isOn)
			expect(wait and wait.count).to.equal(0)
			expect(wait and wait.nextId).to.equal(nil)
			expect(QuestClaimRules.read("junk")).to.equal(nil)
			expect(QuestClaimRules.read({ count = 3 })).to.equal(nil)
			local odd = QuestClaimRules.read({ id = "a", nextId = 4, count = 0 / 0 })
			expect(odd and odd.count).to.equal(0)
			expect(odd and odd.nextId).to.equal(nil)
		end)
	end)
end
