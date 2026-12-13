--!strict
return function()
	local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local PerkRules = require(game:GetService("ReplicatedStorage").Shared.PerkRules)

	describe("ChristmasRules (christmasEvent, issue 2051)", function()
		it(
			"shifts the clock on dev and in Studio only, and ignores bad values (issue 2226)",
			function()
				local live, dev = 111, 222
				expect(ChristmasRules.shifted(1000, 500, live, dev, false)).to.equal(1000)
				expect(ChristmasRules.shifted(1000, 500, dev, dev, false)).to.equal(1500)
				expect(ChristmasRules.shifted(1000, 500, live, dev, true)).to.equal(1500)
				expect(ChristmasRules.shifted(1000, "500", dev, dev, false)).to.equal(1000)
				expect(ChristmasRules.shifted(1000, nil, dev, dev, true)).to.equal(1000)
				expect(ChristmasRules.shifted(1000, 0 / 0, dev, dev, true)).to.equal(1000)
				expect(ChristmasRules.shifted(1000, math.huge, dev, dev, true)).to.equal(1000)
				expect(ChristmasRules.shifted(1000, 5, 0, 0, false)).to.equal(1000)
			end
		)

		it("sees a test shift only where the clock moves (issue 2967)", function()
			local live, dev = 111, 222
			expect(ChristmasRules.shiftSet(500, dev, dev, false)).to.equal(true)
			expect(ChristmasRules.shiftSet(-86400, live, dev, true)).to.equal(true)
			expect(ChristmasRules.shiftSet(500, live, dev, false)).to.equal(false)
			expect(ChristmasRules.shiftSet(nil, dev, dev, true)).to.equal(false)
			expect(ChristmasRules.shiftSet(0, dev, dev, true)).to.equal(false)
		end)

		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, ChristmasRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[ChristmasRules.FLAG]).to.equal(true)
		end)

		it(
			"runs only with the switch on, from Thu 2026-12-10 00:00 UTC to Mon 2027-01-04 00:00 UTC",
			function()
				local start, finish = ChristmasRules.START, ChristmasRules.FINISH
				expect(os.date("!%Y-%m-%d %H:%M", start)).to.equal("2026-12-10 00:00")
				expect(os.date("!%Y-%m-%d %H:%M", finish)).to.equal("2027-01-04 00:00")
				expect(ChristmasRules.running(true, start - 1)).to.equal(false)
				expect(ChristmasRules.running(true, start)).to.equal(true)
				expect(ChristmasRules.running(true, finish - 1)).to.equal(true)
				expect(ChristmasRules.running(true, finish)).to.equal(false)
				expect(ChristmasRules.running(false, start + 10)).to.equal(false)
				expect(ChristmasRules.ended(finish)).to.equal(true)
			end
		)

		it("knows every shop pet as a pet kind that no crate rolls (issue 2148)", function()
			local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)
			for _, item in ChristmasRules.ITEMS do
				if item.kind == "pet" then
					expect(CrateRules.rarityOf(item.id)).to.be.ok()
					expect(CrateRules.GIFT_PETS[item.id]).to.be.ok()
				end
			end
			expect(CrateRules.rarityOf("Jingle")).to.equal("Epic")
		end)

		it("sells everything for 9,100 bells, nothing for Robux and nothing random", function()
			local total = 0
			for _, item in ChristmasRules.ITEMS do
				if item.flag == nil then
					total += item.price
				end
			end
			expect(total).to.equal(9100)
		end)

		it(
			"(petAccessories, issue 2995) sells the two accessories only with their switch on",
			function()
				local goggles = ChristmasRules.itemOf("SnowGoggles") :: ChristmasRules.Item
				local cape = ChristmasRules.itemOf("CozyCape") :: ChristmasRules.Item
				expect(goggles.kind).to.equal("face")
				expect(cape.kind).to.equal("back")
				local function on(_: string): boolean
					return true
				end
				local function off(_: string): boolean
					return false
				end
				for _, entry in { goggles, cape } do
					expect(entry.flag).to.equal(ChristmasRules.ACCESSORY_FLAG)
					expect(entry.buff).to.equal(nil)
					expect(ChristmasRules.offered(entry, on)).to.equal(true)
					expect(ChristmasRules.offered(entry, off)).to.equal(false)
					expect(ChristmasRules.offered(entry, nil)).to.equal(false)
					expect(ChristmasRules.canBuy(true, entry.id, {}, 5000, off)).to.equal(false)
					expect(ChristmasRules.canBuy(true, entry.id, {}, 5000, on)).to.equal(true)
				end
				-- a present is never an item that is not in the shop
				local all: { string } = {}
				for _, entry in ChristmasRules.ITEMS do
					if entry.flag == nil then
						table.insert(all, entry.id)
					end
				end
				expect(#ChristmasRules.presentChoices(all, off)).to.equal(0)
				local choices = ChristmasRules.presentChoices(all, on)
				expect(#choices).to.equal(2)
				expect(choices[1].id).to.equal("SnowGoggles")
			end
		)

		it(
			"has 25 UTC days from Dec 10, so the 21 day present still fits (issues 2227, 2685)",
			function()
				local first = ChristmasRules.dayOf(ChristmasRules.START)
				local last = ChristmasRules.dayOf(ChristmasRules.FINISH - 1)
				expect(last - first + 1).to.equal(25)
				expect(ChristmasRules.dayOf(ChristmasRules.START + 3600)).to.equal(first)
				expect(ChristmasRules.dayOf(first * 86400 - 1)).to.equal(first - 1)
				expect(ChristmasRules.PRESENT_DAYS[#ChristmasRules.PRESENT_DAYS] <= 25).to.equal(
					true
				)
			end
		)

		it("caps the bells a day at 350 and counts a new day as played", function()
			local now = ChristmasRules.START + 3600
			local day = ChristmasRules.today(nil, now)
			expect(day.played).to.equal(1)
			expect(ChristmasRules.capped(day, 60)).to.equal(60)
			day.earned = 340
			expect(ChristmasRules.capped(day, 60)).to.equal(10)
			day.earned = 350
			expect(ChristmasRules.capped(day, 3)).to.equal(0)
			day.gift = true
			local same = ChristmasRules.today(day, now + 60)
			expect(same.earned).to.equal(350)
			expect(same.gift).to.equal(true)
			local next = ChristmasRules.today(same, now + 86400)
			expect(next.earned).to.equal(0)
			expect(next.gift).to.equal(false)
			expect(next.played).to.equal(2)
		end)

		it("gives a present on days 7, 14 and 21 of play, once each", function()
			local day: ChristmasRules.Day =
				{ day = 1, earned = 0, gift = false, played = 6, presents = 0 }
			expect(ChristmasRules.presentsWaiting(day)).to.equal(0)
			day.played = 7
			expect(ChristmasRules.presentsWaiting(day)).to.equal(1)
			day.presents = 1
			expect(ChristmasRules.presentsWaiting(day)).to.equal(0)
			day.played = 21
			expect(ChristmasRules.presentsWaiting(day)).to.equal(2)
		end)

		it("offers the cheapest three items not owned as a present", function()
			local choices = ChristmasRules.presentChoices({ "Wreath" })
			expect(#choices).to.equal(3)
			expect(choices[1].id).to.equal("SantaHat")
			expect(choices[2].id).to.equal("KnitScarf")
			expect(choices[3].id).to.equal("StringLights")
		end)

		it("sells an item once, while running, for bells enough", function()
			expect(ChristmasRules.canBuy(true, "SantaHat", {}, 400)).to.equal(true)
			expect(ChristmasRules.canBuy(true, "SantaHat", {}, 399)).to.equal(false)
			expect(ChristmasRules.canBuy(true, "SantaHat", { "SantaHat" }, 9999)).to.equal(false)
			expect(ChristmasRules.canBuy(false, "SantaHat", {}, 9999)).to.equal(false)
			expect(ChristmasRules.canBuy(true, "Sleigh", {}, 9999)).to.equal(false)
			expect(#ChristmasRules.cleanOwned({ "SantaHat", "SantaHat", "Sleigh", 5 })).to.equal(1)
		end)

		it("keeps all the buffs inside the spec's totals", function()
			local all = {}
			for _, item in ChristmasRules.ITEMS do
				table.insert(all, item.id)
			end
			local buffs = ChristmasRules.buffs(all)
			expect(math.abs(buffs.washCoins - 0.05) < 1e-9).to.equal(true)
			expect(math.abs(buffs.tips - 0.04) < 1e-9).to.equal(true)
			expect(buffs.helperSpeed).to.equal(0.02)
			expect(buffs.patience).to.equal(0.02)
			expect(buffs.rarer).to.equal(0.02)
		end)

		it("never pushes a perk past its cap, added to a full Index share (issue 2149)", function()
			local all = {}
			for _, item in ChristmasRules.ITEMS do
				table.insert(all, item.id)
			end
			local buffs = ChristmasRules.buffs(all)
			local more = PerkRules.none() :: any
			for _, perk in PerkRules.EXTRA do
				more[perk] = (PerkRules.CAPS :: any)[perk] + (buffs[perk] or 0)
			end
			local perks = PerkRules.total({}, {}, more) :: any
			for _, perk in PerkRules.EXTRA do
				expect(perks[perk] <= (PerkRules.CAPS :: any)[perk] + 1e-9).to.equal(true)
			end
		end)

		it("pays waiting presents as bells at the end with presentsAtEnd (issue 2966)", function()
			expect(table.find(LiveFlags.KEYS, "presentsAtEnd")).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT.presentsAtEnd).to.equal(true)
			local prices = {}
			local cheapest = math.huge
			for _, entry in ChristmasRules.ITEMS do
				table.insert(prices, entry.price)
				cheapest = math.min(cheapest, entry.price)
			end
			table.sort(prices)
			-- nothing waits: nothing paid
			expect(ChristmasRules.presentsBells(nil, {})).to.equal(0)
			expect(ChristmasRules.presentsBells({ played = 6, presents = 0 }, {})).to.equal(0)
			expect(ChristmasRules.presentsBells({ played = 14, presents = 2 }, {})).to.equal(0)
			-- one waiting, nothing owned: the cheapest item's bells
			local bells, count = ChristmasRules.presentsBells({ played = 7, presents = 0 }, {})
			expect(count).to.equal(1)
			expect(bells).to.equal(prices[1])
			-- three waiting: the three cheapest, each a different item
			bells, count = ChristmasRules.presentsBells({ played = 21, presents = 0, day = 1 }, {})
			expect(count).to.equal(3)
			expect(bells).to.equal(prices[1] + prices[2] + prices[3])
			-- every item owned: each present still pays the cheapest item's bells
			local all = {}
			for _, entry in ChristmasRules.ITEMS do
				table.insert(all, entry.id)
			end
			bells, count = ChristmasRules.presentsBells({ played = 22, presents = 1 }, all)
			expect(count).to.equal(2)
			expect(bells).to.equal(cheapest * 2)
			-- junk in the save pays nothing
			expect(ChristmasRules.presentsBells({ played = "x", presents = -3 }, {})).to.equal(0)
		end)
	end)
end
