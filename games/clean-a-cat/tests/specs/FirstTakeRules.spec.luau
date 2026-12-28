--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ArrowClearRules = require(Shared:WaitForChild("ArrowClearRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local Rules = require(Shared:WaitForChild("FirstTakeRules"))
	local TakeButtonRules = require(Shared:WaitForChild("TakeButtonRules"))

	describe("FirstTakeRules (firstTakeBig)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)

		it("shows only until the save has taken its first cat", function()
			expect(Rules.wanted(true, true, {})).to.equal(true)
			expect(Rules.wanted(true, true, { takeCat = true })).to.equal(false)
			expect(Rules.wanted(true, true, nil)).to.equal(false)
			expect(Rules.wanted(true, false, {})).to.equal(false)
			expect(Rules.wanted(false, true, {})).to.equal(false)
		end)

		it("gives way where the Take button comes, with no flicker at the edge", function()
			expect(Rules.NEAR).to.equal(TakeButtonRules.CLOSE)
			expect(Rules.near(8, false)).to.equal(false)
			expect(Rules.near(7, false)).to.equal(true)
			expect(Rules.near(8, true)).to.equal(true)
			expect(Rules.near(10, true)).to.equal(false)
		end)

		it("goes before the finger and the small pointer, after the guide and the edge", function()
			expect(ArrowClearRules.free("finger", { take = true })).to.equal(false)
			expect(ArrowClearRules.free("pickup", { take = true })).to.equal(false)
			expect(ArrowClearRules.free("take", { finger = true, pickup = true })).to.equal(true)
			expect(ArrowClearRules.free("take", { edge = true })).to.equal(false)
			expect(ArrowClearRules.free("take", { guide = true })).to.equal(false)
		end)

		it("keeps the whole bounce over the cat and off its words", function()
			local tip, words = Vector2.new(400, 200), Vector2.new(150, 30)
			local arrow = Rules.arrowBox(tip, 80)
			expect(arrow.max.Y < tip.Y).to.equal(true)
			for t = 0, 2, 0.05 do
				expect(arrow.max.Y - Rules.lift(t, 80, false) - 80 >= arrow.min.Y - 0.01).to.equal(
					true
				)
			end
			expect(Rules.lift(0.3, 80, true)).to.equal(0)
			local over, right, left = table.unpack(Rules.wordBoxes(arrow, words))
			expect(over.max.Y < arrow.min.Y).to.equal(true)
			expect(right.min.X > arrow.max.X).to.equal(true)
			expect(left.max.X < arrow.min.X).to.equal(true)
		end)

		it("leans on a cat high on a short screen, and only so far", function()
			local screen = Vector2.new(705, 338)
			local high = Rules.arrowBox(Vector2.new(350, 70), 80)
			expect(Rules.fits(high, screen, {})).to.equal(true)
			local gone = Rules.arrowBox(Vector2.new(350, 10), 80)
			expect(Rules.fits(gone, screen, {})).to.equal(false)
		end)

		it("slides under the event clock on a phone, with takeUnderClock", function()
			-- the Studio look on issue 4725: iphone_13, the front cat under "Speedy Day" as seen from the tub
			local screen, size = Vector2.new(749, 390), 84
			local clock = { min = Vector2.new(314, 0), max = Vector2.new(436, 64) }
			local tip = Vector2.new(379, 150)
			expect(Rules.place(tip, size, screen, { clock }, false)).to.equal(nil)
			local box = Rules.place(tip, size, screen, { clock }, true) :: Rules.Box
			expect(box).to.be.ok()
			expect(Rules.fits(box, screen, { clock })).to.equal(true)
			local own = Rules.arrowBox(tip, size)
			expect(box.max.Y - box.min.Y).to.be.near(own.max.Y - own.min.Y, 0.01)
			expect(box.min.Y - own.min.Y <= size * Rules.SLIDE).to.equal(true)
			-- its own spot when that is clear, and none when the slide would take it too far or onto a button
			expect((Rules.place(tip, size, screen, {}, true) :: Rules.Box).min.Y).to.equal(
				own.min.Y
			)
			local deep = { min = Vector2.new(314, 0), max = Vector2.new(436, 110) }
			expect(Rules.place(tip, size, screen, { deep }, true)).to.equal(nil)
			local button = { min = Vector2.new(340, 150), max = Vector2.new(400, 190) }
			expect(Rules.place(tip, size, screen, { clock, button }, true)).to.equal(nil)
		end)

		it(
			"keeps its words off the coin and the card, on two lines at need, with takeWordsClear",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[Rules.WORDS_FLAG]).to.equal(true)
				expect(Rules.twoLines("Take the Epic cat")).to.equal("Take the\nEpic cat")
				expect(Rules.twoLines("Take the cat")).to.equal("Take\nthe cat")
				expect(Rules.twoLines("Take")).to.equal("Take")
				-- the Studio look on issue 4825: iphone_13, the cat high, the coin right of the arrow, the card left of it
				local screen = Vector2.new(750, 390)
				local arrow = { min = Vector2.new(310, 6), max = Vector2.new(394, 107) }
				local pills = { Vector2.new(240, 42), Vector2.new(130, 66) }
				local coin = { min = Vector2.new(600, 20), max = Vector2.new(720, 60) }
				local card = { min = Vector2.new(20, 40), max = Vector2.new(300, 220) }
				local which, box = Rules.wordsAt(arrow, pills, screen, {})
				expect(which).to.equal(1)
				expect((box :: Rules.Box).min.X > arrow.max.X).to.equal(true)
				which, box = Rules.wordsAt(arrow, pills, screen, { coin })
				expect(which).to.equal(1)
				expect((box :: Rules.Box).max.X < arrow.min.X).to.equal(true)
				which, box = Rules.wordsAt(arrow, pills, screen, { coin, card })
				expect(which).to.equal(2)
				expect(Rules.fits(box :: Rules.Box, screen, { coin, card })).to.equal(true)
				local wall = { min = Vector2.new(396, 0), max = Vector2.new(750, 390) }
				expect(Rules.wordsAt(arrow, pills, screen, { wall, card })).to.equal(nil)
				expect(Rules.pill(Vector2.new(100, 20))).to.equal(Vector2.new(133, 32))
			end
		)

		it("fits only whole on the screen and off the HUD", function()
			local screen = Vector2.new(700, 330)
			local box = { min = Vector2.new(300, 50), max = Vector2.new(380, 140) }
			expect(Rules.fits(box, screen, {})).to.equal(true)
			local hud = { min = Vector2.new(370, 0), max = Vector2.new(500, 60) }
			expect(Rules.fits(box, screen, { hud })).to.equal(false)
			local high = { min = Vector2.new(300, -1), max = Vector2.new(380, 90) }
			expect(Rules.fits(high, screen, {})).to.equal(false)
		end)
	end)
end
