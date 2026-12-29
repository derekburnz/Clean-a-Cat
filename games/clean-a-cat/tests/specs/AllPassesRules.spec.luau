--!strict
return function()
	local AllPassesRules = require(game:GetService("ReplicatedStorage").Shared.AllPassesRules)

	local KEYS = {
		"DoubleCoins",
		"TripleCoins",
		"QuadCoins",
		"SecondBuilder",
		"GoldenSponge",
		"Lou",
		"SecondPetSlot",
	}
	local PRICES: { [string]: number } = {
		DoubleCoins = 10,
		TripleCoins = 39,
		QuadCoins = 79,
		SecondBuilder = 299,
		GoldenSponge = 99,
		Lou = 249,
		SecondPetSlot = 249,
	}

	local function made(key: string): boolean
		return key ~= "QuadCoins" -- as on live today: 4x not made yet
	end
	local function allMade(_key: string): boolean
		return true
	end
	local function owning(list: { string }): (key: string) -> boolean
		return function(key: string): boolean
			return table.find(list, key) ~= nil
		end
	end
	local function flags(list: { string }): (flag: string) -> boolean
		return function(flag: string): boolean
			return table.find(list, flag) ~= nil
		end
	end
	local function priceOf(key: string): number?
		return PRICES[key]
	end

	describe("AllPassesRules", function()
		it("has no id outside the dev and live games", function()
			expect(AllPassesRules.id()).to.equal(nil)
			expect(AllPassesRules.KEY).to.equal("AllPasses")
		end)

		it("covers every made pass but itself, also one made later", function()
			expect(AllPassesRules.covers("SecondBuilder", made)).to.equal(true)
			expect(AllPassesRules.covers("QuadCoins", made)).to.equal(false)
			expect(AllPassesRules.covers("QuadCoins", allMade)).to.equal(true)
			expect(AllPassesRules.covers("SomeNewPass", allMade)).to.equal(true)
			expect(AllPassesRules.covers(AllPassesRules.KEY, allMade)).to.equal(false)
		end)

		it("sells a coin rung one by one only with its ladder switches", function()
			expect(AllPassesRules.sellable("DoubleCoins", flags({}))).to.equal(true)
			expect(AllPassesRules.sellable("TripleCoins", flags({}))).to.equal(false)
			expect(AllPassesRules.sellable("TripleCoins", flags({ "coinLadder" }))).to.equal(true)
			expect(AllPassesRules.sellable("QuadCoins", flags({ "coinLadder" }))).to.equal(false)
			expect(AllPassesRules.sellable("QuadCoins", flags({ "coinLadder", "quadCoins" }))).to.equal(
				true
			)
		end)

		it("counts the real one by one total of what a new player would buy", function()
			local value =
				AllPassesRules.value(KEYS, made, owning({}), flags({ "coinLadder" }), priceOf, 599)
			assert(value, "a new player saves")
			expect(value.each).to.equal(945)
			expect(value.saves).to.equal(346)
			expect(value.percent).to.equal(35) -- 36.6, down to a multiple of 5 (issue 2863)
			expect(#value.keys).to.equal(6)
			local a, b = AllPassesRules.words(value)
			expect(a).to.equal("945 one by one")
			expect(b).to.equal("Save 346 (35%)")
		end)

		it("counts only the passes this player does not own", function()
			local value = AllPassesRules.value(
				KEYS,
				made,
				owning({ "DoubleCoins", "SecondBuilder" }),
				flags({ "coinLadder" }),
				priceOf,
				599
			)
			assert(value, "still saves")
			expect(value.each).to.equal(636)
			expect(value.saves).to.equal(37)
			expect(value.percent).to.equal(5)
		end)

		it("leaves out a rung that cannot be bought one by one", function()
			local value = AllPassesRules.value(KEYS, allMade, owning({}), flags({}), priceOf, 599)
			assert(value, "saves")
			expect(value.each).to.equal(945 - 39) -- no 3x or 4x without their switches
		end)

		it("shows nothing when it saves nothing", function()
			expect(
				AllPassesRules.value(
					KEYS,
					made,
					owning({ "SecondBuilder", "Lou" }),
					flags({ "coinLadder" }),
					priceOf,
					599
				)
			).to.equal(nil) -- 397 left, under 599
			expect(AllPassesRules.value(KEYS, made, owning({}), flags({}), priceOf, 906)).to.equal(
				nil
			) -- equal
		end)

		it("never guesses a price", function()
			expect(AllPassesRules.value(KEYS, made, owning({}), flags({}), priceOf, nil)).to.equal(
				nil
			)
			local function missing(key: string): number?
				return if key == "Lou" then nil else PRICES[key]
			end
			expect(AllPassesRules.value(KEYS, made, owning({}), flags({}), missing, 599)).to.equal(
				nil
			)
		end)
		it(
			"counts regular prices while the launch sale is on, and the total says so (issue 2858)",
			function()
				local SALE: { [string]: number } = {
					DoubleCoins = 5,
					TripleCoins = 20,
					QuadCoins = 50,
					SecondBuilder = 99,
					GoldenSponge = 25,
					Lou = 99,
					SecondPetSlot = 99,
				}
				local function saleOf(key: string): number?
					return SALE[key]
				end
				-- on sale prices alone the passes add up to 397, under 399: no card
				expect(
					AllPassesRules.value(
						KEYS,
						allMade,
						owning({}),
						flags({ "coinLadder", "quadCoins" }),
						saleOf,
						399
					)
				).to.equal(nil)
				local value = AllPassesRules.value(
					KEYS,
					allMade,
					owning({}),
					flags({ "coinLadder", "quadCoins", "launchSale" }),
					saleOf,
					399
				)
				assert(value, "saves at regular prices")
				expect(value.each).to.equal(25 + 50 + 100 + 299 + 99 + 299 + 199)
				expect(value.saves).to.equal(672)
				expect(value.percent).to.equal(60)
				expect(value.regular).to.equal(true)
				local a, b = AllPassesRules.words(value)
				expect(a).to.equal("1071 at regular prices")
				expect(b).to.equal("Save 672 (60%)") -- short: it stands beside the price button (issue 4615)
				-- an unpriced pass still hides it
				local function missing(key: string): number?
					return if key == "Lou" then nil else SALE[key]
				end
				expect(
					AllPassesRules.value(
						KEYS,
						allMade,
						owning({}),
						flags({ "launchSale" }),
						missing,
						399
					)
				).to.equal(nil)
			end
		)

		it("says only the percent to a player whose own price is another one (ownPrice)", function()
			local value =
				AllPassesRules.value(KEYS, made, owning({}), flags({ "coinLadder" }), priceOf, 599)
			assert(value, "a new player saves")
			local same = AllPassesRules.offer(value, 599)
			expect(same.each).to.equal(945)
			expect(same.save).to.equal("Save 346 (35%)")
			local own = AllPassesRules.offer(value, 420)
			expect(own.price).to.equal(420)
			expect(own.each).to.equal(nil)
			expect(own.save).to.equal("Save 35%")
		end)

		it("has no Shop card while the pass is not made or the switch is off", function()
			local on = flags({ "allPasses", "coinLadder" })
			local function withPrice(key: string): number?
				return if key == "AllPasses" then 599 else PRICES[key]
			end
			expect(AllPassesRules.card(KEYS, made, owning({}), on, withPrice, false)).to.equal(nil) -- id 0 here
			expect(AllPassesRules.card(KEYS, made, owning({}), flags({}), withPrice, false)).to.equal(
				nil
			)
		end)
	end)
end
