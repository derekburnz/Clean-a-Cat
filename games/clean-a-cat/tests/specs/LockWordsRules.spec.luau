--!strict
-- LockWordsRules (switch lockTierText): the words over a locked row or card, and a shade dark enough for white words.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("LockWordsRules")) :: any

	local INK = Color3.fromHex("2B1B3D") -- LockLook.SHADE
	local WHITE = Color3.new(1, 1, 1)
	local PINK = Color3.fromHex("FFE6EF")

	describe("LockWordsRules", function()
		it("says the tier when a spa tier opens it", function()
			expect(Rules.line(3, "")).to.equal("Locked until Tier 3")
			expect(Rules.line(2, "Build the Foam Bar first")).to.equal("Locked until Tier 2")
			expect(Rules.line(3, nil, true)).to.equal("Locked until\nTier 3")
		end)

		it("says the row's own reason, else Locked", function()
			expect(Rules.line(nil, "Build the Foam Bar first")).to.equal("Build the Foam Bar first")
			expect(Rules.line(nil, "")).to.equal("Locked")
			expect(Rules.line(nil, nil)).to.equal("Locked")
		end)

		it(
			"is dark enough for white words on white and pink cards, where the old shade was not",
			function()
				expect(Rules.contrast(INK, Rules.SHADE_SEE, WHITE) >= 7).to.equal(true)
				expect(Rules.contrast(INK, Rules.SHADE_SEE, PINK) >= 7).to.equal(true)
				expect(Rules.contrast(INK, 0.42, WHITE) < 4.5).to.equal(true)
			end
		)
	end)
end
