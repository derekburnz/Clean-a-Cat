--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ScrollTrackRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScrollTrackRules")) :: any

return function()
	describe("ScrollTrackRules (issue 3513)", function()
		it("hides the thumb when nothing overflows", function()
			expect(ScrollTrackRules.thumb(300, 300, 0, 1).show).to.equal(false)
			expect(ScrollTrackRules.thumb(300, 301, 0, 1).show).to.equal(false)
			expect(ScrollTrackRules.thumb(0, 500, 0, 1).show).to.equal(false)
		end)

		it("sizes the thumb to the share shown, never under its least", function()
			expect(ScrollTrackRules.thumb(300, 600, 0, 1).size).to.equal(0.5)
			expect(ScrollTrackRules.thumb(100, 10000, 0, 1).size).to.equal(ScrollTrackRules.LEAST)
		end)

		it(
			"moves the thumb from the top to the bottom as the list scrolls, under a UIScale",
			function()
				expect(ScrollTrackRules.thumb(300, 600, 0, 1).top).to.equal(0)
				expect(ScrollTrackRules.thumb(300, 600, 300, 1).top).to.equal(0.5)
				-- on-screen px are half the list's own under a 0.5 scale: 600 own px is the end
				expect(ScrollTrackRules.thumb(300, 600, 600, 0.5).top).to.equal(0.5)
				expect(ScrollTrackRules.thumb(300, 600, 9999, 1).top).to.equal(0.5)
			end
		)

		it("turns a thumb place back into the list's position", function()
			local t = ScrollTrackRules.thumb(300, 900, 0, 0.5)
			local pos = ScrollTrackRules.posFor((1 - t.size) / 2, t.size, 300, 900, 0.5)
			expect(math.abs(pos - 600) < 0.001).to.equal(true)
			expect(ScrollTrackRules.posFor(-1, t.size, 300, 900, 0.5)).to.equal(0)
			expect(ScrollTrackRules.posFor(0.5, 1, 300, 300, 1)).to.equal(0)
		end)
	end)
end
