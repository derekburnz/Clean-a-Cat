--!strict
return function()
	local EventGachaRules = require(game:GetService("ReplicatedStorage").Shared.EventGachaRules)
	local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Products = require(game:GetService("ReplicatedStorage").Shared.Products)

	-- a random() that returns the given numbers in turn, then the last one forever
	local function seq(list: { number }): () -> number
		local i = 0
		return function()
			i = math.min(i + 1, #list)
			return list[i]
		end
	end

	describe("EventGachaRules (eventGacha, issue 2194)", function()
		it("ships behind two switches that start off, the Robux one held in dev", function()
			for _, flag in { EventGachaRules.FLAG, EventGachaRules.ROBUX_FLAG } do
				expect(table.find(LiveFlags.KEYS, flag)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[flag]).to.equal(true)
			end
		end)

		it("pools exactly the 11 Winter Bells items, each once", function()
			-- (petAccessories) the switched accessories are never rolled: shards buy them
			local rolled = 0
			for _, item in ChristmasRules.ITEMS do
				if item.flag ~= nil then
					expect(EventGachaRules.POOL[item.id]).to.equal(nil)
					continue
				end
				rolled += 1
				expect(EventGachaRules.POOL[item.id]).to.be.ok()
				expect(table.find(EventGachaRules.ORDER, item.id)).to.be.ok()
			end
			expect(#EventGachaRules.ORDER).to.equal(rolled)
		end)

		it(
			"(petAccessories, issue 2995) features the accessories for shards only with their switch on",
			function()
				local function on(_: string): boolean
					return true
				end
				local function off(_: string): boolean
					return false
				end
				expect(#EventGachaRules.featuredNow(off)).to.equal(3)
				expect(#EventGachaRules.featuredNow(on)).to.equal(5)
				expect(EventGachaRules.featuredPrice("SnowGoggles", off)).to.equal(nil)
				expect(EventGachaRules.featuredPrice("SnowGoggles", on)).to.equal(100)
				expect(EventGachaRules.featuredPrice("CozyCape", on)).to.equal(150)
				local rich = EventGachaRules.clean({ shards = 500 })
				expect(EventGachaRules.canBuyWithShards("CozyCape", {}, rich, off)).to.equal(false)
				expect(EventGachaRules.canBuyWithShards("CozyCape", {}, rich, on)).to.equal(true)
				expect(EventGachaRules.canBuyWithShards("CozyCape", { "CozyCape" }, rich, on)).to.equal(
					false
				)
			end
		)

		it("shows every item with chances that add up to 100", function()
			local total = 0
			local list = EventGachaRules.odds()
			expect(#list).to.equal(11)
			for _, entry in list do
				expect(entry.percent > 0).to.equal(true)
				total += entry.percent
			end
			expect(math.abs(total - 100) < 1e-9).to.equal(true)
			expect(EventGachaRules.percentText(12.5)).to.equal("12.5%")
			expect(EventGachaRules.percentText(20 / 3)).to.equal("6.6667%")
			expect(EventGachaRules.percentText(75)).to.equal("75%")
		end)

		it("rolls by the shown list", function()
			local list = EventGachaRules.odds()
			local state = EventGachaRules.clean(nil)
			local first = EventGachaRules.rollOne(state, {}, seq({ 0 }))
			expect(first.id).to.equal(list[1].id)
			local last = EventGachaRules.rollOne(state, {}, seq({ 0.99999 }))
			expect(last.id).to.equal(list[#list].id)
			expect(last.rarity).to.equal("Legendary")
		end)

		it(
			"makes the 20th roll without a Legendary a sure Legendary, and counts it down",
			function()
				local state = EventGachaRules.clean(nil)
				expect(EventGachaRules.sureIn(state)).to.equal(20)
				local owned = {}
				local results = EventGachaRules.roll(state, owned, 19, seq({ 0 }))
				for _, result in results do
					expect(result.rarity).to.equal("Rare")
				end
				expect(EventGachaRules.sureIn(state)).to.equal(1)
				local sure = EventGachaRules.rollOne(state, owned, seq({ 0 }))
				expect(sure.sure).to.equal(true)
				expect(sure.rarity).to.equal("Legendary")
				expect(EventGachaRules.sureIn(state)).to.equal(20)
				expect(state.rolls).to.equal(20)
			end
		)

		it("sets the count back on a lucky Legendary", function()
			local state = EventGachaRules.clean({ rolls = 5, pity = 5, shards = 0 })
			EventGachaRules.rollOne(state, {}, seq({ 0.99 }))
			expect(state.pity).to.equal(0)
		end)

		it("turns a duplicate into shards by rarity, and never adds an owned item twice", function()
			local state = EventGachaRules.clean(nil)
			local owned = { "SantaHat" }
			local result = EventGachaRules.rollOne(state, owned, seq({ 0 }))
			expect(result.id).to.equal("SantaHat")
			expect(result.new).to.equal(false)
			expect(result.shards).to.equal(EventGachaRules.SHARDS.Rare)
			expect(state.shards).to.equal(EventGachaRules.SHARDS.Rare)
			expect(#owned).to.equal(1)
		end)

		it(
			"rolls Jingle as an Epic with jingleEpic on, odds and roll agreeing (issue 2970)",
			function()
				expect(table.find(LiveFlags.KEYS, EventGachaRules.JINGLE_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[EventGachaRules.JINGLE_FLAG]).to.equal(true)
				expect(EventGachaRules.rarityOf("Jingle", false)).to.equal("Legendary")
				expect(EventGachaRules.rarityOf("Jingle", true)).to.equal("Epic")
				expect(EventGachaRules.rarityOf("LitTree", true)).to.equal("Epic")
				local total = 0
				for _, entry in EventGachaRules.odds(true) do
					total += entry.percent
					if entry.id == "Jingle" then
						expect(entry.rarity).to.equal("Epic")
						expect(entry.percent).to.equal(5)
					elseif entry.id == "GingerbreadCounter" then
						expect(entry.rarity).to.equal("Legendary")
						expect(entry.percent).to.equal(5)
					end
				end
				expect(math.abs(total - 100) < 1e-9).to.equal(true)
				local state = EventGachaRules.clean({ pity = EventGachaRules.PITY - 1 })
				local sure = EventGachaRules.rollOneWith(state, {}, seq({ 0.5 }), true)
				expect(sure.id).to.equal("GingerbreadCounter")
				local dupe = EventGachaRules.clean(nil)
				-- Epic covers 75 to 95; Jingle is the fourth Epic, 90 to 95
				local jingle = EventGachaRules.rollOneWith(dupe, { "Jingle" }, seq({ 0.92 }), true)
				expect(jingle.id).to.equal("Jingle")
				expect(jingle.rarity).to.equal("Epic")
				expect(jingle.shards).to.equal(EventGachaRules.SHARDS.Epic)
				expect(dupe.pity).to.equal(1)
			end
		)

		it("turns a new item that could not be given into its shards", function()
			local state = EventGachaRules.clean(nil)
			local result = EventGachaRules.rollOne(state, {}, seq({ 0.99999 }))
			expect(result.id).to.equal("Jingle")
			EventGachaRules.asShards(state, result)
			expect(result.new).to.equal(false)
			expect(result.shards).to.equal(EventGachaRules.SHARDS.Legendary)
			expect(state.shards).to.equal(EventGachaRules.SHARDS.Legendary)
			EventGachaRules.asShards(state, result) -- a duplicate already: nothing more
			expect(state.shards).to.equal(EventGachaRules.SHARDS.Legendary)
		end)

		it("takes only sizes 1, 5 and 10, with a discount on the bigger ones", function()
			expect(EventGachaRules.size(1)).to.equal(1)
			expect(EventGachaRules.size(10)).to.equal(10)
			expect(EventGachaRules.size(2)).to.equal(nil)
			expect(EventGachaRules.size("5")).to.equal(nil)
			expect(EventGachaRules.size(0 / 0)).to.equal(nil)
			local one = EventGachaRules.BELLS[1]
			expect(EventGachaRules.BELLS[5] < one * 5).to.equal(true)
			expect(EventGachaRules.BELLS[10] < one * 10).to.equal(true)
		end)

		it("gives the welcome free roll once (globeGift, issue 3752)", function()
			local state = EventGachaRules.clean(nil)
			expect(state.gift).to.equal(false)
			expect(EventGachaRules.giveWelcome(state)).to.equal(true)
			expect(state.free).to.equal(1)
			expect(EventGachaRules.giveWelcome(state)).to.equal(false)
			expect(state.free).to.equal(1)
			local saved = EventGachaRules.clean(state)
			expect(saved.gift).to.equal(true)
			expect(EventGachaRules.giveWelcome(saved)).to.equal(false)
			local full = EventGachaRules.clean({ free = EventGachaRules.FREE_MAX })
			expect(EventGachaRules.giveWelcome(full)).to.equal(false)
			expect(full.gift).to.equal(false)
		end)

		it("cleans a bad save", function()
			local state = EventGachaRules.clean({ rolls = -3, pity = 99, shards = "x" })
			expect(state.rolls).to.equal(0)
			expect(state.pity).to.equal(EventGachaRules.PITY - 1)
			expect(state.shards).to.equal(0)
		end)

		it("sells featured items for shards only when not owned and shards are enough", function()
			local rich = EventGachaRules.clean({ shards = 1000 })
			expect(EventGachaRules.canBuyWithShards("Jingle", {}, rich)).to.equal(true)
			expect(EventGachaRules.canBuyWithShards("Jingle", { "Jingle" }, rich)).to.equal(false)
			expect(EventGachaRules.canBuyWithShards("SantaHat", {}, rich)).to.equal(false)
			expect(EventGachaRules.canBuyWithShards("Jingle", {}, EventGachaRules.clean(nil))).to.equal(
				false
			)
		end)

		it(
			"rolls without knowing how it was paid, so Robux and bells odds are the same (issue 2235)",
			function()
				-- the roll takes the state, the owned list, the size and the random draw: nothing about the payment
				expect(debug.info(EventGachaRules.roll, "a")).to.equal(4)
				expect(debug.info(EventGachaRules.rollOne, "a")).to.equal(3)
				local a = EventGachaRules.clean(nil)
				local b = EventGachaRules.clean(nil)
				local ra = EventGachaRules.roll(a, {}, 10, seq({ 0.1, 0.5, 0.8, 0.97, 0.3 }))
				local rb = EventGachaRules.roll(b, {}, 10, seq({ 0.1, 0.5, 0.8, 0.97, 0.3 }))
				for i, result in ra do
					expect(rb[i].id).to.equal(result.id)
				end
			end
		)

		it("keeps shards from Robux rolls apart and spends them last (issue 2235)", function()
			local state = EventGachaRules.clean({ shards = 100, paid = 500 })
			expect(state.paid).to.equal(100) -- never more than the shards held
			state = EventGachaRules.clean({ shards = 200 })
			expect(state.paid).to.equal(0) -- an old save's shards all came from bells
			state.shards += 150 -- a Robux roll's duplicates
			EventGachaRules.markPaid(state, 200)
			expect(state.paid).to.equal(150)
			expect(EventGachaRules.needsPaid(state, 120)).to.equal(false)
			expect(EventGachaRules.spend(state, 120)).to.equal(false)
			expect(state.shards).to.equal(230)
			expect(state.paid).to.equal(150)
			-- 80 free shards left: a 120 buy needs 40 paid ones
			expect(EventGachaRules.needsPaid(state, 120)).to.equal(true)
			expect(EventGachaRules.spend(state, 120)).to.equal(true)
			expect(state.shards).to.equal(110)
			expect(state.paid).to.equal(110)
		end)

		it("marks no paid shards when a Robux roll gives only new items (issue 2235)", function()
			local state = EventGachaRules.clean({ shards = 50 })
			EventGachaRules.markPaid(state, 50)
			expect(state.paid).to.equal(0)
		end)

		it("keeps the Christmas Pass's free rolls, cleaned and capped (issue 2243)", function()
			expect(EventGachaRules.clean(nil).free).to.equal(0)
			expect(EventGachaRules.clean({ free = -2 }).free).to.equal(0)
			expect(EventGachaRules.clean({ free = "3" }).free).to.equal(0)
			expect(EventGachaRules.clean({ free = 2.7 }).free).to.equal(2)
			expect(EventGachaRules.clean({ free = 500 }).free).to.equal(EventGachaRules.FREE_MAX)
			local state = EventGachaRules.clean(nil)
			expect(EventGachaRules.addFree(state, 1)).to.equal(1)
			expect(EventGachaRules.addFree(state, 2)).to.equal(2)
			expect(state.free).to.equal(3)
			expect(EventGachaRules.addFree(state, 50)).to.equal(EventGachaRules.FREE_MAX - 3)
			expect(state.free).to.equal(EventGachaRules.FREE_MAX)
			expect(EventGachaRules.addFree(state, -4)).to.equal(0)
		end)

		it("spends a free roll one at a time and never below none (issue 2243)", function()
			local state = EventGachaRules.clean({ free = 2 })
			expect(EventGachaRules.takeFree(state)).to.equal(true)
			expect(EventGachaRules.takeFree(state)).to.equal(true)
			expect(EventGachaRules.takeFree(state)).to.equal(false)
			expect(state.free).to.equal(0)
		end)

		it(
			"turns free rolls left at the end into a roll's bells each, once (issue 2243)",
			function()
				expect(EventGachaRules.FREE_BELLS).to.equal(EventGachaRules.BELLS[1])
				local state = EventGachaRules.clean({ free = 3 })
				expect(EventGachaRules.cashFree(state)).to.equal(3 * EventGachaRules.BELLS[1])
				expect(state.free).to.equal(0)
				expect(EventGachaRules.cashFree(state)).to.equal(0)
			end
		)

		it("has a product key for each Robux roll", function()
			for _, size in EventGachaRules.SIZES do
				expect(Products.NONE[EventGachaRules.PRODUCTS[size]]).to.be.ok()
			end
		end)
	end)
end
