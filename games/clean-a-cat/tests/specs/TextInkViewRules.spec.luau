--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TextInkViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TextInkViewRules"))

return function()
	describe("TextInkViewRules.thickness", function()
		it("grows with the words, so every size closes the holes the same way", function()
			expect(TextInkViewRules.thickness(19)).to.equal(4)
			expect(TextInkViewRules.thickness(30)).to.equal(6)
			expect(TextInkViewRules.thickness(46)).to.equal(10)
		end)

		it("keeps an edge on tiny words", function()
			expect(TextInkViewRules.thickness(6)).to.equal(TextInkViewRules.LEAST)
			expect(TextInkViewRules.thickness(0)).to.equal(TextInkViewRules.LEAST)
		end)

		it("always closes what it draws", function()
			for size = 1, 120 do
				expect(TextInkViewRules.closes(TextInkViewRules.thickness(size), size)).to.equal(
					true
				)
			end
		end)
	end)

	describe("TextInkViewRules.size", function()
		it("reads TextSize for fixed words", function()
			expect(TextInkViewRules.size(22, false, 40, 2)).to.equal(22)
		end)

		it("reads the drawn height over the screen scale for scaled words", function()
			expect(TextInkViewRules.size(22, true, 30, 1.5)).to.equal(20)
			expect(TextInkViewRules.size(22, true, 30, nil)).to.equal(30)
		end)

		it("falls back to TextSize before scaled words are measured", function()
			expect(TextInkViewRules.size(22, true, 0, 1)).to.equal(22)
			expect(TextInkViewRules.size(22, true, nil, 1)).to.equal(22)
		end)
	end)

	describe("TextInkViewRules.closes", function()
		it("fails the thin outlines that left half filled digits", function()
			expect(TextInkViewRules.closes(3, 30)).to.equal(false)
			expect(TextInkViewRules.closes(2, 19)).to.equal(false)
			expect(TextInkViewRules.closes(6, 30)).to.equal(true)
		end)

		it("takes slack for measured words", function()
			expect(TextInkViewRules.closes(3, 19, 1)).to.equal(true)
		end)
	end)

	describe("TextInkViewRules.hidesHoles", function()
		local L = TextInkViewRules.luminance
		local white = L(1, 1, 1)
		it("counts a cream pill as hiding white words' holes (the coin count's 9)", function()
			expect(TextInkViewRules.hidesHoles(white, L(1, 0.97, 0.9))).to.equal(true)
		end)

		it("leaves a coloured button's words to their window", function()
			expect(TextInkViewRules.hidesHoles(white, L(0.36, 0.77, 0.36))).to.equal(false)
			expect(TextInkViewRules.hidesHoles(white, L(0.2, 0.2, 0.3))).to.equal(false)
		end)

		it("reads the same both ways", function()
			expect(TextInkViewRules.hidesHoles(L(1, 0.97, 0.9), white)).to.equal(true)
		end)
	end)
end
