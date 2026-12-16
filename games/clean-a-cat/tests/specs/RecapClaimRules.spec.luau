--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapClaimRules = require(Shared:WaitForChild("RecapClaimRules"))
local RecapPickRules = require(Shared:WaitForChild("RecapPickRules"))
local WashUiFixesRules = require(Shared:WaitForChild("WashUiFixesRules"))

local function off(_flag: string): boolean
	return false
end

local function goal(id: string, ready: boolean?): GuideViewRules.Line
	return { text = "x", picture = "Sponge", reward = "+5", id = id, ready = ready }
end

return function()
	describe("RecapClaimRules", function()
		it("is off by default (issue 3333)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapClaimRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, RecapClaimRules.FLAG) ~= nil).to.equal(true)
		end)

		it("says Claim! only with the switch on", function()
			expect(RecapClaimRules.says("Next cat", true)).to.equal("Claim!")
			expect(RecapClaimRules.says("Next cat", false)).to.equal("Next cat")
			expect(RecapClaimRules.how(WashUiFixesRules.NEXT, true)).to.equal(RecapClaimRules.CLAIM)
			expect(RecapClaimRules.how(WashUiFixesRules.NEXT, false)).to.equal(
				WashUiFixesRules.NEXT
			)
		end)

		it("never fetches on a Claim, and leaves every other close as it was", function()
			expect(RecapClaimRules.fetches(RecapClaimRules.CLAIM, true)).to.equal(false)
			expect(RecapClaimRules.fetches(RecapPickRules.PICK, true)).to.equal(true) -- a face still fetches
			expect(RecapClaimRules.fetches(WashUiFixesRules.NEXT, true)).to.equal(true)
			expect(RecapClaimRules.fetches(WashUiFixesRules.CLOSE, false)).to.equal(false)
			expect(RecapClaimRules.fetches(nil, true)).to.equal(true)
		end)

		it("points out the next cat only for a goal done at the line", function()
			local claim = RecapClaimRules.CLAIM
			expect(RecapClaimRules.points(claim, goal("wash3"), true, off)).to.equal(true)
			expect(RecapClaimRules.points(claim, goal("bows3"), true, off)).to.equal(true)
			expect(RecapClaimRules.points(claim, goal("hireJo"), true, off)).to.equal(false)
			expect(RecapClaimRules.points(claim, goal("secondTub"), true, off)).to.equal(false)
			expect(RecapClaimRules.points(claim, nil, true, off)).to.equal(false)
		end)

		it(
			"does not point for a goal waiting for its claim, another close or guideGo off",
			function()
				local claim = RecapClaimRules.CLAIM
				expect(RecapClaimRules.points(claim, goal("wash3", true), true, off)).to.equal(
					false
				)
				expect(RecapClaimRules.points(claim, goal("wash3"), false, off)).to.equal(false)
				expect(RecapClaimRules.points(WashUiFixesRules.CLOSE, goal("wash3"), true, off)).to.equal(
					false
				)
				expect(RecapClaimRules.points(RecapPickRules.PICK, goal("wash3"), true, off)).to.equal(
					false
				)
			end
		)
	end)
end
