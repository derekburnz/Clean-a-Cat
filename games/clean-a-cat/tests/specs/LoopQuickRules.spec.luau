--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local LoopQuickRules = require(Shared:WaitForChild("LoopQuickRules")) :: any
	local CarryRules = require(Shared:WaitForChild("CarryRules")) :: any
	local WashWaitRules = require(Shared:WaitForChild("WashWaitRules")) :: any

	describe("LoopQuickRules (loopQuick, issue 3183)", function()
		it("off changes nothing", function()
			expect(LoopQuickRules.takeNow(false, Vector3.zero, Vector3.zero)).to.equal(false)
			expect(LoopQuickRules.settle(false, 0.6)).to.equal(0.6)
			expect(LoopQuickRules.check(false, true, 0.2)).to.equal(0.2)
			expect(LoopQuickRules.printSeconds(false, 0.84)).to.equal(0.84)
			expect(LoopQuickRules.leave(false, 1.4, 1.2)).to.equal(1.2)
			expect(LoopQuickRules.cardWait(false, 1.4, 0.7)).to.equal(0.7)
		end)

		it("asks the take inside its reach, along the ground, well inside the server's", function()
			local seat = Vector3.new(10, 3, 10)
			expect(LoopQuickRules.TAKE_REACH < CarryRules.TAKE_REACH - 4).to.equal(true)
			expect(
				LoopQuickRules.takeNow(
					true,
					seat + Vector3.new(LoopQuickRules.TAKE_REACH - 0.1, 40, 0),
					seat
				)
			).to.equal(true)
			expect(
				LoopQuickRules.takeNow(
					true,
					seat + Vector3.new(LoopQuickRules.TAKE_REACH + 0.1, 0, 0),
					seat
				)
			).to.equal(false)
		end)

		it("a fetched cat waits only for the arms to fold, never longer than before", function()
			expect(LoopQuickRules.settle(true, 0.6)).to.equal(LoopQuickRules.SETTLE_SECONDS)
			expect(LoopQuickRules.settle(true, 0.1)).to.equal(0.1)
		end)

		it("the drop looks faster only while the game walks the player", function()
			expect(LoopQuickRules.check(true, true, 0.2)).to.equal(LoopQuickRules.CHECK_SECONDS)
			expect(LoopQuickRules.check(true, false, 0.2)).to.equal(0.2)
		end)

		it("the print is shorter, never longer", function()
			expect(LoopQuickRules.printSeconds(true, 0.84)).to.equal(LoopQuickRules.PRINT_SECONDS)
			expect(LoopQuickRules.printSeconds(true, 0.45)).to.equal(0.45)
		end)

		it(
			"the cat leaves before the print's end, never later than before, never below 0",
			function()
				expect(LoopQuickRules.leave(true, 1.22, 1.2)).to.be.near(0.77, 1e-9)
				expect(LoopQuickRules.leave(true, 0.2, 1.2)).to.equal(0)
				expect(LoopQuickRules.leave(true, 9, 1.2)).to.equal(1.2)
				expect(LoopQuickRules.leave(true, 0 / 0, 1.2)).to.equal(0)
				expect(LoopQuickRules.leave(true, -3, 1.2)).to.equal(0)
			end
		)

		it("the card draws just before the print's end, at once with no print, capped", function()
			expect(LoopQuickRules.cardWait(true, 0.45, 0.7)).to.be.near(0.35, 1e-9)
			expect(LoopQuickRules.cardWait(true, 0, 0.7)).to.equal(0)
			expect(LoopQuickRules.cardWait(true, 0 / 0, 0.7)).to.equal(0)
			expect(LoopQuickRules.cardWait(true, 60, 0.7)).to.equal(LoopQuickRules.CARD_WAIT_MAX)
		end)

		it(
			"photo to card is about 1.2 s: the print's lead, its ticks, less the card's lead",
			function()
				-- Effects/PhotoFx.PRINT_AT is 0.62 s (the blinks and the flash); the server's answer comes on top
				local printLeft = 0.62 + LoopQuickRules.PRINT_SECONDS
				local leave = LoopQuickRules.leave(true, printLeft, 1.2)
				local card = leave + LoopQuickRules.cardWait(true, printLeft - leave, 1)
				expect(card).to.be.near(1.12, 1e-9)
				expect(leave < card).to.equal(true)
			end
		)

		it("with the switch off (as in tests) washNoWait's leave is as it was", function()
			expect(WashWaitRules.leave(true, 1.2, 0.8)).to.equal(0.8)
		end)
	end)
end
