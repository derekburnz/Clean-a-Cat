--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function()
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local OwnPriceRules = require(Shared:WaitForChild("OwnPriceRules"))
	local PassPitchRules = require(Shared:WaitForChild("PassPitchRules"))
	local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))

	local function sale(flag: string): boolean
		return flag == "launchSale"
	end
	local function none(): boolean
		return false
	end

	describe("OwnPriceRules (ownPrice, issue 5146)", function()
		it("is off by default", function()
			expect(LiveFlags.isOnForAll("ownPrice")).to.equal(false)
		end)

		it("takes a real price from Roblox's answer and nothing else", function()
			expect(OwnPriceRules.read({ PriceInRobux = 17, UserBasePriceInRobux = 20 })).to.equal(
				17
			)
			for _, bad in
				{ {}, { PriceInRobux = 0 }, { PriceInRobux = "5" }, { PriceInRobux = 0 / 0 } } :: { any }
			do
				expect(OwnPriceRules.read(bad)).to.equal(nil)
			end
			expect(OwnPriceRules.read(nil)).to.equal(nil)
		end)

		it("shows the own price, and the server's where a read failed", function()
			local server = { a = 10, b = 20, c = 30 }
			local shown = OwnPriceRules.shown(server, { a = 7 }, {})
			expect(shown.a).to.equal(7)
			expect(shown.b).to.equal(20)
			-- prices that are added up change together
			local both = { b = true, c = true }
			expect(OwnPriceRules.shown(server, { b = 14 }, both).b).to.equal(20)
			local whole = OwnPriceRules.shown(server, { b = 14, c = 21 }, both)
			expect(whole.b).to.equal(14)
			expect(whole.c).to.equal(21)
			expect(whole.a).to.equal(10)
		end)

		it("keeps the store's price beside it", function()
			local attributes: { [string]: number } = { X = 7, StorePrice_X = 10, Y = 5 }
			local function get(name: string): unknown
				return attributes[name]
			end
			expect(OwnPriceRules.store(get, "X")).to.equal(10)
			expect(OwnPriceRules.store(get, "Y")).to.equal(5)
		end)

		it("never makes the sale look bigger", function()
			local function card(own: number, store: number, isOn: (string) -> boolean): any
				return ShopViewRules.cards(
					function(key: string): unknown
						return if key == "DoubleCoins" then own else nil
					end,
					none,
					function(flag: string): boolean
						return flag == "passes" or isOn(flag)
					end,
					function(): unknown
						return store
					end
				)[1]
			end
			local same, own = card(5, 5, sale), card(3, 5, sale)
			expect(own.price).to.equal(3)
			expect(own.was).to.equal(25)
			expect(own.off).to.equal("80% off")
			expect(own.off).to.equal(same.off)
			-- the store price is not on sale: a cheaper country is no sale
			expect(card(18, 25, sale).was).to.equal(nil)
			expect(card(18, 25, sale).off).to.equal(nil)
			expect(card(3, 5, none).was).to.equal(nil)
			local pitch = PassPitchRules.sale("CatPass1", 60, sale, 0, 99)
			assert(pitch, "the CatPass is on sale")
			expect(pitch.was).to.equal(199)
			expect(pitch.off).to.equal("50% off")
			expect(PassPitchRules.sale("CatPass1", 150, sale, 0, 199)).to.equal(nil)
		end)
	end)
end
