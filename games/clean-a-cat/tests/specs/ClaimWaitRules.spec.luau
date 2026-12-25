--!strict
return function()
	local Rules = require(game:GetService("ReplicatedStorage").Shared.ClaimWaitRules)

	describe("ClaimWaitRules (claimWait)", function()
		it("starts once for a quest and starts again for the next", function()
			local first = Rules.keep(nil, "wash1", 10)
			expect(Rules.keep(first, "wash1", 50)).to.equal(first)
			local second = Rules.keep(first, "hireJo", 50)
			expect(second ~= nil and second.id == "hireJo" and second.since == 50).to.equal(true)
			expect(Rules.keep(first, nil, 50)).to.equal(nil)
		end)

		it("sends the seconds, the quest and how it ended", function()
			local value, fields = Rules.event({ id = "wash1", since = 10 }, Rules.CLAIMED, 22.4)
			expect(value).to.equal(12)
			expect(table.concat(fields, ",")).to.equal("wash1,claimed")
			expect((Rules.event({ id = "wash1", since = 10 }, Rules.LEFT, 9))).to.equal(0)
		end)
	end)
end
