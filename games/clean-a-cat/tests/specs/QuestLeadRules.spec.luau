--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CarryRules = require(Shared:WaitForChild("CarryRules"))
	local GuideRules = require(Shared:WaitForChild("GuideRules"))
	local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local QuestLeadRules = require(Shared:WaitForChild("QuestLeadRules"))

	local function on(_flag: string): boolean
		return true
	end
	local function without(gone: string): (string) -> boolean
		return function(flag: string): boolean
			return flag ~= gone
		end
	end

	describe("QuestLeadRules (questLead, issue 5112)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[QuestLeadRules.FLAG]).to.equal(true)
		end)

		it("leads on quests 3, 4 and 5 of the ten, each to a window", function()
			local led = {}
			for index, step in GuideRules.TEN do
				if QuestLeadRules.leads(step.id, nil, on) then
					table.insert(led, tostring(index))
					expect(GuideViewRules.go(step.id, on).window).to.be.ok()
				end
			end
			expect(table.concat(led, ",")).to.equal("3,4,5")
		end)

		it("does not lead elsewhere, once done, or with a switch off", function()
			expect(QuestLeadRules.leads("hireJo", false, on)).to.equal(false)
			expect(QuestLeadRules.leads(nil, false, on)).to.equal(false)
			expect(QuestLeadRules.leads("checkin", true, on)).to.equal(false)
			for _, flag in { QuestLeadRules.FLAG, GuideRules.TEN_FLAG } do
				expect(QuestLeadRules.leads("checkin", false, without(flag))).to.equal(false)
			end
		end)

		it("rests only with a cat in the arms, on a quest it leads", function()
			expect(QuestLeadRules.rests("secondTub", CarryRules.ARMS, on)).to.equal(true)
			expect(QuestLeadRules.rests("secondTub", nil, on)).to.equal(false)
			expect(QuestLeadRules.rests("hireJo", CarryRules.ARMS, on)).to.equal(false)
			expect(
				QuestLeadRules.rests(
					"secondTub",
					CarryRules.ARMS,
					without(QuestLeadRules.FLAG)
				)
			).to.equal(false)
		end)
	end)
end
