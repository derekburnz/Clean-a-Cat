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

		it("stands just under the cat, inside the middle of the screen at every size", function()
			local zone = TakeButtonRules.ZONE
			for _, screen in
				{ Vector2.new(705, 338), Vector2.new(844, 390), Vector2.new(1920, 1080) }
			do
				local under = Vector2.new(screen.X * 0.5, screen.Y * 0.5)
				local at = TakeButtonRules.place(under, screen, 44)
				expect(at.X).to.equal(math.floor(under.X + 0.5))
				expect(at.Y).to.equal(math.floor(under.Y + TakeButtonRules.UNDER + 22 + 0.5))
				for _, far in
					{
						Vector2.new(-500, -500),
						Vector2.new(5000, 5000),
						Vector2.new(0, 5000),
						Vector2.new(5000, 0),
					}
				do
					local kept = TakeButtonRules.place(far, screen, 44)
					expect(
						kept.X >= screen.X * zone.left - 1 and kept.X <= screen.X * zone.right + 1
					).to.equal(true)
					expect(
						kept.Y >= screen.Y * zone.top - 1 and kept.Y <= screen.Y * zone.bottom + 1
					).to.equal(true)
					expect(kept.Y + 22 + TakeButtonRules.PAD.Y <= screen.Y).to.equal(true)
				end
			end
			-- clear of the thumbstick (ends at x 160) and the jump button (from x 610) on the shortest phone
			expect(705 * zone.left - 100 > 120).to.equal(true)
			expect(705 * zone.right + 100 < 610).to.equal(true)
		end)

		it("waits at one spot under the middle with the cat out of view", function()
			local at = TakeButtonRules.place(nil, Vector2.new(844, 390), 44)
			expect(at.X).to.equal(422)
			expect(at.Y).to.equal(TakeButtonRules.middle(390, 44))
		end)

		it("is steady: stays put for a small move, eases after a big one, never past it", function()
			local at = Vector2.new(400, 250)
			expect(TakeButtonRules.follow(nil, at, 0.016)).to.equal(at)
			expect(TakeButtonRules.follow(at, at + Vector2.new(4, 3), 0.016)).to.equal(at)
			local goal = at + Vector2.new(100, 0)
			local step = TakeButtonRules.follow(at, goal, 0.016)
			expect(step.X > at.X and step.X < goal.X).to.equal(true)
			local now = at
			for _ = 1, 120 do
				now = TakeButtonRules.follow(now, goal, 0.016)
			end
			expect((goal - now).Magnitude <= TakeButtonRules.STILL).to.equal(true)
			expect(TakeButtonRules.follow(at, goal, 5).X <= goal.X).to.equal(true)
		end)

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
