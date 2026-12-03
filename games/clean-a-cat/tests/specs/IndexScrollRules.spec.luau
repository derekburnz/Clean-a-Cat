--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local IndexScrollRules = require(Shared:WaitForChild("IndexScrollRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("IndexScrollRules (issue 1459)", function()
		it("counts a row's cards the way the grid lays them out", function()
			expect(IndexScrollRules.columns(896, 120, 8)).to.equal(7) -- a phone: 7 cards and 6 gaps fill 888
			expect(IndexScrollRules.columns(887, 120, 8)).to.equal(6)
			expect(IndexScrollRules.columns(876, 120, 12)).to.equal(6) -- the full size cards
			expect(IndexScrollRules.columns(40, 120, 8)).to.equal(1)
			expect(IndexScrollRules.columns(100, 0, 0)).to.equal(1)
		end)

		it("adds the rows, the gaps between them and the padding", function()
			expect(IndexScrollRules.total(30, 7, 110, 16, 8, 4)).to.equal(8 + 5 * 110 + 4 * 16 + 4)
			expect(IndexScrollRules.total(7, 7, 110, 16, 8, 4)).to.equal(8 + 110 + 4)
			expect(IndexScrollRules.total(8, 7, 110, 16, 8, 4)).to.equal(8 + 2 * 110 + 16 + 4)
			expect(IndexScrollRules.total(0, 7, 110, 16, 8, 4)).to.equal(12)
		end)

		it("keeps the top bar, the coin pill and the X clear", function()
			-- 844 x 390 at the smallest scale: 520 design px high, less 64 real px, the pill, the overhang and the window
			local room = IndexScrollRules.room(390 / 0.75, 0.75, 146)
			expect(math.abs(room - (520 - 64 / 0.75 - 56 - 20 - 146)) < 0.001).to.equal(true)
			expect(room > 110 + 12).to.equal(true) -- more than one whole row
			-- a shorter screen has less, a taller one more
			expect(IndexScrollRules.room(338 / 0.75, 0.75, 146) < room).to.equal(true)
			expect(IndexScrollRules.room(744 / 0.885, 0.885, 174) > room).to.equal(true)
		end)

		it("shows a grid that fits whole, and scrolls one that does not", function()
			local shown, scrolls = IndexScrollRules.shown(200, 212, 122)
			expect(shown).to.equal(200)
			expect(scrolls).to.equal(false)
			shown, scrolls = IndexScrollRules.shown(626, 212, 122)
			expect(shown).to.equal(212)
			expect(scrolls).to.equal(true)
			-- never less than one whole row, however short the screen
			shown, scrolls = IndexScrollRules.shown(626, 60, 122)
			expect(shown).to.equal(122)
			expect(scrolls).to.equal(true)
		end)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[IndexScrollRules.FLAG]).to.equal(true)
		end)
	end)
end
