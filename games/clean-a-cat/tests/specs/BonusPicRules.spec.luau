--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BonusPicRules = require(Shared:WaitForChild("BonusPicRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))

return function()
	describe("BonusPicRules.of", function()
		it("gives each bonus its own picture", function()
			expect(BonusPicRules.of("+20% tip money")).to.equal("Coins")
			expect(BonusPicRules.of("+20% tips")).to.equal("Coins")
			expect(BonusPicRules.of("+5% tips or pay")).to.equal("Coins")
			expect(BonusPicRules.of("+10% rare")).to.equal("Sparkle")
			expect(BonusPicRules.of("+10% patience")).to.equal("Heart")
			expect(BonusPicRules.of("+10% wash")).to.equal("ShopGoldenSponge")
			expect(BonusPicRules.of("+10% helpers")).to.equal("Helper")
			expect(BonusPicRules.of("+30% helper coins")).to.equal("Helper")
			expect(BonusPicRules.of("+30% helper")).to.equal("Helper")
		end)

		it("finds a picture for every line a pet tile can show", function()
			for _, share in { 0.05, 0.2, 0.4 } do
				for _, text in { CrateViewRules.tileLines(share) } do
					expect(BonusPicRules.of(text) ~= nil).to.equal(true)
				end
				for _, text in { CrateViewRules.tileLinesShort(share) } do
					expect(BonusPicRules.of(text) ~= nil).to.equal(true)
				end
				expect(BonusPicRules.of(CrateViewRules.effectShort(share)) ~= nil).to.equal(true)
			end
			for _, word in CrateViewRules.PERK_SHORT do
				expect(BonusPicRules.of(`+10% {word}`) ~= nil).to.equal(true)
			end
			expect(CrateRules.PET_CAP > 0).to.equal(true)
		end)

		it("gives no picture to words that name no bonus", function()
			expect(BonusPicRules.of("Clover")).to.equal(nil)
		end)
	end)
end
