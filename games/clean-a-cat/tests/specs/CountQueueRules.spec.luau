--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("CountQueueRules"))

	describe("CountQueueRules (countQueue, issue 5415)", function()
		it("stays under Roblox's limit, with room kept for those who leave", function()
			for players = 0, 6 do
				local here = Rules.room({}, 0, players, false)
				local last = Rules.room({}, 0, players, true)
				expect(here < last).to.equal(true)
				local ends = 0
				for _ in Rules.AT_ONCE do
					ends += 1
				end
				expect(last + ends <= 120 + 20 * players).to.equal(true)
			end
		end)

		it("counts what went out in the last minute and forgets the rest", function()
			local times = { 0, 1, 50 }
			local whole = Rules.room({}, 0, 1, false)
			expect(Rules.room(times, 59, 1, false)).to.equal(whole - 3)
			expect(Rules.room(times, 61, 1, false)).to.equal(whole - 1)
			expect(#times).to.equal(1)
		end)

		it("never gives less than none, as when a full server empties", function()
			local times: { number } = table.create(200, 10)
			expect(Rules.room(times, 11, 0, true)).to.equal(0)
		end)
	end)
end
