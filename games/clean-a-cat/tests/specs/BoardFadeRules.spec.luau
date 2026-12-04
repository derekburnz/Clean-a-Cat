--!strict
return function()
	local BoardFadeRules = require(game:GetService("ReplicatedStorage").Shared.BoardFadeRules)

	local HALF = Vector3.new(3, 2, 0.25) -- a board 6 wide, 4 tall, half a stud thick

	describe("BoardFadeRules.crosses", function()
		it("is true when the line goes through the board", function()
			expect(BoardFadeRules.crosses(Vector3.new(0, 0, -10), Vector3.new(0, 0, 10), HALF)).to.equal(
				true
			)
			expect(BoardFadeRules.crosses(Vector3.new(2, 1, -8), Vector3.new(-2, -1, 6), HALF)).to.equal(
				true
			)
		end)

		it("is false when both ends are on the same side", function()
			expect(BoardFadeRules.crosses(Vector3.new(0, 0, -10), Vector3.new(1, 0, -2), HALF)).to.equal(
				false
			)
			expect(BoardFadeRules.crosses(Vector3.new(0, 0, 3), Vector3.new(2, 1, 12), HALF)).to.equal(
				false
			)
		end)

		it("is false when the line passes beside or over the board", function()
			expect(BoardFadeRules.crosses(Vector3.new(5, 0, -10), Vector3.new(5, 0, 10), HALF)).to.equal(
				false
			)
			expect(BoardFadeRules.crosses(Vector3.new(0, 3, -10), Vector3.new(0, 3, 10), HALF)).to.equal(
				false
			)
			expect(BoardFadeRules.crosses(Vector3.new(4, 0, -1), Vector3.new(12, 0, 1), HALF)).to.equal(
				false
			)
		end)

		it("counts a point inside the box", function()
			expect(BoardFadeRules.crosses(Vector3.new(0, 0, 0), Vector3.new(0, 0, 9), HALF)).to.equal(
				true
			)
			expect(BoardFadeRules.crosses(Vector3.new(1, 1, 0), Vector3.new(1, 1, 0), HALF)).to.equal(
				true
			)
		end)

		it("is false for a number that is not one", function()
			local nan = 0 / 0
			expect(BoardFadeRules.crosses(Vector3.new(nan, 0, -10), Vector3.new(0, 0, 10), HALF)).to.equal(
				false
			)
			expect(
				BoardFadeRules.crosses(
					Vector3.new(0, 0, -10),
					Vector3.new(0, 0, 10),
					Vector3.new(3, -1, 1)
				)
			).to.equal(false)
		end)
	end)

	describe("BoardFadeRules.next", function()
		it("goes to see-through in steps and stops there", function()
			local level = 0
			for _ = 1, 10 do
				level = BoardFadeRules.next(level, true)
			end
			expect(level).to.equal(BoardFadeRules.SEE_THROUGH)
			expect(BoardFadeRules.next(0, true)).to.equal(BoardFadeRules.STEP)
		end)

		it("comes back to solid in steps and stops there", function()
			local level = BoardFadeRules.SEE_THROUGH
			for _ = 1, 10 do
				level = BoardFadeRules.next(level, false)
			end
			expect(level).to.equal(0)
		end)

		it("starts from solid for a number that is not one", function()
			expect(BoardFadeRules.next(0 / 0, false)).to.equal(0)
			expect(BoardFadeRules.next(5, false)).to.equal(
				BoardFadeRules.SEE_THROUGH - BoardFadeRules.STEP
			)
		end)
	end)
end
