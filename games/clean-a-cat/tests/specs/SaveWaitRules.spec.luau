--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Rules = require(game:GetService("ReplicatedStorage").Shared.SaveWaitRules)

	describe("SaveWaitRules", function()
		it(
			"gives a join up only after the limit, with the switch on or the switches unread",
			function()
				expect(Rules.givesUp(true, false, Rules.MAX_SECONDS)).to.equal(true)
				expect(Rules.givesUp(false, true, Rules.MAX_SECONDS)).to.equal(true)
				expect(Rules.givesUp(false, false, Rules.MAX_SECONDS * 10)).to.equal(false)
				expect(Rules.givesUp(true, true, Rules.MAX_SECONDS - 1)).to.equal(false)
			end
		)

		it("waits for the switches well inside that limit", function()
			expect(Rules.SWITCH_SECONDS > LiveFlags.READ_WAIT_SECONDS).to.equal(true)
			expect(Rules.SWITCH_SECONDS < Rules.MAX_SECONDS / 2).to.equal(true)
		end)

		it("knows the save the player left with from one sent before it", function()
			local last = { playSeconds = 500, lastSeen = 1000 }
			expect(Rules.isLast({ playSeconds = 500, lastSeen = 1000, coins = 3 }, last)).to.equal(
				true
			)
			expect(Rules.isLast({ playSeconds = 440, lastSeen = 1000 }, last)).to.equal(false)
			expect(Rules.isLast({ playSeconds = 500, lastSeen = 990 }, last)).to.equal(false)
			expect(Rules.isLast(nil, last)).to.equal(false)
			expect(Rules.isLast("save", last)).to.equal(false)
		end)

		it(
			"waits while this server still holds the same player's save from the visit before",
			function()
				expect(Rules.stillHeld({ 7, 101 }, 101)).to.equal(true)
				expect(Rules.stillHeld({ 7 }, 101)).to.equal(false)
				expect(Rules.stillHeld({}, 101)).to.equal(false)
			end
		)

		it("ships off by default", function()
			for _, key in { Rules.FLAG, Rules.KEEP_FLAG, "passRetry" } do
				expect(LiveFlags.OFF_BY_DEFAULT[key]).to.equal(true)
			end
		end)
	end)
end
