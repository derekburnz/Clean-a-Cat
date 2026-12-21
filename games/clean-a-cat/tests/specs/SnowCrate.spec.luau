--!strict
-- The Snow Crate (switch snowCrate, issue 2673; spec docs/design/clean-a-cat/features/snow-crate.md, section Tests).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))

-- The spec's table: each pet's chance.
local SPEC: { [string]: number } = {
	Flurry = 21,
	Mitten = 21,
	Pom = 14,
	Tassel = 14,
	Frost = 9,
	Sleet = 9,
	Icicle = 9,
	Snowball = 3,
}

local function pet(id: number, kind: string, star: number, slot: string?): CrateRules.Pet
	return { id = id, kind = kind, star = star, slot = slot }
end

return function()
	describe("Snow Crate chances (snowCrate, issue 2673)", function()
		it("adds to 100 and gives each pet the spec's chance", function()
			local odds = CrateRules.odds("snow")
			local sum = 0
			for _, entry in odds do
				expect(math.abs(entry.percent - SPEC[entry.pet]) < 0.001).to.equal(true)
				sum += entry.percent
			end
			expect(#odds).to.equal(8)
			expect(math.abs(sum - 100) < 0.001).to.equal(true)
			local rare = 0
			for _, entry in odds do
				if entry.rarity == "Epic" or entry.rarity == "Legendary" then
					rare += entry.percent
				end
			end
			expect(math.abs(rare - 12) < 0.001).to.equal(true)
		end)

		it("is a kind every server knows, named Snow Crate, with the luck counter", function()
			expect(CrateRules.cleanKind("snow")).to.equal("snow")
			expect(table.find(CrateRules.KINDS, "snow") ~= nil).to.equal(true)
			expect(CrateRules.typed("snow", false, false)).to.equal(true)
			expect(CrateRules.nameOf("snow", false, false)).to.equal("Snow Crate")
			expect(CrateRules.hasLuck("snow", true, true)).to.equal(true)
			expect(CrateRules.isGold("snow")).to.equal(false)
			for name in SPEC do
				expect(CrateRules.isBellsPet(name)).to.equal(true)
				expect(CrateRules.rarityOf(name) ~= nil).to.equal(true)
			end
			expect(CrateRules.isBellsPet("Clover")).to.equal(false)
			expect(CrateRules.isBellsPet("Jingle")).to.equal(false)
		end)

		it(
			"rolls a Snow pet from its list, and the luck counter's crate is Epic or better",
			function()
				local save = { crates = { snow = 2 }, pets = {}, nextPetId = 1, workers = {} }
				local first = CrateRules.open(save :: any, "snow", function(): number
					return 0
				end, true, true) :: CrateRules.Pet
				expect(first.kind).to.equal("Flurry")
				local sure = CrateRules.roll("snow", function(): number
					return 0.99
				end, true)
				expect(sure).to.equal("Snowball")
			end
		)
	end)

	describe("Snow pets' Bells bonus (snowCrate, issue 2673)", function()
		it("gives tips only outside a winter event, and bells only during one", function()
			expect(CrateRules.boost("Frost", 1, false, false)).to.equal(
				CrateRules.boostFor("Rare", false)
			)
			expect(CrateRules.boost("Frost", 1, false, true)).to.equal(0)
			expect(CrateRules.boost("Clover", 1, false, true)).to.equal(
				CrateRules.boostFor("Common", false)
			)
			local pets = { pet(1, "Frost", 1, "player") }
			expect(PerkRules.bells(pets, { "player" }, false)).to.equal(0)
			expect(math.abs(PerkRules.bells(pets, { "player" }, true) - 0.15) < 1e-9).to.equal(true)
		end)

		it("counts from any slot, multiplies by stars and stops at +40%", function()
			local every = { "player", "w11" }
			local one = { pet(1, "Icicle", 2, "w11") } -- Epic 20% at star 2 (x1.5)
			expect(math.abs(PerkRules.bells(one, every, true) - 0.3) < 1e-9).to.equal(true)
			local pen = { pet(1, "Snowball", 1, nil) }
			expect(PerkRules.bells(pen, every, true)).to.equal(0)
			local many = {
				pet(1, "Snowball", 3, "player"),
				pet(2, "Icicle", 3, "w11"),
				pet(3, "Clover", 1, "player2"),
			}
			expect(PerkRules.bells(many, { "player", "player2", "w11" }, true)).to.equal(
				CrateRules.BELLS_CAP
			)
			expect(CrateRules.BELLS_CAP).to.equal(0.4)
		end)

		it(
			"pays more bells a wash with a +40% pet set, the day still stops at 350, the gift stays 50",
			function()
				local now = ChristmasRules.START + 3600
				local day = ChristmasRules.today(nil, now)
				local paid = 0
				for _ = 1, 10 do
					local amount, part =
						ChristmasRules.withBells(day, ChristmasRules.EARN.wash, 0.4)
					day.earned += amount
					day.part = part
					paid += amount
				end
				-- 10 washes at 3 bells with +40%: 42 bells, the fractions kept as the part bell
				expect(paid).to.equal(42)
				day.earned = 340
				local amount, part = ChristmasRules.withBells(day, ChristmasRules.EARN.weekly, 0.4)
				expect(amount).to.equal(10)
				expect(part).to.equal(0)
				day.earned += amount
				local after = ChristmasRules.withBells(day, ChristmasRules.EARN.daily, 0.4)
				expect(after).to.equal(0)
				expect(ChristmasRules.GIFT).to.equal(50)
				expect(ChristmasRules.DAILY_CAP).to.equal(350)
			end
		)

		it("keeps the part bell from day to day and cleans a bad one", function()
			local now = ChristmasRules.START + 3600
			local day = ChristmasRules.today(nil, now)
			expect(day.part).to.equal(0)
			day.part = 0.5
			local next = ChristmasRules.today(day, now + 86400)
			expect(next.part).to.equal(0.5)
			local bad = ChristmasRules.today({ day = day.day, part = 7 }, now)
			expect((bad.part :: number) < 1).to.equal(true)
			local nan = ChristmasRules.today({ day = day.day, part = 0 / 0 }, now)
			expect(nan.part).to.equal(0)
			local plain = ChristmasRules.withBells(day, 3, 0)
			expect(plain).to.equal(3)
		end)
	end)

	describe("Snow Crate at the booth (snowCrate, issue 2673)", function()
		it("sells for 500 bells, at most 4 an event, only while the event runs", function()
			expect(ChristmasRules.SNOW_PRICE).to.equal(500)
			expect(ChristmasRules.SNOW_MAX).to.equal(4)
			expect(ChristmasRules.canBuySnow(true, 500, 0)).to.equal(true)
			expect(ChristmasRules.canBuySnow(true, 499, 0)).to.equal(false)
			expect(ChristmasRules.canBuySnow(true, 5000, 3)).to.equal(true)
			expect(ChristmasRules.canBuySnow(true, 5000, 4)).to.equal(false)
			expect(ChristmasRules.canBuySnow(false, 5000, 0)).to.equal(false)
			expect(ChristmasRules.running(true, ChristmasRules.FINISH)).to.equal(false)
		end)

		it("cleans the bought count", function()
			expect(ChristmasRules.snowBought(nil)).to.equal(0)
			expect(ChristmasRules.snowBought("3")).to.equal(0)
			expect(ChristmasRules.snowBought(0 / 0)).to.equal(0)
			expect(ChristmasRules.snowBought(2.7)).to.equal(2)
			expect(ChristmasRules.snowBought(99)).to.equal(4)
			expect(ChristmasRules.snowBought(-1)).to.equal(0)
		end)

		it("has no cap with snowNoCap (issue 3751): bells and the event still decide", function()
			expect(ChristmasRules.canBuySnow(true, 5000, 4, true)).to.equal(true)
			expect(ChristmasRules.canBuySnow(true, 5000, 40, true)).to.equal(true)
			expect(ChristmasRules.canBuySnow(true, 499, 4, true)).to.equal(false)
			expect(ChristmasRules.canBuySnow(false, 5000, 4, true)).to.equal(false)
			expect(ChristmasRules.snowBought(9, true)).to.equal(9)
			expect(ChristmasRules.snowBought(9, false)).to.equal(4)
		end)
	end)

	describe("Snow Crate advent doors (snowCrate, issue 2673)", function()
		it("adds one on doors 12 and 22 only, and nothing with the switch off", function()
			for door = 1, AdventRules.DOORS do
				local want = if door == 12 or door == 22 then 1 else 0
				expect(AdventRules.snowCrates(door, true)).to.equal(want)
				expect(AdventRules.snowCrates(door, false)).to.equal(0)
				expect(AdventRules.rewardText(door, false)).to.equal(AdventRules.REWARDS[door].text)
			end
			expect(AdventRules.rewardText(22, true)).to.equal(
				`{AdventRules.REWARDS[22].text} + Snow Crate`
			)
		end)
	end)
end
