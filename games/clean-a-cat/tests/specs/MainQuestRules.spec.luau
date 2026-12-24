--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MainQuestRules = require(Shared:WaitForChild("MainQuestRules"))
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))

return function()
	local function on(): boolean
		return true
	end
	local function off(): boolean
		return false
	end

	describe("MainQuestRules (mainQuest, issue 4175)", function()
		it("is a switch that is off by default", function()
			expect(table.find(LiveFlags.KEYS, MainQuestRules.FLAG) ~= nil).to.equal(true)
			expect(table.find(LiveFlags.OFF_BY_DEFAULT, MainQuestRules.FLAG) ~= nil).to.equal(true)
		end)

		it("keeps the old words with the switch off, in one form", function()
			expect(MainQuestRules.title(off)).to.equal("Next goal")
			local past = MainQuestRules.heads(nil, nil, off)
			expect(#past).to.equal(1)
			expect(past[1].words).to.equal("Next goal")
			local heads = MainQuestRules.heads(5, 24, off)
			expect(#heads).to.equal(1)
			expect(heads[1].words).to.equal("Goal 5 / 24")
			expect(heads[1].widest).to.equal("Goal 5 / 24")
		end)

		it("says Main Quest with the switch on, with and without a count", function()
			expect(MainQuestRules.title(on)).to.equal("Main Quest")
			local past = MainQuestRules.heads(nil, nil, on)
			expect(#past).to.equal(1)
			expect(past[1].words).to.equal("Main Quest")
			local heads = MainQuestRules.heads(5, 24, on)
			expect(heads[1].words).to.equal("Main Quest 5 / 24")
			expect(heads[2].words).to.equal("Main Quest 5/24")
			expect(heads[3].words).to.equal("Main Quest")
		end)

		it("gives shorter and shorter forms, each measured at the list's widest place", function()
			local heads = MainQuestRules.heads(5, 24, on)
			expect(#heads).to.equal(3)
			expect(heads[1].widest).to.equal("Main Quest 88 / 24")
			expect(heads[2].widest).to.equal("Main Quest 88/24")
			expect(heads[3].widest).to.equal("Main Quest")
			for index = 2, #heads do
				expect(#heads[index].words < #heads[index - 1].words).to.equal(true)
				expect(#heads[index].widest < #heads[index - 1].widest).to.equal(true)
			end
			-- the same forms for every place on one list, so the pick does not change from goal 9 to goal 10
			local later = MainQuestRules.heads(10, 24, on)
			for index, head in heads do
				expect(later[index].widest).to.equal(head.widest)
			end
		end)

		it("never says goal with the switch on", function()
			local all = { MainQuestRules.title(on) }
			for _, list in { MainQuestRules.heads(nil, nil, on), MainQuestRules.heads(26, 26, on) } do
				for _, head in list do
					table.insert(all, head.words)
					table.insert(all, head.widest)
				end
			end
			for _, words in all do
				expect(string.find(string.lower(words), "goal", 1, true)).to.equal(nil)
			end
		end)

		it("is not the Quests window's name", function()
			expect(MainQuestRules.NAME ~= QuestViewRules.WINDOW).to.equal(true)
			expect(MainQuestRules.NAME ~= QuestViewRules.TRACKER_TODAY).to.equal(true)
		end)
	end)
end
