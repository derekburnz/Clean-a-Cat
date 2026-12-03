--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BodyTextRules = require(Shared:WaitForChild("BodyTextRules")) :: any

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 0.005
	end

	describe("BodyTextRules (issue 1461)", function()
		it("adds up the body font's own letter widths", function()
			expect(BodyTextRules.ems("")).to.equal(0)
			expect(near(BodyTextRules.ems("+30%"), 0.6 * 3 + 0.945)).to.equal(true)
			-- the pet tile's widest line: 8.64 ems, 123 px at the 14.25 px a phone draws it
			expect(near(BodyTextRules.ems("+30% helper coins"), 8.643)).to.equal(true)
			expect(near(BodyTextRules.width("+30% helper coins", 14.25), 8.643 * 14.25)).to.equal(
				true
			)
			-- a narrow letter is narrower than a wide one
			expect(BodyTextRules.ems("ill") < BodyTextRules.ems("mom")).to.equal(true)
		end)

		it(
			"counts a letter it has no width for as an average one, and a symbol as a wide one",
			function()
				expect(near(BodyTextRules.ems("·"), 0.6)).to.equal(true)
				expect(near(BodyTextRules.ems("é"), 0.6)).to.equal(true)
				expect(near(BodyTextRules.ems("★"), 1.15)).to.equal(true)
			end
		)

		it("says whether a line fits its box, with a little room to spare", function()
			-- a phone's pet tile is 159 design px inside at text size 19: the long helper line does not fit
			expect(BodyTextRules.fits("+30% helper coins", 19, 159)).to.equal(false)
			expect(BodyTextRules.fits("+30% helper", 19, 159)).to.equal(true)
			-- the small phone's is 127: the short lines still fit
			expect(BodyTextRules.fits("+30% helper", 19, 127)).to.equal(true)
			expect(BodyTextRules.fits("+40% tips", 19, 127)).to.equal(true)
			-- the full size tile is 173: the long line fits
			expect(BodyTextRules.fits("+30% helper coins", 19, 173)).to.equal(true)
			-- room to spare: a line exactly as wide as its box does not count as fitting
			local exact = BodyTextRules.width("+30% helper coins", 19)
			expect(BodyTextRules.fits("+30% helper coins", 19, exact)).to.equal(false)
		end)
	end)
end
