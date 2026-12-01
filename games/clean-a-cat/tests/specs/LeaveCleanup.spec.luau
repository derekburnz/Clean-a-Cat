--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local LeaveCleanup = require(Shared:WaitForChild("LeaveCleanup"))

	describe("LeaveCleanup (issue 1395)", function()
		it("destroys only a character that is out of the world and not the current one", function()
			expect(LeaveCleanup.characterGone(false, false)).to.equal(true)
			expect(LeaveCleanup.characterGone(true, false)).to.equal(false)
			expect(LeaveCleanup.characterGone(false, true)).to.equal(false)
			expect(LeaveCleanup.characterGone(true, true)).to.equal(false)
		end)

		it("keeps a Player until the save is let go and PLAYER_SECONDS have passed", function()
			expect(LeaveCleanup.playerGone(0, false)).to.equal(false)
			expect(LeaveCleanup.playerGone(LeaveCleanup.PLAYER_SECONDS, true)).to.equal(false)
			expect(LeaveCleanup.playerGone(LeaveCleanup.PLAYER_SECONDS, false)).to.equal(true)
		end)

		it("lets a Player go after SAVE_WAIT_SECONDS whatever the save says", function()
			expect(LeaveCleanup.playerGone(LeaveCleanup.SAVE_WAIT_SECONDS, true)).to.equal(true)
			expect(LeaveCleanup.SAVE_WAIT_SECONDS > LeaveCleanup.PLAYER_SECONDS).to.equal(true)
		end)
	end)
end
