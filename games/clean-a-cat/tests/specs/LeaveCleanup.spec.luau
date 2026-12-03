--!strict
-- Old characters and Players who left are destroyed (shared/LeaveCleanup, issue 1395), so a long-lived server does not
-- keep them.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
	local LeaveCleanup = require(Shared:WaitForChild("LeaveCleanup")) :: any

	describe("LeaveCleanup", function()
		it("is a live switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, LeaveCleanup.FLAG) ~= nil).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[LeaveCleanup.FLAG]).to.equal(true)
			expect(LiveFlags.resolve(LeaveCleanup.FLAG, nil)).to.equal(false)
		end)

		it("only takes a character that has left and is not the player's own any more", function()
			local folder = game:GetService("ReplicatedStorage")
			expect(LeaveCleanup.characterGone(nil, false)).to.equal(true)
			expect(LeaveCleanup.characterGone(nil, true)).to.equal(false)
			expect(LeaveCleanup.characterGone(folder, false)).to.equal(false)
		end)

		it("only takes a Player that has left", function()
			expect(LeaveCleanup.playerGone(nil)).to.equal(true)
			expect(LeaveCleanup.playerGone(game:GetService("Players"))).to.equal(false)
		end)

		it("waits long enough for the save to be released", function()
			expect(LeaveCleanup.PLAYER_SECONDS >= 10).to.equal(true)
			expect(LeaveCleanup.CHARACTER_SECONDS > 0).to.equal(true)
		end)
	end)
end
