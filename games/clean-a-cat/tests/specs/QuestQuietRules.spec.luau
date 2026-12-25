--!strict
-- QuestQuietRules (issue 4635, switch questQuiet): a finished quest's notice is dropped, every other one stays.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("QuestQuietRules"))
	local QuestRules = require(Shared:WaitForChild("QuestRules"))

	local function on(_flag: string): boolean
		return true
	end
	local function off(_flag: string): boolean
		return false
	end

	describe("QuestQuietRules.drops", function()
		it("drops what the server says for finished quests", function()
			local one, two = QuestRules.DAILY[1], QuestRules.DAILY[2]
			for _, text in
				{
					QuestRules.noticeText({ one }, false),
					QuestRules.noticeText({ one, two }, false),
					QuestRules.noticeText({ one }, true, "Garden Crate"),
				}
			do
				expect(Rules.drops(text :: string, on)).to.equal(true)
				expect(Rules.drops(`{text}. +1 Bubble Shampoo`, on)).to.equal(true)
				expect(Rules.drops(text :: string, off)).to.equal(false)
			end
		end)
		it("keeps every other notice", function()
			for _, text in { "+60 coins!", "You got a crate!", "Not enough coins" } do
				expect(Rules.drops(text, on)).to.equal(false)
			end
		end)
	end)
end
