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
