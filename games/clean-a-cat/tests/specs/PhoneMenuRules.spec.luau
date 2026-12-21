--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PhoneMenuRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PhoneMenuRules"))

return function()
	describe("PhoneMenuRules (phoneMenu, issue 3834)", function()
		it("makes the 2x money and Starter buttons offer tiles on a phone only", function()
			expect(PhoneMenuRules.offer(true, true, "CoinBoost", false)).to.equal(true)
			expect(PhoneMenuRules.offer(true, true, "Starter", true)).to.equal(true)
			-- the Starter Pack stays its own ad when starterTile did not make it a button
			expect(PhoneMenuRules.offer(true, true, "Starter", false)).to.equal(false)
			expect(PhoneMenuRules.offer(true, false, "CoinBoost", false)).to.equal(false)
			expect(PhoneMenuRules.offer(false, true, "CoinBoost", false)).to.equal(false)
			expect(PhoneMenuRules.offer(true, true, "Shop", true)).to.equal(false)
		end)

		it("puts the Starter Pack at the corner, after the 2x money", function()
			expect(PhoneMenuRules.order("CoinBoost")).to.equal(1)
			expect(PhoneMenuRules.order("Starter")).to.equal(2)
			expect(PhoneMenuRules.order("Shop")).to.equal(nil)
		end)

		it("swaps each coin pass picture for its HUD picture only with the switch", function()
			expect(PhoneMenuRules.boostIcon(true, "ShopCoins2x")).to.equal("Boost2x")
			expect(PhoneMenuRules.boostIcon(true, "ShopCoins4x")).to.equal("Boost4x")
			expect(PhoneMenuRules.boostIcon(false, "ShopCoins2x")).to.equal("ShopCoins2x")
			expect(PhoneMenuRules.boostIcon(true, "ShopStarterPet")).to.equal("ShopStarterPet")
			local words: { [string]: string } = PhoneMenuRules.BOOST_WORDS :: any
			for _, shop in { "ShopCoins2x", "ShopCoins3x", "ShopCoins4x" } do
				expect(words[PhoneMenuRules.boostIcon(true, shop)]).never.to.equal(nil)
			end
		end)

		it("gives every line the widest gap", function()
			expect(PhoneMenuRules.lineGap({ 8, 14, 11 }, 8)).to.equal(14)
			expect(PhoneMenuRules.lineGap({}, 8)).to.equal(8)
			expect(PhoneMenuRules.lineGap({ 3 }, 8)).to.equal(8)
		end)

		it(
			"stands under the goal card, and steps left of the jump button when it would reach it",
			function()
				-- iPhone sized: room above the jump button
				local right, top = PhoneMenuRules.spot(202, 822, 6, 60, 300, 749)
				expect(right).to.equal(822)
				expect(top).to.equal(208)
				-- Galaxy A06: the tiles would come down beside the jump button, so they step left of it
				right, top = PhoneMenuRules.spot(200, 683, 6, 60, 248, 610)
				expect(right).to.equal(610 - PhoneMenuRules.JUMP_CLEAR)
				expect(top).to.equal(206)
				-- no jump button: no step
				right = PhoneMenuRules.spot(200, 683, 6, 60, nil, nil)
				expect(right).to.equal(683)
			end
		)
	end)
end
