--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared") :: any
	local AdventRules = require(Shared.AdventRules)
	local ChristmasRules = require(Shared.ChristmasRules)
	local CosmeticCrateRules = require(Shared.CosmeticCrateRules)
	local LiveFlags = require(Shared.LiveFlags)
	local PassWearRules = require(Shared.PassWearRules)
	local Remotes = require(Shared.Remotes)
	local RollRules = require(Shared.RollRules)
	local TownStallRules = require(Shared.TownStallRules)

	local function ids(rarity: string?): { string }
		local out: { string } = {}
		for _, look in CosmeticCrateRules.LOOKS do
			if rarity == nil or look.rarity == rarity then
				table.insert(out, look.id)
			end
		end
		return out
	end

	local function sum(owned: { string }): number
		local total = 0
		for _, row in CosmeticCrateRules.odds(owned) do
			total += row.percent
		end
		return total
	end

	describe("CosmeticCrateRules (cosmeticCrates, issue 4743)", function()
		it("ships behind a switch that starts off, with its remotes listed", function()
			expect(table.find(LiveFlags.KEYS, CosmeticCrateRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CosmeticCrateRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, CosmeticCrateRules.REMOTE)).to.be.ok()
			expect(table.find(Remotes.ServerToClient, CosmeticCrateRules.OPENED)).to.be.ok()
		end)

		it("holds every winter event look and the big star, once each", function()
			expect(#CosmeticCrateRules.LOOKS).to.equal(13)
			for _, item in ChristmasRules.ITEMS do
				if item.kind == "pet" then
					continue -- the Jingle pet is a Bubble Crate pet (CrateRules)
				end
				local look = CosmeticCrateRules.lookOf(item.id)
				expect(look).to.be.ok()
				expect((look :: any).kind).to.equal(item.kind)
			end
			expect(CosmeticCrateRules.lookOf(AdventRules.STAR)).to.be.ok()
			local seen: { [string]: boolean } = {}
			for _, id in ids() do
				expect(seen[id]).never.to.be.ok()
				seen[id] = true
				expect(PassWearRules.NAMES[id]).to.be.ok()
			end
		end)

		it("gives each look its chance in the design's table", function()
			local want: { [string]: number } = { Rare = 10, Epic = 6, Legendary = 3 }
			for _, row in CosmeticCrateRules.odds({}) do
				expect(math.abs(row.percent - want[row.rarity]) < 1e-9).to.equal(true)
			end
		end)

		it("rolls every look at its chance, by a fixed random", function()
			local got: { [string]: number } = {}
			local n = 1000
			for index = 0, n - 1 do
				local prize = CosmeticCrateRules.roll({}, 0, (index + 0.5) / n)
				got[prize] = (got[prize] or 0) + 1
			end
			for _, row in CosmeticCrateRules.odds({}) do
				expect(math.abs((got[row.prize] or 0) - row.percent * 10) <= 1).to.equal(true)
			end
		end)

		it("never gives a look twice, and every list on the way adds to 100", function()
			local random = Random.new(7)
			for _ = 1, 20 do
				local owned: { string } = {}
				local luck = 0
				local opened = 0
				while #owned < 13 and opened < 2000 do
					expect(math.abs(sum(owned) - 100) < 1e-6).to.equal(true)
					local prize: string
					prize, luck = CosmeticCrateRules.roll(owned, luck, random:NextNumber())
					opened += 1
					if CosmeticCrateRules.lookOf(prize) then
						expect(table.find(owned, prize)).to.equal(nil)
						table.insert(owned, prize)
					else
						expect(CosmeticCrateRules.coinsOf(prize)).to.be.ok()
					end
				end
				expect(#owned).to.equal(13)
				expect(math.abs(sum(owned) - 100) < 1e-6).to.equal(true)
			end
		end)

		it("pays coins for a finished rarity only, at that rarity's own chance", function()
			local rows = CosmeticCrateRules.odds(ids("Rare"))
			expect(rows[1].prize).to.equal("CoinsRare")
			expect(rows[1].percent).to.equal(70)
			expect(CosmeticCrateRules.coinsOf("CoinsRare")).to.equal(1000)
			expect(CosmeticCrateRules.coinsOf("CoinsEpic")).to.equal(2000)
			expect(CosmeticCrateRules.coinsOf("CoinsLegendary")).to.equal(5000)
			expect(CosmeticCrateRules.coinsOf("SantaHat")).to.equal(nil)
			expect(#CosmeticCrateRules.odds(ids())).to.equal(3)
		end)

		it("gives a Legendary by the 20th crate, then counts from zero", function()
			local prize, luck = CosmeticCrateRules.roll({}, 18, 0)
			expect(CosmeticCrateRules.rarityOf(prize)).to.equal("Rare")
			expect(luck).to.equal(19)
			prize, luck = CosmeticCrateRules.roll({}, luck, 0)
			expect(CosmeticCrateRules.rarityOf(prize)).to.equal("Legendary")
			expect(CosmeticCrateRules.lookOf(prize)).to.be.ok()
			expect(luck).to.equal(0)
		end)

		it("stops the luck once both Legendaries are owned", function()
			local both = ids("Legendary")
			expect(CosmeticCrateRules.luckLeft(5, {})).to.equal(15)
			expect(CosmeticCrateRules.luckLeft(5, { both[1] })).to.equal(15)
			expect(CosmeticCrateRules.luckLeft(5, both)).to.equal(nil)
			local prize, luck = CosmeticCrateRules.roll(both, 19, 0)
			expect(CosmeticCrateRules.rarityOf(prize)).to.equal("Rare")
			expect(luck).to.equal(0)
			expect(CosmeticCrateRules.luckText(nil)).to.equal(nil)
			expect(CosmeticCrateRules.luckText(1)).to.equal("Next is Legendary!")
			expect(CosmeticCrateRules.luckText(14)).to.equal("Legendary in 14")
		end)

		it("starts the luck from the Snow Globe's count", function()
			expect(CosmeticCrateRules.luck(nil, { pity = 7 })).to.equal(7)
			expect(CosmeticCrateRules.luck(3, { pity = 7 })).to.equal(3)
			expect(CosmeticCrateRules.luck(nil, nil)).to.equal(0)
			expect(CosmeticCrateRules.luck(0 / 0, nil)).to.equal(0)
			expect(CosmeticCrateRules.luck(500, nil)).to.equal(19)
		end)

		it("reads the held count safely and pays coins past the most", function()
			expect(CosmeticCrateRules.clean("3")).to.equal(0)
			expect(CosmeticCrateRules.clean(0 / 0)).to.equal(0)
			expect(CosmeticCrateRules.clean(2.7)).to.equal(2)
			expect(CosmeticCrateRules.clean(1e9)).to.equal(CosmeticCrateRules.MAX)
			local held, coins = CosmeticCrateRules.add(98, 3)
			expect(held).to.equal(99)
			expect(coins).to.equal(2 * CosmeticCrateRules.OVER)
		end)

		it("reads owned looks from the save, the star from its door too", function()
			local owned = CosmeticCrateRules.owned({ "SantaHat", "Nope", "SantaHat" }, nil)
			expect(#owned).to.equal(1)
			expect(CosmeticCrateRules.ownsStar({ AdventRules.STAR }, nil)).to.equal(true)
			expect(CosmeticCrateRules.ownsStar(7, 7)).to.equal(false)
			local read = CosmeticCrateRules.readOwned("SantaHat,Nope,SantaHat,LitTree")
			expect(table.concat(read, ",")).to.equal("SantaHat,LitTree")
			expect(#CosmeticCrateRules.readOwned(nil)).to.equal(0)
		end)

		it("says every chance on the card", function()
			local lines = CosmeticCrateRules.lines({})
			expect(lines[1].text).to.equal("Rare 10% each")
			expect(lines[2].text).to.equal("Epic 6% each")
			expect(lines[3].text).to.equal("Legendary 3% each")
			local some = ids("Rare")
			table.remove(some)
			expect(CosmeticCrateRules.lines(some)[1].text).to.equal("Rare 70%")
			expect(CosmeticCrateRules.lines(ids("Rare"))[1].text).to.equal("1,000 coins 70%")
			table.remove(some)
			table.remove(some)
			table.remove(some)
			expect(CosmeticCrateRules.lines(some)[1].text).to.equal("Rare 17.5% each")
			local tiles = CosmeticCrateRules.tiles({ "SantaHat" })
			expect(#tiles).to.equal(13)
			expect(tiles[1].owned).to.equal(true)
			expect(tiles[2].owned).to.equal(false)
		end)

		it("lands the strip on the prize, with nothing rarer beside it", function()
			local random = Random.new(3)
			for _, won in { "SantaHat", "ElfHat", AdventRules.STAR } do
				local strip = CosmeticCrateRules.strip({}, won, function()
					return random:NextNumber()
				end)
				expect(#strip).to.equal(RollRules.CARDS)
				expect(strip[RollRules.LAND]).to.equal(won)
				for index, id in strip do
					expect(CosmeticCrateRules.isPrize(id)).to.equal(true)
					if math.abs(index - RollRules.LAND) <= RollRules.CALM then
						expect(CosmeticCrateRules.tier(id) <= CosmeticCrateRules.tier(won)).to.equal(
							true
						)
					end
				end
			end
		end)

		it("says the prize in one line", function()
			expect(CosmeticCrateRules.prizeText("SantaHat")).to.equal(
				"Santa hat is yours! A new look for your pets"
			)
			expect(CosmeticCrateRules.prizeText("CoinsRare")).to.equal(
				"1,000 coins are yours! You have all these looks"
			)
		end)
	end)

	describe("one crate for looks and decor (oneLookCrate, issue 5171)", function()
		local function all(_flag: string): boolean
			return true
		end

		it("ships behind a switch that starts off, and holds only looks without it", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CosmeticCrateRules.ONE_FLAG]).to.equal(true)
			expect(#CosmeticCrateRules.inside()).to.equal(13)
			expect(CosmeticCrateRules.sells(0, {})).to.equal(false)
		end)

		it("holds every Decor Crate piece once, at the same rarity chances", function()
			expect(#CosmeticCrateRules.inside(all)).to.equal(13 + #TownStallRules.DECOR_CRATE_POOL)
			for _, id in TownStallRules.DECOR_CRATE_POOL do
				expect(CosmeticCrateRules.decorOf(id)).to.be.ok()
				expect(CosmeticCrateRules.lookOf(id)).to.equal(nil)
			end
			local lines = CosmeticCrateRules.lines({}, all)
			expect(lines[1].text).to.equal("Rare 7% each")
			expect(lines[2].text).to.equal("Epic 4.8% each")
			expect(lines[3].text).to.equal("Legendary 2% each")
		end)

		it("gives all of it with nothing twice, and every list on the way adds to 100", function()
			local random = Random.new(11)
			local count = #CosmeticCrateRules.inside(all)
			for _ = 1, 10 do
				local owned: { string } = {}
				local luck, opened = 0, 0
				while #owned < count and opened < 3000 do
					local total = 0
					for _, row in CosmeticCrateRules.odds(owned, all) do
						total += row.percent
					end
					expect(math.abs(total - 100) < 1e-6).to.equal(true)
					local prize: string
					prize, luck = CosmeticCrateRules.roll(owned, luck, random:NextNumber(), all)
					opened += 1
					if CosmeticCrateRules.coinsOf(prize) == nil then
						expect(table.find(owned, prize)).to.equal(nil)
						table.insert(owned, prize)
					end
				end
				expect(#owned).to.equal(count)
			end
		end)

		it("counts a piece the player can not get any more as owned", function()
			local pool = table.clone(TownStallRules.DECOR_CRATE_POOL) :: { string }
			table.remove(pool, table.find(pool, "FishTank"))
			local owned = CosmeticCrateRules.withBuilt({ "SantaHat" }, pool, all)
			expect(table.concat(owned, ",")).to.equal("SantaHat,FishTank")
			expect(table.concat(CosmeticCrateRules.readOwned("SantaHat,FishTank"), ",")).to.equal(
				"SantaHat,FishTank"
			)
		end)

		it("is sold only with room for it and a Legendary still to get", function()
			local legends: { string } = {}
			for _, entry in CosmeticCrateRules.inside(all) do
				if entry.rarity == "Legendary" then
					table.insert(legends, entry.id)
				end
			end
			expect(CosmeticCrateRules.sells(0, {}, all)).to.equal(true)
			expect(CosmeticCrateRules.sells(CosmeticCrateRules.MAX, {}, all)).to.equal(false)
			expect(CosmeticCrateRules.sells(0, legends, all)).to.equal(false)
			-- so no open of a bought crate pays more coins than the crate cost
			for _, rarity in { "Rare", "Epic" } do
				expect(CosmeticCrateRules.COINS[rarity] < TownStallRules.DECOR_CRATE_PRICE).to.equal(
					true
				)
			end
		end)

		it("shows every chance and the luck count at the Market", function()
			local rows = CosmeticCrateRules.marketOdds({}, 14, all)
			expect(#rows).to.equal(#CosmeticCrateRules.inside(all) + 1)
			for _, row in rows do
				expect(row.name ~= "" and row.icon ~= "" and row.chance ~= "").to.equal(true)
			end
			expect(rows[#rows].chance).to.equal("In 14")
		end)

		it("says a decor piece stands in the spa", function()
			expect(CosmeticCrateRules.prizeText("FishTank")).to.equal(
				"Fish Tank is yours! In your spa now"
			)
		end)
	end)
end
