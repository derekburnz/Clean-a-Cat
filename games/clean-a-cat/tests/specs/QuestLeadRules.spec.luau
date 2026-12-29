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

		local function led(isOn: (string) -> boolean): string
			local out = {}
			for index, step in GuideRules.TEN do
				if QuestLeadRules.leads(step.id, nil, isOn) then
					table.insert(out, tostring(index))
					expect(GuideViewRules.go(step.id, isOn).window).to.be.ok()
				end
			end
			return table.concat(out, ",")
		end

		it("leads on quests 3, 4 and 5 of the ten, each to a window", function()
			expect(led(without(QuestLeadRules.LATE_FLAG))).to.equal("3,4,5")
		end)

		it("leads on 6, 7, 9 and 10 too with questLeadLate, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[QuestLeadRules.LATE_FLAG]).to.equal(true)
			expect(led(on)).to.equal("3,4,5,6,7,9,10")
			expect(led(without(QuestLeadRules.FLAG))).to.equal("")
		end)

		it("walks to the Market by itself on quest 8 alone, between washes", function()
			for index, step in GuideRules.TEN do
				expect(QuestLeadRules.walks(step.id, nil, nil, false, on)).to.equal(index == 8)
			end
			local id = GuideRules.TEN[8].id
			expect(QuestLeadRules.walks(id, true, nil, false, on)).to.equal(false)
			expect(QuestLeadRules.walks(id, nil, CarryRules.ARMS, false, on)).to.equal(false)
			expect(QuestLeadRules.walks(id, nil, nil, true, on)).to.equal(false)
			for _, flag in
				{
					QuestLeadRules.FLAG,
					QuestLeadRules.LATE_FLAG,
					GuideRules.TEN_FLAG,
					"marketLead",
					"marketFree",
				}
			do
				expect(QuestLeadRules.walks(id, nil, nil, false, without(flag))).to.equal(false)
			end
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
			expect(QuestLeadRules.rests("wash1", CarryRules.ARMS, on)).to.equal(false)
			expect(QuestLeadRules.rests("secondTub", CarryRules.ARMS, without(QuestLeadRules.FLAG))).to.equal(
				false
			)
		end)

		it("rests on Hire Jo too with a cat in the arms (hireAgain, issue 5187)", function()
			expect(QuestLeadRules.rests("hireJo", CarryRules.ARMS, on)).to.equal(true)
			expect(QuestLeadRules.rests("hireJo", nil, on)).to.equal(false)
			expect(QuestLeadRules.rests("hireJo", CarryRules.ARMS, without("hireAgain"))).to.equal(
				false
			)
		end)
	end)
end
