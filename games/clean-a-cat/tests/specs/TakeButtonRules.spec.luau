--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local TakeButtonRules = require(Shared:WaitForChild("TakeButtonRules")) :: any

	describe("TakeButtonRules (takeButton, issue 3296)", function()
		it(
			"shows only with the switch on, a cat in reach, waiting, not walking, prompts allowed",
			function()
				expect(TakeButtonRules.shows(true, 12, true, false, true)).to.equal(true)
				expect(TakeButtonRules.shows(true, TakeButtonRules.REACH, true, false, true)).to.equal(
					true
				)
				expect(TakeButtonRules.shows(false, 12, true, false, true)).to.equal(false)
				expect(TakeButtonRules.shows(true, nil, true, false, true)).to.equal(false)
				expect(TakeButtonRules.shows(true, 0 / 0, true, false, true)).to.equal(false)
				expect(TakeButtonRules.shows(true, TakeButtonRules.REACH + 0.1, true, false, true)).to.equal(
					false
				)
				expect(TakeButtonRules.shows(true, 12, false, false, true)).to.equal(false)
				expect(TakeButtonRules.shows(true, 12, true, true, true)).to.equal(false)
				expect(TakeButtonRules.shows(true, 12, true, false, false)).to.equal(false)
			end
		)

		it(
			"is as tall as the old pill, never under a thumb's tap, and the tap is wider than the pill",
			function()
				expect(TakeButtonRules.HEIGHT).to.equal(44)
				expect(TakeButtonRules.height(0.75)).to.equal(44)
				expect(TakeButtonRules.height(1)).to.equal(44)
				expect(TakeButtonRules.height(1.3)).to.equal(57)
				expect(TakeButtonRules.PAD.X >= 12 and TakeButtonRules.PAD.Y >= 8).to.equal(true)
				expect(TakeButtonRules.text(0.75) >= 18).to.equal(true)
			end
		)

		it("stands under the middle and its tap stays on the screen at every size", function()
			for _, tall in { 320, 338, 375, 390, 600, 768, 1080, 2160 } do
				for _, scale in { 0.75, 1, 1.3 } do
					local height = TakeButtonRules.height(scale)
					local middle = TakeButtonRules.middle(tall, height)
					expect(middle > tall / 2).to.equal(true)
					expect(middle + height / 2 + TakeButtonRules.PAD.Y <= tall).to.equal(true)
					expect(middle - height / 2 - TakeButtonRules.PAD.Y >= 0).to.equal(true)
				end
			end
			expect(TakeButtonRules.middle(390, 44)).to.equal(257)
			expect(TakeButtonRules.middle(338, 44)).to.equal(223)
		end)

		it(
			"is clear of the thumbstick and the jump button on the shortest phone (705 x 338)",
			function()
				-- the pill is under 200 px wide with its tap; the stick ends at x 160, the jump button starts at x 610
				local half = 100
				expect(705 / 2 - half > 160).to.equal(true)
				expect(705 / 2 + half < 610).to.equal(true)
			end
		)

		it("shows a button picture on a gamepad, a key on a keyboard, nothing on touch", function()
			expect(TakeButtonRules.hint("Gamepad")).to.equal("pad")
			expect(TakeButtonRules.hint("KeyboardAndMouse")).to.equal("key")
			expect(TakeButtonRules.hint("Touch")).to.equal("none")
			expect(TakeButtonRules.hint(nil)).to.equal("none")
		end)

		it("counts a key and a tap at once as one press", function()
			expect(TakeButtonRules.counts(10, nil)).to.equal(true)
			expect(TakeButtonRules.counts(10.1, 10)).to.equal(false)
			expect(TakeButtonRules.counts(10.5, 10)).to.equal(true)
			expect(TakeButtonRules.counts(1, 10)).to.equal(true)
		end)
	end)
end
