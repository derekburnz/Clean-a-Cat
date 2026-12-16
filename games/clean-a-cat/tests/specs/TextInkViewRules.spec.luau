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
	describe("TextInkViewRules.cover (issue 3297)", function()
		it("is thinner than the outline and at least 1 px", function()
			for thickness = 2, 40 do
				local cover = TextInkViewRules.cover(thickness)
				expect(cover >= 1).to.equal(true)
				expect(cover < thickness).to.equal(true)
			end
		end)

		it("hides letters up to three quarters of the outline away", function()
			expect(TextInkViewRules.cover(2)).to.equal(1)
			expect(TextInkViewRules.cover(4)).to.equal(3)
			expect(TextInkViewRules.cover(5.2)).to.equal(3)
			expect(TextInkViewRules.cover(12)).to.equal(9)
		end)
	end)

	describe("TextInkViewRules.plugs (issue 2715)", function()
		it("leaves an outline thinner than every hole alone", function()
			expect((TextInkViewRules.plugs(1, 30))).to.equal(false)
			expect((TextInkViewRules.plugs(2, 60))).to.equal(false)
			expect((TextInkViewRules.plugs(4, 0))).to.equal(false)
		end)

		it("plugs an outline that folds in the thinnest holes", function()
			local ok, edge, reach = TextInkViewRules.plugs(6, 30)
			expect(ok).to.equal(true)
			expect(edge).to.equal(2)
			expect(reach).to.equal(4)
			ok, edge, reach = TextInkViewRules.plugs(2, 20)
			expect(ok).to.equal(true)
			expect(edge).to.equal(1)
			expect(reach).to.equal(1)
		end)

		it("keeps every plug inside the outline, its own edge at most half of it", function()
			for size = 6, 120 do
				for thickness = 2, 30 do
					local ok, edge, reach = TextInkViewRules.plugs(thickness, size)
					if ok then
						expect(edge >= 1).to.equal(true)
						expect(edge <= thickness / 2).to.equal(true)
						expect(edge + reach).to.equal(thickness)
						expect(reach >= thickness / 2).to.equal(true)
					end
				end
			end
		end)

		it("plugs the rule's own outline at every size", function()
			for size = 10, 120 do
				expect((TextInkViewRules.plugs(TextInkViewRules.thickness(size), size))).to.equal(
					true
				)
			end
		end)
	end)

	describe("TextInkViewRules.plugText", function()
		it("turns every rich text colour into the outline's", function()
			expect(TextInkViewRules.plugText('<font color="#ff0000"><s>99</s></font> 49', "5a2a30")).to.equal(
				'<font color="#5a2a30"><s>99</s></font> 49'
			)
			expect(
				TextInkViewRules.plugText("<font size='20' color='rgb(1,2,3)'>x</font>", "000000")
			).to.equal("<font size='20' color='#000000'>x</font>")
		end)

		it("leaves plain words alone", function()
			expect(TextInkViewRules.plugText("Paid 199 Robux", "000000")).to.equal("Paid 199 Robux")
		end)
	end)
	describe("TextInkViewRules.drawn (textSizeFit, issues 2980, 2982)", function()
		it("grows the words by the player's text size", function()
			expect(TextInkViewRules.drawn(20, 1)).to.equal(20)
			expect(TextInkViewRules.drawn(20, 1.5)).to.equal(30)
		end)

		it("holds them at the size constraint's floor, as the TV captions draw", function()
			-- a HUD caption of TextSize 15 under Kit.minText's 19 draws at 19: its outline must be 0.2 of 19
			expect(TextInkViewRules.drawn(15, 1, 19, 100)).to.equal(19)
			expect(TextInkViewRules.thickness(TextInkViewRules.drawn(15, 1, 19, 100))).to.equal(4)
			expect(TextInkViewRules.drawn(20, 1.5, 19, 100)).to.equal(30)
		end)

		it("keeps them under a MaxTextSize, never under its MinTextSize", function()
			expect(TextInkViewRules.drawn(40, 1.5, 10, 50)).to.equal(50)
			expect(TextInkViewRules.drawn(10, 1, 30, 20)).to.equal(30)
		end)
	end)
end
