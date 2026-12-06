--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local RevealRules = require(Shared:WaitForChild("RevealRules"))
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	describe("RevealRules (issue 1748)", function()
		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RevealRules.FLAG]).to.equal(true)
		end)

		it("reads the server's crate pet notice into the card's words", function()
			local rarities: { [string]: string } = { Clover = "Common", Dragon = "Epic" }
			local function rarityOf(name: string): string?
				return rarities[name]
			end
			local card = RevealRules.cardOf(
				"You got Dragon! Epic, +12% when it sits beside you or a helper",
				rarityOf
			)
			assert(card, "a pet card")
			expect(card.name).to.equal("Dragon")
			expect(card.rarity).to.equal("Epic")
			expect(card.more).to.equal("+12% when it sits beside you or a helper")
			expect(RevealRules.word(card.rarity)).to.equal("EPIC!")
			-- not a pet, a rarity that is not the pet's own, or another notice: no card
			expect(RevealRules.cardOf("You got Dragon! Common, +5% on your tips", rarityOf)).to.equal(
				nil
			)
			expect(RevealRules.cardOf("You got Mochi! Rare, +5% on your tips", rarityOf)).to.equal(
				nil
			)
			expect(RevealRules.cardOf("A crate is yours! Tap it to open", rarityOf)).to.equal(nil)
			expect(RevealRules.cardOf("You got Clover!", rarityOf)).to.equal(nil)
		end)

		it("knows every crate pet by the rarity the server names", function()
			for rarity, pets in CrateRules.PETS do
				for _, pet in pets do
					local card = RevealRules.cardOf(
						`You got {pet}! {rarity}, +5% on your tips`,
						CrateRules.rarityOf
					)
					expect(card ~= nil and card.name == pet).to.equal(true)
				end
			end
		end)
	end)
end
