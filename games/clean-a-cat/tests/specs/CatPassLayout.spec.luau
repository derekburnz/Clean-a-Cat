--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local CatPassLayout = require(Client:WaitForChild("UI"):WaitForChild("CatPassLayout")) :: any

	describe("CatPassLayout.rowSpacer", function()
		it("makes the rows ROW_GAP apart with the list's padding either side", function()
			expect(CatPassLayout.rowSpacer(2) + 2 * 2).to.equal(CatPassLayout.ROW_GAP)
			expect(CatPassLayout.rowSpacer(6) + 2 * 6).to.equal(CatPassLayout.ROW_GAP)
		end)
		it("is never negative", function()
			expect(CatPassLayout.rowSpacer(10)).to.equal(0)
		end)
	end)

	describe("CatPassLayout.card", function()
		it(
			"centres the picture in the top 60 percent and leaves the bottom 40 to the words",
			function()
				local fit = CatPassLayout.card(128, 62, 17)
				expect(fit.picMiddle).to.equal(128 * 0.6 / 2)
				expect(fit.wordsRoom).to.equal(51)
				expect(fit.picSize).to.equal(62)
				expect(fit.picSize <= 128 * 0.6).to.equal(true)
			end
		)
		it("shrinks the picture to fit a short card, and keeps the words readable", function()
			local fit = CatPassLayout.card(86, 62, 17)
			expect(fit.picSize <= 86 * 0.6 - CatPassLayout.PIC_MARGIN).to.equal(true)
			expect(fit.wordsSize >= CatPassLayout.MIN_WORDS).to.equal(true)
		end)
		it(
			"(shortMenuFit) leaves room for two lines of words with the picture in the top half",
			function()
				local fit = CatPassLayout.card(86, 40, 17, CatPassLayout.SHORT_PIC_SHARE)
				expect(fit.picMiddle).to.equal(86 * 0.5 / 2)
				expect(fit.wordsRoom - 3 >= 2 * fit.wordsSize * 1.1).to.equal(true) -- two lines with their spacing
				expect(fit.picSize <= 86 * 0.5 - CatPassLayout.PIC_MARGIN).to.equal(true)
			end
		)
	end)

	describe("CatPassLayout.picture", function()
		local function has(name: string): boolean
			return name == "Coins" or name == "Bow" or name == "Crate"
		end
		it("keeps a reward's own picture", function()
			expect(CatPassLayout.picture("Coins", nil, nil, has)).to.equal("Coins")
		end)
		it("shows the kind's picture when its own is missing", function()
			expect(CatPassLayout.picture("OutfitCrown", "outfit", nil, has)).to.equal("Bow")
			expect(CatPassLayout.picture("CrateRoyal", nil, "royal", has)).to.equal("Crate")
			expect(CatPassLayout.picture("Mystery", nil, nil, has)).to.equal("Gift")
		end)
	end)
end
