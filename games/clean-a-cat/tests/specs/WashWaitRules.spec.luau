--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local WashWaitRules = require(Shared:WaitForChild("WashWaitRules")) :: any

	describe("WashWaitRules (washNoWait, issue 3126)", function()
		it("off keeps every old wait", function()
			expect(WashWaitRules.dry(false, 2.5)).to.equal(2.5)
			expect(WashWaitRules.leave(false, 1.2, 0.8)).to.equal(1.2)
			expect(WashWaitRules.toRecap(false, 3, 1.2)).to.be.near(1.8, 1e-9)
			expect(WashWaitRules.walkWait(false, 5, 3)).to.equal(3)
			expect(WashWaitRules.walkWait(false, 2, 3)).to.equal(2)
		end)
		it("on: the dryer sits 1 s", function()
			expect(WashWaitRules.dry(true, 2.5)).to.equal(1)
		end)
		it(
			"on: the cat leaves as the print ends, never later than before, never below 0",
			function()
				expect(WashWaitRules.leave(true, 1.2, 0.8)).to.equal(0.8)
				expect(WashWaitRules.leave(true, 1.2, 0)).to.equal(0)
				expect(WashWaitRules.leave(true, 1.2, 4)).to.equal(1.2)
				expect(WashWaitRules.leave(true, 1.2, -1)).to.equal(0)
				expect(WashWaitRules.leave(true, 1.2, 0 / 0)).to.equal(0)
			end
		)
		it(
			"on: the card is asked for as the cat leaves and waits 1 s at most for the walk",
			function()
				expect(WashWaitRules.toRecap(true, 3, 1.2)).to.equal(0)
				expect(WashWaitRules.walkWait(true, 3, 3)).to.equal(1)
				expect(WashWaitRules.walkWait(true, 0.4, 3)).to.equal(0.4)
				expect(WashWaitRules.walkWait(true, 0, 3)).to.equal(0)
			end
		)
		it(
			"on: the camera snaps in under half a second, so no hand free pause passes 1.2 s",
			function()
				expect(WashWaitRules.SNAP_SECONDS <= 0.5).to.equal(true)
				expect(WashWaitRules.DRY_SECONDS <= 1.2).to.equal(true)
				expect(WashWaitRules.RECAP_AFTER_PRINT <= 1.2).to.equal(true)
			end
		)
		it("shakeQuick: the shake holds input 0.2 s on, the old 0.7 off", function()
			expect(WashWaitRules.shakeLock(false, 0.7)).to.equal(0.7)
			expect(WashWaitRules.shakeLock(true, 0.7)).to.equal(WashWaitRules.SHAKE_LOCK)
			expect(WashWaitRules.shakeLock(true, 0.1)).to.equal(0.1)
			expect(WashWaitRules.shakeLock(true, 0 / 0)).to.equal(0)
			expect(WashWaitRules.SHAKE_LOCK <= 0.3).to.equal(true)
		end)
	end)
end
