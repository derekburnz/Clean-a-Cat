--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local RecapHireRules = require(Shared:WaitForChild("RecapHireRules"))
	local RecapPickRules = require(Shared:WaitForChild("RecapPickRules"))
	local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
	local Wallet = require(Shared:WaitForChild("Wallet"))

	local function on(_flag: string): boolean
		return true
	end
	local function off(flag: string): boolean
		return flag ~= RecapHireRules.JO.flag
			and flag ~= RecapHireRules.DAILY.flag
			and flag ~= RecapHireRules.SHAMPOO.flag
	end

	describe("RecapHireRules (recapHire, issue 5168)", function()
		it("shows Jo on the card while he can be hired", function()
			expect(RecapHireRules.wanted("hireJo", nil, false, on)).to.equal(RecapHireRules.JO)
			expect(RecapHireRules.wanted("hireJo", false, false, on)).to.equal(RecapHireRules.JO)
		end)

		it("shows the Daily gift while one can be claimed (recapDaily, issue 5354)", function()
			expect(RecapHireRules.wanted("checkin", nil, false, on)).to.equal(RecapHireRules.DAILY)
			expect(RecapHireRules.wanted("checkin", nil, true, on)).to.equal(nil)
			expect(RecapHireRules.wanted("checkin", true, false, on)).to.equal(nil)
		end)

		it("keeps each quest to its own switch", function()
			local function only(flag: string): (string) -> boolean
				return function(asked: string): boolean
					return asked == flag
				end
			end
			local jo, daily = RecapHireRules.JO, RecapHireRules.DAILY
			expect(RecapHireRules.wanted("hireJo", nil, false, only(jo.flag))).to.equal(jo)
			expect(RecapHireRules.wanted("checkin", nil, false, only(jo.flag))).to.equal(nil)
			expect(RecapHireRules.wanted("checkin", nil, false, only(daily.flag))).to.equal(daily)
			expect(RecapHireRules.wanted("hireJo", nil, false, only(daily.flag))).to.equal(nil)
		end)

		it(
			"does not with too few coins, once it is done, on another quest or switched off",
			function()
				expect(RecapHireRules.wanted("hireJo", nil, true, on)).to.equal(nil)
				expect(RecapHireRules.wanted("hireJo", true, false, on)).to.equal(nil)
				expect(RecapHireRules.wanted("wash1", nil, false, on)).to.equal(nil)
				expect(RecapHireRules.wanted("secondTub", nil, false, on)).to.equal(nil)
				expect(RecapHireRules.wanted(nil, nil, false, on)).to.equal(nil)
				expect(RecapHireRules.wanted("hireJo", nil, false, off)).to.equal(nil)
				expect(RecapHireRules.wanted("checkin", nil, false, off)).to.equal(nil)
				expect(RecapHireRules.wanted("shampooUse", nil, false, off)).to.equal(nil)
			end
		)

		it("opens the tapped quest's window and none for another way the card closes", function()
			expect(RecapHireRules.opens("hire")).to.equal("Helpers")
			expect(RecapHireRules.opens("daily")).to.equal("Checkin")
			expect(RecapHireRules.opens("claim")).to.equal(nil)
			expect(RecapHireRules.opens(nil)).to.equal(nil)
		end)

		it("names Jo's price only with its own switch, and only for Jo (recapHireNow)", function()
			local jo, daily = RecapHireRules.JO, RecapHireRules.DAILY
			expect(RecapHireRules.price(jo, 300, on)).to.equal(300)
			expect(RecapHireRules.price(jo, nil, on)).to.equal(nil)
			expect(RecapHireRules.price(daily, 300, on)).to.equal(nil)
			expect(RecapHireRules.price(nil, 300, on)).to.equal(nil)
			expect(RecapHireRules.price(jo, 300, function(flag: string): boolean
				return flag ~= RecapHireRules.NOW_FLAG
			end)).to.equal(nil)
			expect(RecapHireRules.paid(RecapHireRules.now(jo))).to.equal(jo)
			expect(RecapHireRules.opens(RecapHireRules.now(jo))).to.equal(nil)
			expect(RecapHireRules.paid(jo.how)).to.equal(nil)
			expect(RecapHireRules.paid("claim")).to.equal(nil)
			expect(RecapHireRules.paid(nil)).to.equal(nil)
		end)

		it("sells the shampoo from the card with its price (recapShampoo, issue 5416)", function()
			local shampoo = RecapHireRules.SHAMPOO
			expect(RecapHireRules.wanted("shampooUse", nil, false, on)).to.equal(shampoo)
			expect(RecapHireRules.wanted("shampooUse", true, false, on)).to.equal(nil)
			expect(RecapHireRules.wanted("shampooUse", nil, true, on)).to.equal(nil)
			expect(RecapHireRules.price(shampoo, 10, on)).to.equal(10)
			expect(RecapHireRules.price(shampoo, nil, on)).to.equal(nil)
			expect(RecapHireRules.paid(RecapHireRules.now(shampoo))).to.equal(shampoo)
			expect(RecapHireRules.opens(shampoo.how)).to.equal("Supplies")
			expect(RecapHireRules.opens(RecapHireRules.now(shampoo))).to.equal(nil)
			expect(RecapHireRules.of(shampoo.face)).to.equal(shampoo)
		end)

		it("sells it only while none is held and the coins are there", function()
			local function with(coins: number, held: string?, first: boolean?)
				return function(name: string): unknown
					return ({
						[Wallet.ATTRIBUTE] = coins,
						[SupplyRules.ATTRIBUTE] = held,
						[SupplyRules.FIRST_ATTRIBUTE] = first,
					} :: { [string]: any })[name]
				end
			end
			local held = SupplyRules.text({ [SupplyRules.SHAMPOO] = 2 })
			expect(RecapHireRules.canBuy(with(85, nil, true), on)).to.equal(true)
			expect(RecapHireRules.canBuy(with(85, held, true), on)).to.equal(false)
			expect(RecapHireRules.canBuy(with(1, nil, nil), on)).to.equal(false)
			expect(RecapHireRules.canBuy(with(85, nil, true), function(flag: string): boolean
				return flag ~= "shampooOn"
			end)).to.equal(false)
		end)

		it("counts a hire by a word we know, whatever the client sends", function()
			expect(RecapHireRules.place("recap")).to.equal("recap")
			expect(RecapHireRules.place(nil)).to.equal("window")
			expect(RecapHireRules.place("Someone")).to.equal("window")
			expect(RecapHireRules.place({ "recap" })).to.equal("window")
		end)

		it("tells the quest's button from a waiting cat", function()
			expect(RecapHireRules.of(RecapHireRules.JO.face)).to.equal(RecapHireRules.JO)
			expect(RecapHireRules.of(RecapHireRules.DAILY.face)).to.equal(RecapHireRules.DAILY)
			local cat: RecapPickRules.Face =
				{ place = 2, cat = "HireJo", rarity = "Common", isNew = false }
			expect(RecapHireRules.of(cat)).to.equal(nil)
		end)

		it("keeps the words where they fit, then the picture, then nothing", function()
			expect(RecapHireRules.inside(200, 170, 60)).to.equal(170)
			expect(RecapHireRules.inside(170, 170, 60)).to.equal(170)
			expect(RecapHireRules.inside(169, 170, 60)).to.equal(60)
			expect(RecapHireRules.inside(59, 170, 60)).to.equal(nil)
		end)
	end)
end
