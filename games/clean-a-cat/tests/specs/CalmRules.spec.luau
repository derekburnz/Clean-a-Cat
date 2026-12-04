--!strict
return function()
	local CalmRules = require(game:GetService("ReplicatedStorage").Shared.CalmRules)
	local SpaRules = require(game:GetService("ReplicatedStorage").Shared.SpaRules)

	describe("CalmRules (calmStart, issue 1604)", function()
		it("is not settled before the tutorial's time is up, even with a cat washed", function()
			expect(CalmRules.settled(0, true)).to.equal(false)
			expect(CalmRules.settled(SpaRules.TUTORIAL_ENDS_AT - 1, true)).to.equal(false)
		end)

		it("is settled once the time is up and the first cat is washed", function()
			expect(CalmRules.settled(SpaRules.TUTORIAL_ENDS_AT, true)).to.equal(true)
		end)

		it("waits for the first wash past the tutorial's time, but never past the cap", function()
			expect(CalmRules.settled(SpaRules.TUTORIAL_ENDS_AT + 60, false)).to.equal(false)
			expect(CalmRules.settled(CalmRules.CAP - 1, false)).to.equal(false)
			expect(CalmRules.settled(CalmRules.CAP, false)).to.equal(true)
		end)

		it("treats a broken play time as not settled", function()
			expect(CalmRules.settled(0 / 0, true)).to.equal(false)
		end)

		it("reads walking from the walk direction's length", function()
			expect(CalmRules.walking(nil)).to.equal(false)
			expect(CalmRules.walking(0)).to.equal(false)
			expect(CalmRules.walking(CalmRules.STILL)).to.equal(false)
			expect(CalmRules.walking(1)).to.equal(true)
			expect(CalmRules.walking(0 / 0)).to.equal(false)
		end)
	end)
end
