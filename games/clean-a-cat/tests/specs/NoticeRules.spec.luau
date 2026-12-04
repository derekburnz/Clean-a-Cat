--!strict
-- NoticeRules: which notice bubbles are sent (switch quietNotices, issue 1590).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local NoticeRules = require(Shared:WaitForChild("NoticeRules"))

return function()
	describe("NoticeRules.sent", function()
		it("sends every notice with the switch off", function()
			expect(NoticeRules.sent(true, false)).to.equal(true)
			expect(NoticeRules.sent(false, false)).to.equal(true)
		end)
		it("drops a notice that only confirms what the player did, with the switch on", function()
			expect(NoticeRules.sent(true, true)).to.equal(false)
		end)
		it("keeps a refusal or a surprise with the switch on", function()
			expect(NoticeRules.sent(false, true)).to.equal(true)
		end)
		it("names the switch", function()
			expect(NoticeRules.FLAG).to.equal("quietNotices")
		end)
	end)
end
