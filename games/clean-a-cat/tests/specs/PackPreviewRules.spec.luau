--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local PackPreviewRules = require(Shared:WaitForChild("PackPreviewRules"))

return function()
	describe("PackPreviewRules", function()
		it("gives every pack two pictures, a spa one only when it holds a spa look", function()
			for _, pack in LooksPackRules.PACKS do
				local pics = PackPreviewRules.picsOf(pack.key)
				expect(#pics).to.equal(2)
				expect(pics[1].icon).to.equal(`PreviewPet_{pack.key}`)
				local spa = pics[2].icon == `PreviewSpa_{pack.key}`
				expect(spa).to.equal(#pack.themes > 0)
			end
		end)

		it("has none for a pass", function()
			expect(#PackPreviewRules.picsOf("DoubleCoins")).to.equal(0)
		end)

		it("fills the room under one row and never grows past the picture's shape", function()
			expect(PackPreviewRules.height(440, 230, 200, 1)).to.equal(210)
			expect(PackPreviewRules.height(900, 230, 200, 1)).to.equal(230)
		end)

		it("leaves the next row of packs in sight", function()
			expect(PackPreviewRules.height(440, 230, 200, 2)).to.equal(210 - PackPreviewRules.PEEK)
		end)

		it("draws nothing in too little room", function()
			expect(PackPreviewRules.height(280, 240, 200, 1)).to.equal(0)
		end)
	end)
end
