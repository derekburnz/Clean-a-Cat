--!strict
return function()
	local GuideRules = require(game:GetService("ReplicatedStorage").Shared.GuideRules)

	-- (questCount, issue 4465)
	describe("the Main Quest count", function()
		local function on(flag: string): boolean
			return flag ~= "questCount"
		end
		local function noGarden(id: string): boolean
			return id ~= "Garden"
		end
		local list = GuideRules.EARLY_LIST

		it("leaves out a quest whose build is not offered", function()
			local _, all = GuideRules.counted(list, #list, on)
			local _, some = GuideRules.counted(list, #list, on, noGarden)
			expect(all).to.equal(27)
			expect(some).to.equal(26)
		end)

		it("ends on the last quest a player gets, one number a quest", function()
			local guide = { at = GuideRules.VARIETY_BASE + 1, count = 0 }
			local seen = 0
			while true do
				GuideRules.ready(guide, {}, on, noGarden) -- past the quests that cannot come up
				local place = guide.at - GuideRules.VARIETY_BASE
				if place > #list then
					break
				end
				seen += 1
				local at, total = GuideRules.counted(list, place, on, noGarden)
				expect(at).to.equal(seen)
				expect(total).to.equal(26)
				guide.at += 1
			end
			expect(seen).to.equal(26)
		end)
	end)
end
