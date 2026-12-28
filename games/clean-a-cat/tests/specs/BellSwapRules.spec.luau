--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BellSwapRules = require(Shared:WaitForChild("BellSwapRules"))
	local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
	local ToastRules = require(Shared:WaitForChild("ToastRules"))

	local function on(_flag: string): boolean
		return true
	end
	local function off(_flag: string): boolean
		return false
	end
	local function take(save: { [string]: any }): (number, number)
		local swap = BellSwapRules.take(save, on)
		return swap.crates, swap.coins
	end

	describe("BellSwapRules (bellsGone, issue 4744)", function()
		it("gives the design's example: 1,240 bells, 1 free roll and 60 shards", function()
			local save: { [string]: any } = {
				bells = 1240,
				bellsGacha = { rolls = 30, pity = 7, shards = 60, paid = 0, free = 1 },
				bellsItems = { "SantaHat" },
			}
			local crates, coins = take(save)
			expect(crates).to.equal(16)
			expect(coins).to.equal(400)
			expect(save.bells).to.equal(0)
			expect(save.bellsGacha.free).to.equal(0)
			expect(save.bellsGacha.shards).to.equal(0)
			expect(save.bellsGacha.pity).to.equal(7) -- the Cosmetic Crate's luck starts from it
			expect(save.bellsGacha.rolls).to.equal(30)
			expect(save.bellsItems[1]).to.equal("SantaHat")
			expect(save.bellsEnded).to.equal(true)
			expect(save.bellsSwapped).to.equal(true)
		end)

		it("swaps once, and a second time gives nothing", function()
			local save: { [string]: any } = { bells = 500 }
			expect((take(save))).to.equal(5)
			local crates, coins = take(save)
			expect(crates).to.equal(0)
			expect(coins).to.equal(0)
		end)

		it("gives nothing to a save that never saw the event, and leaves no bells in it", function()
			local save: { [string]: any } = {}
			local crates, coins = take(save)
			expect(crates).to.equal(0)
			expect(coins).to.equal(0)
			expect(save.bells).to.equal(nil)
			expect(save.bellsGacha).to.equal(nil)
		end)

		it("pays Robux shards in coins and never in crates", function()
			local crates, coins =
				take({ bellsGacha = { rolls = 9, pity = 0, shards = 50, paid = 50, free = 0 } })
			expect(crates).to.equal(0)
			expect(coins).to.equal(50 * BellSwapRules.SHARD_COINS)
			crates, coins =
				take({ bellsGacha = { rolls = 9, pity = 0, shards = 31, paid = 5, free = 0 } })
			expect(crates).to.equal(2) -- 26 earned shards: one full crate and a part
			expect(coins).to.equal(200)
		end)

		it("pays each crate over the limit in coins", function()
			local crates, coins = take({ bells = 4500 })
			expect(crates).to.equal(BellSwapRules.CRATES_MAX)
			expect(coins).to.equal(5 * BellSwapRules.CRATE_COINS)
		end)

		it("opens waiting presents as bells first", function()
			local day = { day = 1, earned = 0, gift = false, played = 14, presents = 1 }
			local worth, presents = ChristmasRules.presentsBells(day, {}, on)
			expect(presents > 0 and worth > 0).to.equal(true)
			local save: { [string]: any } = { bells = 0, bellsDay = day }
			local crates, coins = take(save)
			expect(crates * 100 + coins / 10).to.equal(worth)
			local _, left = ChristmasRules.presentsBells(save.bellsDay, {}, on)
			expect(left).to.equal(0)
		end)

		it("swaps only shards when the event's own last day paid the bells", function()
			local crates, coins = take({
				bells = 0,
				bellsEnded = true,
				bellsGacha = { rolls = 9, pity = 0, shards = 60, paid = 0, free = 0 },
			})
			expect(crates).to.equal(3)
			expect(coins).to.equal(0)
		end)

		it("pays bells an older server adds after the swap in coins", function()
			local crates, coins = take({
				bells = 230,
				bellsEnded = true,
				bellsSwapped = true,
				bellsGacha = { rolls = 9, pity = 0, shards = 10, paid = 0, free = 1 },
			})
			expect(crates).to.equal(0)
			expect(coins).to.equal(2300 + 1000 + 400)
		end)

		it("reads a damaged save as empty and never gives a negative", function()
			for _, bad in { -5, 0 / 0, math.huge, "90", {} } do
				local crates, coins = take({ bells = bad :: any, bellsGacha = "x", bellsDay = 4 })
				expect(crates).to.equal(0)
				expect(coins).to.equal(0)
			end
		end)

		it("says what came in one pop up, with no bell in it", function()
			expect(BellSwapRules.text({ crates = 0, coins = 0 })).to.equal(nil)
			expect(BellSwapRules.text({ crates = 1, coins = 0 })).to.equal(
				"1 Cosmetic Crate is yours! The winter event is over"
			)
			local text = BellSwapRules.text({ crates = 16, coins = 400 }) :: string
			expect(text).to.equal(
				"16 Cosmetic Crates and 400 coins are yours! The winter event is over"
			)
			expect(string.find(string.lower(text), "bell")).to.equal(nil)
			expect(ToastRules.popOf(text, "info")).to.be.ok()
		end)
	end)

	describe("ChristmasRules.gone (bellsGone, issue 4744)", function()
		local function only(...: string): (string) -> boolean
			local keys = { ... }
			return function(flag: string): boolean
				return table.find(keys, flag) ~= nil
			end
		end

		it("needs the crates that the swap gives", function()
			expect(ChristmasRules.gone(only("bellsGone", "cosmeticCrates"))).to.equal(true)
			expect(ChristmasRules.gone(only("bellsGone"))).to.equal(false)
			expect(ChristmasRules.gone(only("cosmeticCrates"))).to.equal(false)
		end)

		it("stops the event, whatever its own switch says", function()
			expect(ChristmasRules.on(only("christmasEvent"))).to.equal(true)
			expect(ChristmasRules.on(only("christmasEvent", "bellsGone"))).to.equal(true)
			expect(ChristmasRules.on(on)).to.equal(false)
			expect(ChristmasRules.on(off)).to.equal(false)
		end)

		it("uses the Cosmetic Crate's own switch", function()
			local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
			expect(ChristmasRules.CRATE_FLAG).to.equal(CosmeticCrateRules.FLAG)
		end)

		it("takes the Event Booth off the ring and the map, and nothing else", function()
			local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
			local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
			local function before(flag: string): boolean
				return flag ~= "bellsGone"
			end
			expect(#TownPropRules.wanted(true, before)).to.equal(
				#TownPropRules.wanted(true, on) + 1
			)
			for _, prop in TownPropRules.wanted(true, on) do
				expect(prop.station ~= "EventBooth").to.equal(true)
			end
			expect(TownMapRules.shown("EventBooth", before)).to.equal(true)
			expect(TownMapRules.shown("EventBooth", on)).to.equal(false)
			expect(TownMapRules.shown("Stall", on)).to.equal(true)
		end)

		it("takes the booth's lines off the Ideas Board", function()
			for _, name in { "2026-12-09-snowCrate", "2026-12-21-globeGift" } do
				local line = require(
					Shared:WaitForChild("BoardUpdates"):FindFirstChild(name) :: ModuleScript
				) :: any
				expect(line.untilFlag).to.equal(ChristmasRules.GONE_FLAG)
			end
		end)
	end)
end
