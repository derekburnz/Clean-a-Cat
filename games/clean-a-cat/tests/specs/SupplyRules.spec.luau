--!strict
return function()
	local SupplyRules = require(game:GetService("ReplicatedStorage").Shared.SupplyRules)
	local CatRules = require(game:GetService("ReplicatedStorage").Shared.CatRules)
	local RecapRules = require(game:GetService("ReplicatedStorage").Shared.RecapRules)

	type Save = { coins: number, supplies: { [string]: number }, supplyReady: string }
	local function saveWith(coins: number, supplies: { [string]: number }?, ready: string?): Save
		local held: { [string]: number } = supplies or {}
		return { coins = coins, supplies = held, supplyReady = ready or "" }
	end

	describe("SupplyRules bombWords", function()
		it("says nothing with bombQuiet on (issue 4691)", function()
			local function only(key: string): (string) -> boolean
				return function(flag: string): boolean
					return flag == key
				end
			end
			expect(SupplyRules.bombWords(only("bombQuiet"))).to.equal(nil)
			expect(SupplyRules.bombWords(only("spaSupplies"))).to.equal(
				"Catnip Bubble Bomb! A rare cat is on the way"
			)
		end)
	end)

	describe("SupplyRules packs", function()
		it("sells three packs for coins and never the Silk Ribbon", function()
			local save = saveWith(1000)
			expect(SupplyRules.buy(save, "BubbleShampoo")).to.equal(120)
			expect(SupplyRules.buy(save, "SpeedySoap")).to.equal(100)
			expect(SupplyRules.buy(save, "CatnipBomb")).to.equal(600)
			expect(save.coins).to.equal(180)
			expect(save.supplies.BubbleShampoo).to.equal(10)
			expect(save.supplies.SpeedySoap).to.equal(10)
			expect(save.supplies.CatnipBomb).to.equal(3)
			expect(SupplyRules.buy(save, "SilkRibbon")).to.equal(0)
			expect(SupplyRules.canBuy(save, "SilkRibbon")).to.equal(false)
		end)

		it("refuses with too few coins, a full shelf or a made up item", function()
			local poor = saveWith(119)
			expect(SupplyRules.buy(poor, "BubbleShampoo")).to.equal(0)
			expect(poor.coins).to.equal(119)
			local full = saveWith(1000, { BubbleShampoo = 90 })
			local ok, why = SupplyRules.canBuy(full, "BubbleShampoo")
			expect(ok).to.equal(false)
			expect(why).to.equal("You have plenty of Bubble Shampoo")
			expect(SupplyRules.buy(full, "BubbleShampoo")).to.equal(0)
			expect(full.coins).to.equal(1000)
			expect(SupplyRules.buy(saveWith(1000), "Gold")).to.equal(0)
		end)

		it("prices a use at the pack's price per use", function()
			for _, item in SupplyRules.ITEMS do
				local info = SupplyRules.INFO[item]
				if info.pack and info.price then
					expect(info.worth).to.equal(info.price / info.pack)
				end
				expect(info.worth > 0).to.equal(true)
			end
		end)
	end)

	describe("SupplyRules ready and use", function()
		it("readies only an item with uses, one at a time", function()
			local save = saveWith(0, { BubbleShampoo = 2, SpeedySoap = 1 })
			expect(SupplyRules.ready(save, "CatnipBomb")).to.equal(false)
			expect(SupplyRules.ready(save, "Gold")).to.equal(false)
			expect(SupplyRules.readied(save)).to.equal(nil)
			expect(SupplyRules.ready(save, "BubbleShampoo")).to.equal(true)
			expect(SupplyRules.ready(save, "BubbleShampoo")).to.equal(false)
			expect(SupplyRules.ready(save, "SpeedySoap")).to.equal(true)
			expect(SupplyRules.readied(save)).to.equal("SpeedySoap")
			expect(SupplyRules.ready(save, nil)).to.equal(true)
			expect(SupplyRules.readied(save)).to.equal(nil)
			expect(SupplyRules.ready(save, nil)).to.equal(false)
		end)

		it("spends one use at a time and puts the item away with the last", function()
			local save = saveWith(0, { BubbleShampoo = 2 }, "BubbleShampoo")
			expect(SupplyRules.use(save, "BubbleShampoo")).to.equal(true)
			expect(save.supplies.BubbleShampoo).to.equal(1)
			expect(SupplyRules.readied(save)).to.equal("BubbleShampoo")
			expect(SupplyRules.use(save, "BubbleShampoo")).to.equal(true)
			expect(save.supplies.BubbleShampoo).to.equal(nil)
			expect(SupplyRules.readied(save)).to.equal(nil)
			expect(save.supplyReady).to.equal("")
			expect(SupplyRules.use(save, "BubbleShampoo")).to.equal(false)
			expect(SupplyRules.use(save, "Gold")).to.equal(false)
		end)

		it("never calls an item with no uses left ready", function()
			expect(SupplyRules.readied(saveWith(0, {}, "SpeedySoap"))).to.equal(nil)
			expect(SupplyRules.readied(saveWith(0, { SpeedySoap = 0 }, "SpeedySoap"))).to.equal(nil)
			expect(SupplyRules.readied(saveWith(0, { SpeedySoap = 1 }, "Gold"))).to.equal(nil)
		end)
	end)

	describe("SupplyRules.give", function()
		it("adds a reward's uses", function()
			local save = saveWith(50)
			local added, coins = SupplyRules.give(save, "SilkRibbon", 5)
			expect(added).to.equal(5)
			expect(coins).to.equal(0)
			expect(save.supplies.SilkRibbon).to.equal(5)
			expect(save.coins).to.equal(50)
		end)

		it("pays what does not fit under 99 as coins at the use's worth", function()
			local save = saveWith(0, { BubbleShampoo = 98 })
			local added, coins = SupplyRules.give(save, "BubbleShampoo", 3)
			expect(added).to.equal(1)
			expect(coins).to.equal(24)
			expect(save.supplies.BubbleShampoo).to.equal(99)
			expect(save.coins).to.equal(24)
		end)

		it("gives nothing for a bad item or count", function()
			local save = saveWith(0)
			expect((SupplyRules.give(save, "Gold", 3))).to.equal(0)
			expect((SupplyRules.give(save, "SpeedySoap", 0))).to.equal(0)
			expect((SupplyRules.give(save, "SpeedySoap", 0 / 0))).to.equal(0)
			expect(next(save.supplies)).to.equal(nil)
			expect(save.coins).to.equal(0)
		end)
	end)

	-- (issue 4357) a kit bought at the Market never pays back more than it cost
	describe("SupplyRules.giveBought", function()
		local TownStallRules = require(game:GetService("ReplicatedStorage").Shared.TownStallRules)
		local kits: { any } = { TownStallRules.WASH_KIT_MORE }
		for _, bundle in TownStallRules.BUNDLES do
			table.insert(kits, bundle)
		end
		local price = TownStallRules.BUNDLE_PRICE

		it("pays back no more than the kit's price, whatever is held", function()
			for _, kit in kits do
				for _, big in { false, true } do
					for held = 0, SupplyRules.MAX do
						local supplies: { [string]: number } = {}
						for _, entry in kit.uses do
							supplies[entry.item] = held
						end
						local save = saveWith(0, supplies)
						local added, coins = SupplyRules.giveBought(save, kit.uses, price, big)
						expect(coins <= price).to.equal(true)
						expect(save.coins).to.equal(coins)
						expect(added > 0).to.equal(held < SupplyRules.MAX)
						for _, entry in kit.uses do
							expect(save.supplies[entry.item]).to.equal(
								math.min(held + entry.uses, SupplyRules.MAX)
							)
						end
					end
				end
			end
		end)

		it("gives the whole kit and no coins when it fits", function()
			for _, kit in kits do
				local save = saveWith(7)
				local added, coins = SupplyRules.giveBought(save, kit.uses, price, true)
				local uses = 0
				for _, entry in kit.uses do
					uses += entry.uses
				end
				expect(added).to.equal(uses)
				expect(coins).to.equal(0)
				expect(save.coins).to.equal(7)
			end
		end)

		it("fits while there is room for any of it, so a full shelf is not charged", function()
			for _, kit in kits do
				local supplies: { [string]: number } = {}
				for _, entry in kit.uses do
					supplies[entry.item] = SupplyRules.MAX
				end
				expect(SupplyRules.fits(saveWith(0, supplies), kit.uses)).to.equal(false)
				supplies[kit.uses[1].item] = SupplyRules.MAX - 1
				expect(SupplyRules.fits(saveWith(0, supplies), kit.uses)).to.equal(true)
			end
		end)
	end)

	describe("SupplyRules rewards", function()
		it("names the four rewards Design set, each a known item", function()
			expect(SupplyRules.REWARDS.dailyAll.item).to.equal("BubbleShampoo")
			expect(SupplyRules.REWARDS.dailyAll.uses).to.equal(2)
			expect(SupplyRules.REWARDS.weeklyAll.item).to.equal("SpeedySoap")
			expect(SupplyRules.REWARDS.weeklyAll.uses).to.equal(3)
			expect(SupplyRules.REWARDS.checkin.item).to.equal("CatnipBomb")
			expect(SupplyRules.REWARDS.checkin.uses).to.equal(1)
			expect(SupplyRules.REWARDS.milestone.item).to.equal("SilkRibbon")
			expect(SupplyRules.REWARDS.milestone.uses).to.equal(5)
			expect(SupplyRules.CHECKIN_DAY).to.equal(5)
			expect(SupplyRules.MILESTONE_KEY).to.equal("Common.half")
		end)

		it("says what was paid: uses, uses and coins, or coins alone", function()
			expect(SupplyRules.rewardText("BubbleShampoo", 2, 0)).to.equal("+2 Bubble Shampoo")
			expect(SupplyRules.rewardText("BubbleShampoo", 1, 12)).to.equal(
				"+1 Bubble Shampoo and 12 coins"
			)
			expect(SupplyRules.rewardText("SilkRibbon", 0, 75)).to.equal("+75 coins")
			expect(SupplyRules.rewardText("SilkRibbon", 0, 0)).to.equal(nil)
			expect(SupplyRules.rewardText("Gold", 2, 0)).to.equal(nil)
		end)
	end)

	describe("SupplyRules effects", function()
		it("adds a quarter of the wash's coins for Bubble Shampoo only", function()
			expect(SupplyRules.coinsExtra(100, "BubbleShampoo")).to.equal(25)
			expect(SupplyRules.coinsExtra(30, "BubbleShampoo")).to.equal(8)
			expect(SupplyRules.coinsExtra(100, "SpeedySoap")).to.equal(0)
			expect(SupplyRules.coinsExtra(100, nil)).to.equal(0)
			expect(SupplyRules.coinsExtra(0, "BubbleShampoo")).to.equal(0)
		end)

		it("pays the bow again for a Silk Ribbon only, and nothing with no bow", function()
			expect(SupplyRules.bowExtra(12, "SilkRibbon")).to.equal(12)
			expect(SupplyRules.bowExtra(0, "SilkRibbon")).to.equal(0)
			expect(SupplyRules.bowExtra(12, "BubbleShampoo")).to.equal(0)
		end)

		it("trusts no more than 30% from the speed attribute", function()
			expect(SupplyRules.hand(0.3)).to.equal(1.3)
			expect(SupplyRules.hand(5)).to.equal(1.3)
			expect(SupplyRules.hand(nil)).to.equal(1)
			expect(SupplyRules.hand("0.3")).to.equal(1)
			expect(SupplyRules.hand(-1)).to.equal(1)
			expect(SupplyRules.hand(0 / 0)).to.equal(1)
		end)
	end)

	describe("SupplyRules attribute text", function()
		it("writes what is held in a fixed order and reads it back", function()
			local text = SupplyRules.text({ SpeedySoap = 3, BubbleShampoo = 7, CatnipBomb = 0 })
			expect(text).to.equal("BubbleShampoo:7,SpeedySoap:3")
			local held = SupplyRules.held(text)
			expect(held.BubbleShampoo).to.equal(7)
			expect(held.SpeedySoap).to.equal(3)
			expect(held.SilkRibbon).to.equal(0)
			expect(held.CatnipBomb).to.equal(0)
			expect(SupplyRules.text({})).to.equal("")
		end)

		it("reads zeros from anything else and never more than 99", function()
			expect(SupplyRules.held(nil).BubbleShampoo).to.equal(0)
			expect(SupplyRules.held(12).SpeedySoap).to.equal(0)
			expect(SupplyRules.held("Gold:5,SpeedySoap:500").SpeedySoap).to.equal(99)
			expect(SupplyRules.held("Gold:5").Gold).to.equal(nil)
		end)

		it("cleans a stored table to known items and whole counts", function()
			local clean = SupplyRules.clean({
				BubbleShampoo = 500,
				SpeedySoap = 2.7,
				Gold = 4,
				SilkRibbon = -1,
			})
			expect(clean.BubbleShampoo).to.equal(99)
			expect(clean.SpeedySoap).to.equal(2)
			expect(clean.Gold).to.equal(nil)
			expect(clean.SilkRibbon).to.equal(nil)
			expect(next(SupplyRules.clean("x"))).to.equal(nil)
		end)
	end)

	describe("CatRules.roll with atLeast (the Catnip Bubble Bomb)", function()
		it("only ever brings a Rare cat or better where one can come", function()
			local tier = #CatRules.TIERS
			expect(CatRules.rollsFrom(tier, 0, nil, "Rare")).to.equal(true)
			for step = 0, 99 do
				local draws = { step / 100, 0.5 }
				local at = 0
				local kind = CatRules.roll(function()
					at += 1
					return draws[at] or 0
				end, false, tier, 0, nil, "Rare")
				local rarity = CatRules.rarityOf(kind) :: string
				expect(table.find(CatRules.RARITIES, rarity) :: number >= 3).to.equal(true)
			end
		end)

		it("is the normal roll without it, and a save's first cat stays common", function()
			local function fixed(value: number): () -> number
				return function()
					return value
				end
			end
			expect(CatRules.roll(fixed(0), false, 1, 0, nil, nil)).to.equal(
				CatRules.roll(fixed(0), false, 1, 0, nil)
			)
			expect(CatRules.rarityOf(CatRules.roll(fixed(0), true, 1, 0, nil, "Rare"))).to.equal(
				"Common"
			)
			expect(CatRules.rollsFrom(1, 0, nil, "Mythic")).to.equal(false)
		end)
	end)

	describe("RecapRules with a supply", function()
		it("shows the supply's coins as a line named after the item", function()
			local recap = RecapRules.make(
				CatRules.roster().Common[1],
				{ coins = 20, tip = 5, stars = 1 },
				0,
				50,
				false,
				{ supply = 6, supplyItem = "BubbleShampoo" }
			)
			local found = false
			for _, row in RecapRules.rows(recap) do
				if row.key == "supply" then
					found = true
					expect(row.say).to.equal("Bubble Shampoo")
					expect(row.value).to.equal(6)
				end
			end
			expect(found).to.equal(true)
		end)
	end)
	describe("SupplyRules with supplyStack (issue 1884)", function()
		it(
			"reads a ready mix from one string: known items only, each once, in the items' order",
			function()
				expect(#SupplyRules.readyList("")).to.equal(0)
				expect(#SupplyRules.readyList(nil)).to.equal(0)
				expect(#SupplyRules.readyList(7)).to.equal(0)
				expect(table.concat(SupplyRules.readyList("SpeedySoap"), ",")).to.equal(
					"SpeedySoap"
				)
				expect(
					table.concat(
						SupplyRules.readyList(
							"CatnipBomb,Gold,BubbleShampoo,,CatnipBomb,SpeedySoap"
						),
						","
					)
				).to.equal("BubbleShampoo,SpeedySoap,CatnipBomb")
			end
		)

		it("readies each item by itself, beside the others", function()
			local save = saveWith(0, { BubbleShampoo = 2, SpeedySoap = 1, SilkRibbon = 3 })
			expect(SupplyRules.readyOne(save, "SilkRibbon", true)).to.equal(true)
			expect(SupplyRules.readyOne(save, "BubbleShampoo", true)).to.equal(true)
			expect(SupplyRules.readyOne(save, "BubbleShampoo", true)).to.equal(false) -- already on
			expect(SupplyRules.readyOne(save, "CatnipBomb", true)).to.equal(false) -- none held
			expect(SupplyRules.readyOne(save, "Gold", true)).to.equal(false)
			expect(table.concat(SupplyRules.readiedAll(save), ",")).to.equal(
				"BubbleShampoo,SilkRibbon"
			)
			expect(SupplyRules.isReady(save, "SilkRibbon", true)).to.equal(true)
			expect(SupplyRules.isReady(save, "SpeedySoap", true)).to.equal(false)
			expect(SupplyRules.readyText(save, true)).to.equal("BubbleShampoo,SilkRibbon")
			-- one tick off leaves the other on
			expect(SupplyRules.readyOne(save, "BubbleShampoo", false)).to.equal(true)
			expect(SupplyRules.readyOne(save, "BubbleShampoo", false)).to.equal(false)
			expect(SupplyRules.readyText(save, true)).to.equal("SilkRibbon")
			-- an ask with no item still puts every one away
			expect(SupplyRules.readyOne(save, "SpeedySoap", true)).to.equal(true)
			expect(SupplyRules.ready(save, nil)).to.equal(true)
			expect(SupplyRules.readyText(save, true)).to.equal(nil)
			expect(save.supplyReady).to.equal("")
		end)

		it("stays ready wash after wash, and only the one that ran out goes away", function()
			local save = saveWith(0, { BubbleShampoo = 1, SilkRibbon = 2 })
			SupplyRules.readyOne(save, "BubbleShampoo", true)
			SupplyRules.readyOne(save, "SilkRibbon", true)
			expect(SupplyRules.use(save, "SilkRibbon")).to.equal(true)
			expect(SupplyRules.readyText(save, true)).to.equal("BubbleShampoo,SilkRibbon")
			expect(SupplyRules.use(save, "BubbleShampoo")).to.equal(true) -- its last use
			expect(SupplyRules.readyText(save, true)).to.equal("SilkRibbon")
			expect(save.supplyReady).to.equal("SilkRibbon")
			expect(SupplyRules.use(save, "SilkRibbon")).to.equal(true)
			expect(save.supplyReady).to.equal("")
		end)

		it("never calls an item with no uses left ready, in a mix either", function()
			local save = saveWith(0, { SpeedySoap = 1 }, "BubbleShampoo,SpeedySoap")
			expect(table.concat(SupplyRules.readiedAll(save), ",")).to.equal("SpeedySoap")
			expect(SupplyRules.isReady(save, "BubbleShampoo", true)).to.equal(false)
		end)

		it("adds the two coin bonuses, each on its own part, never one on the other", function()
			-- a wash that pays 200 with a bow of 40 in it: shampoo +25% of 200, the ribbon the bow again
			local shampoo = SupplyRules.coinsExtra(200, SupplyRules.SHAMPOO)
			local ribbon = SupplyRules.bowExtra(40, SupplyRules.RIBBON)
			expect(shampoo).to.equal(50)
			expect(ribbon).to.equal(40)
			expect(SupplyRules.coinsExtra(200, SupplyRules.RIBBON)).to.equal(0)
			expect(SupplyRules.bowExtra(40, SupplyRules.SHAMPOO)).to.equal(0)
			expect(shampoo + ribbon).to.equal(90) -- not (200 + 40) * 1.25
		end)

		it(
			"with the switch off one item is ready: of a stored mix the first, and a new pick takes its place",
			function()
				local save =
					saveWith(0, { BubbleShampoo = 2, SpeedySoap = 2 }, "BubbleShampoo,SpeedySoap")
				expect(SupplyRules.readied(save)).to.equal("BubbleShampoo")
				expect(SupplyRules.readyText(save, false)).to.equal("BubbleShampoo")
				expect(SupplyRules.isReady(save, "SpeedySoap", false)).to.equal(false)
				expect(SupplyRules.isReady(save, "SpeedySoap", true)).to.equal(true)
				expect(SupplyRules.ready(save, "SpeedySoap")).to.equal(true)
				expect(save.supplyReady).to.equal("SpeedySoap")
			end
		)
	end)

	describe("SupplyRules with supplyShop", function()
		it("costs three times as much and sells the Silk Ribbon", function()
			local save = { coins = 5000, supplies = {}, supplyReady = "" }
			expect(SupplyRules.buy(save, "BubbleShampoo", true)).to.equal(360)
			expect(SupplyRules.buy(save, "SpeedySoap", true)).to.equal(300)
			expect(SupplyRules.buy(save, "CatnipBomb", true)).to.equal(1800)
			expect(SupplyRules.buy(save, "SilkRibbon", true)).to.equal(300)
			expect(save.supplies.SilkRibbon).to.equal(5)
			expect(save.coins).to.equal(5000 - 360 - 300 - 1800 - 300)
		end)

		it("keeps a use's worth at its pack's price a use", function()
			for _, item in SupplyRules.ITEMS do
				local info = SupplyRules.info(item, true) :: SupplyRules.Info
				expect(info.worth).to.equal((info.price :: number) / (info.pack :: number))
			end
		end)

		it("leaves the old prices alone with the switch off", function()
			local save = { coins = 500, supplies = {}, supplyReady = "" }
			expect(SupplyRules.buy(save, "BubbleShampoo", false)).to.equal(120)
			expect(SupplyRules.buy(save, "SilkRibbon")).to.equal(0)
		end)
	end)
end
