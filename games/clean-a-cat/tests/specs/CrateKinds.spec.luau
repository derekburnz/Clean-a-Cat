--!strict
-- crateKinds (issue 1892, part 2): the Garden and Royal crates, their chance tables, and the speed and luck pets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))
local QuestRules = require(Shared:WaitForChild("QuestRules"))
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

local function pet(id: number, kind: string, star: number, slot: string?): CrateRules.Pet
	return { id = id, kind = kind, star = star, slot = slot }
end

local function always(value: number): () -> number
	return function()
		return value
	end
end

local function sums(kind: string, types: boolean, kinds: boolean): ({ [string]: number }, number)
	local out: { [string]: number } = {}
	local total = 0
	for _, entry in CrateRules.odds(kind, types, kinds) do
		out[entry.rarity] = (out[entry.rarity] or 0) + entry.percent
		total += entry.percent
	end
	return out, total
end

local function reader(flags: { [string]: boolean }): (flag: string) -> boolean
	return function(flag: string): boolean
		return flags[flag] == true
	end
end

return function()
	describe("crateKinds", function()
		it("is a switch, off by default, and needs crateTypes", function()
			expect(table.find(LiveFlags.KEYS, CrateRules.KINDS_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CrateRules.KINDS_FLAG]).to.equal(true)
			expect(CrateRules.kindsOn(true, true)).to.equal(true)
			expect(CrateRules.kindsOn(true, false)).to.equal(false)
			expect(CrateRules.kindsOn(false, true)).to.equal(false)
		end)

		it("gives the Garden Crate Design's chances, adding up to 100", function()
			local garden, total = sums("garden", true, true)
			expect(garden.Common).to.equal(42)
			expect(garden.Uncommon).to.equal(28)
			expect(garden.Rare).to.equal(18)
			expect(garden.Epic).to.equal(9)
			expect(garden.Legendary).to.equal(3)
			expect(near(total, 100)).to.equal(true)
			-- a Garden Crate is the same crate with the switch off: a held one never changes what is inside
			local held, heldTotal = sums("garden", true, false)
			expect(held.Common).to.equal(42)
			expect(near(heldTotal, 100)).to.equal(true)
		end)

		it("makes the good crate the Royal Crate only with the switch on", function()
			local royal, total = sums("good", true, true)
			expect(royal.Common).to.equal(nil)
			expect(royal.Uncommon).to.equal(40)
			expect(royal.Rare).to.equal(35)
			expect(royal.Epic).to.equal(18)
			expect(royal.Legendary).to.equal(7)
			expect(near(total, 100)).to.equal(true)
			local good, goodTotal = sums("good", true, false)
			expect(good.Common).to.equal(30)
			expect(good.Legendary).to.equal(4)
			expect(near(goodTotal, 100)).to.equal(true)
			expect(CrateRules.typed("good", true, false)).to.equal(false)
			expect(CrateRules.typed("good", true, true)).to.equal(true)
			expect(CrateRules.typed("good", false, true)).to.equal(false)
			expect(CrateRules.typed("garden", false, false)).to.equal(true)
		end)

		it("splits a rarity's chance evenly between its two pets", function()
			for _, kind in { "garden", "good" } do
				local chances = CrateRules.TYPE_CHANCES[kind]
				for _, entry in CrateRules.odds(kind, true, true) do
					local pets = CrateRules.TYPE_PETS[kind][entry.rarity]
					expect(near(entry.percent, chances[entry.rarity] / #pets)).to.equal(true)
				end
			end
		end)

		it(
			"has ten Garden pets and eight Royal pets, each a pet with a rarity and a power",
			function()
				local count: { [string]: number } = { garden = 0, good = 0 }
				for _, kind in { "garden", "good" } do
					for rarity, pets in CrateRules.TYPE_PETS[kind] do
						for _, name in pets do
							count[kind] += 1
							expect(CrateRules.rarityOf(name)).to.equal(rarity)
							expect(CrateRules.POWERS[name]).to.equal(
								if kind == "garden" then "speed" else "luck"
							)
						end
					end
				end
				expect(count.garden).to.equal(10)
				expect(count.good).to.equal(8)
				-- Koi is an old name every load renames (CrateRules.RENAMED), so the Garden pet is Finn
				expect(CrateRules.rarityOf("Finn")).to.equal("Rare")
				expect(CrateRules.POWERS["Koi"]).to.equal(nil)
			end
		)

		it("names the crates", function()
			expect(CrateRules.nameOf("garden", true, true)).to.equal("Garden Crate")
			expect(CrateRules.nameOf("good", true, true)).to.equal("Royal Crate")
			expect(CrateRules.nameOf("normal", true, true)).to.equal("Bubble Crate")
			expect(CrateRules.nameOf("good", true, false)).never.to.equal("Royal Crate")
			expect(CrateRules.nameOf("normal", false, false)).to.equal("Crate")
			expect(
				CrateRules.goodName(
					reader({ [CrateRules.TYPES_FLAG] = true, [CrateRules.KINDS_FLAG] = true })
				)
			).to.equal("Royal Crate")
			expect(CrateRules.goodName(reader({ [CrateRules.KINDS_FLAG] = true }))).to.equal(
				"Good crate"
			)
			expect(CrateRules.goodName(reader({ [CrateRules.LOOK_FLAG] = true }))).to.equal(
				"Cute crate"
			)
		end)

		it(
			"rolls from the shown list, and the luck counter's crate is an Epic or better",
			function()
				expect(CrateRules.roll("garden", always(0), false, true, true)).to.equal("Sprout")
				expect(CrateRules.roll("garden", always(0.999), false, true, true)).to.equal(
					"Solstice"
				)
				expect(CrateRules.roll("good", always(0), false, true, true)).to.equal("Page")
				expect(CrateRules.roll("good", always(0.999), false, true, true)).to.equal("Queen")
				-- the sure crate: an Epic, or a Legendary from 75 up
				expect(CrateRules.rarityOf(CrateRules.roll("garden", always(0), true, true, true))).to.equal(
					"Epic"
				)
				expect(CrateRules.rarityOf(CrateRules.roll("good", always(0.8), true, true, true))).to.equal(
					"Legendary"
				)
				expect(CrateRules.hasLuck("garden", true, true)).to.equal(true)
				expect(CrateRules.hasLuck("good", true, true)).to.equal(true)
				expect(CrateRules.hasLuck("good", true, false)).to.equal(false)
				expect(CrateRules.luckLine("good", true, true)).to.be.ok()
			end
		)

		it("gives an Epic or better on the tenth Garden crate in a row", function()
			local save = {
				crates = { garden = 10 },
				pets = {} :: { CrateRules.Pet },
				nextPetId = 1,
				workers = {},
				crateLuck = nil :: { [string]: number }?,
			}
			for _ = 1, 9 do
				local got = CrateRules.open(save, "garden", always(0), true, true)
				expect(got and CrateRules.rarityOf(got.kind)).to.equal("Common")
			end
			local tenth = CrateRules.open(save, "garden", always(0), true, true)
			expect(tenth and CrateRules.rarityOf(tenth.kind)).to.equal("Epic")
			expect(save.crates.garden).to.equal(0)
		end)
	end)

	describe("power pets", function()
		it("give no tips: their one line is a speed or a luck", function()
			for name, power in CrateRules.POWERS do
				for star = 1, CrateRules.MAX_STAR do
					expect(CrateRules.boost(name, star)).to.equal(0)
					local perks = PerkRules.ofPet(name, star)
					expect(perks.tips).to.equal(0)
					expect(perks.patience).to.equal(0)
					expect(perks.helperSpeed).to.equal(0)
					if power == "speed" then
						expect(perks.speed > 0).to.equal(true)
						expect(perks.rarer).to.equal(0)
					else
						expect(perks.rarer > 0).to.equal(true)
						expect(perks.speed).to.equal(0)
					end
				end
			end
			for _, entry in CrateRules.odds("garden", true, true) do
				expect(entry.boost).to.equal(0)
			end
			-- (rarityLadder, issue 3761) every pet gives its rarity's tips, so no chance row reads "+0% tips"
			for _, crate in { "garden", "good" } do
				for _, entry in CrateRules.odds(crate, true, true, true) do
					expect(entry.boost).to.equal(CrateRules.LADDER_BOOST[entry.rarity])
					expect(entry.boost).to.equal(CrateRules.boost(entry.pet, 1, nil, false, true))
				end
			end
		end)

		it("have Design's numbers by rarity, times the stars", function()
			expect(near(PerkRules.ofPet("Sprout", 1).speed, 0.03)).to.equal(true)
			expect(near(PerkRules.ofPet("Petal", 1).speed, 0.05)).to.equal(true)
			expect(near(PerkRules.ofPet("Finn", 1).speed, 0.08)).to.equal(true)
			expect(near(PerkRules.ofPet("Lotus", 1).speed, 0.12)).to.equal(true)
			expect(near(PerkRules.ofPet("Bloom", 1).speed, 0.16)).to.equal(true)
			expect(near(PerkRules.ofPet("Bloom", 3).speed, 0.32)).to.equal(true)
			expect(near(PerkRules.ofPet("Page", 1).rarer, 0.02)).to.equal(true)
			expect(near(PerkRules.ofPet("Jester", 1).rarer, 0.04)).to.equal(true)
			expect(near(PerkRules.ofPet("Prince", 1).rarer, 0.06)).to.equal(true)
			expect(near(PerkRules.ofPet("Queen", 1).rarer, 0.1)).to.equal(true)
			expect(near(PerkRules.ofPet("Queen", 2).rarer, 0.15)).to.equal(true)
			local perk, share = PerkRules.power("Finn")
			expect(perk).to.equal("speed")
			expect(near(share, 0.08)).to.equal(true)
			expect((PerkRules.power("Clover"))).to.equal(nil)
		end)

		it("lets the two speeds reach 30% only with the switch on", function()
			expect(PerkRules.cap("speed", false, true)).to.equal(PerkRules.POWER_SPEED_CAP)
			expect(PerkRules.cap("helperSpeed", false, true)).to.equal(PerkRules.POWER_SPEED_CAP)
			expect(PerkRules.cap("speed", false, false)).to.equal(PerkRules.CAPS.speed)
			expect(PerkRules.cap("helperSpeed", true, false)).to.equal(
				PerkRules.BIG_CAPS.helperSpeed
			)
			-- luck keeps the cap rare cats already had
			expect(PerkRules.cap("rarer", false, true)).to.equal(PerkRules.CAPS.rarer)
		end)

		it("speeds whoever the pet sits beside, and brings rarer cats from any slot", function()
			local pets = {
				pet(1, "Finn", 1, "player"), -- the player's hand washes
				pet(2, "Lotus", 1, "Jo1"), -- Jo's washes
				pet(3, "Queen", 1, "Jo2"), -- luck from a helper's slot
				pet(4, "King", 1, nil), -- in the pen: nothing
			}
			local mine = CrateRules.playerSlots(false)
			local every = { "player", "Jo1", "Jo2" }
			local perks = PerkRules.total(pets, mine, nil, false, every)
			expect(near(perks.speed, 0.08)).to.equal(true)
			expect(near(perks.rarer, 0.1)).to.equal(true)
			expect(perks.helperSpeed).to.equal(0)
			-- without the list of every slot the helper's Royal pet does not count (as before the switch)
			expect(PerkRules.total(pets, mine).rarer).to.equal(0)
			expect(near(PerkRules.workerSpeed(pets, { "Jo1", "Jo2" }), 0.12)).to.equal(true)
			expect(PerkRules.workerSpeed(pets, { "Max1", "Max2" })).to.equal(0)
			-- a helper's slots never give tips or pay for a power pet
			expect(CrateRules.boostOf(pets, { "Jo1", "Jo2" }, CrateRules.petCap())).to.equal(0)
		end)

		it("says its power wherever a tips pet would say its tips", function()
			local full, short = CrateViewRules.powerLines("Finn", 1)
			expect(full).to.equal("+8% faster wash")
			expect(short).to.equal("+8% wash")
			expect((CrateViewRules.powerLines("Queen", 2))).to.equal("+15% rare cats")
			expect((CrateViewRules.powerLines("Clover", 1))).to.equal(nil)
			local function on(_flag: string): boolean
				return true
			end
			expect(#CrateViewRules.alsoShort("Finn", 1, on)).to.equal(0)
			expect(CrateViewRules.alsoLine("Finn", 1, on)).to.equal(nil)
			expect(CrateViewRules.petLine(pet(1, "Finn", 1, "Jo1"), "Jo1", true, on)).to.equal(
				"Finn: +8% faster wash"
			)
			local bits = CrateViewRules.slotBits("Jo1", pet(1, "Finn", 1, "Jo1"), nil, on)
			expect(#bits).to.equal(1)
			expect(bits[1].text).to.equal("+8% wash")
			local luck = CrateViewRules.slotBits("Jo1", pet(1, "Queen", 1, "Jo1"), nil, on)
			expect(luck[1].text).to.equal("+10% rare")
			local line = CrateViewRules.totals(
				{ pet(1, "Finn", 1, "player"), pet(2, "Queen", 1, "Jo1") },
				{ Jo = true },
				false
			)
			expect(line).to.equal("Now: +8% faster wash for you · +10% rare cats")
		end)
	end)

	describe("where the new crates come from", function()
		it("rolls them at the hotel only with both switches on", function()
			local both = reader({ [CrateRules.TYPES_FLAG] = true, [CrateRules.KINDS_FLAG] = true })
			local types = reader({ [CrateRules.TYPES_FLAG] = true })
			local kinds = reader({ [CrateRules.KINDS_FLAG] = true })
			expect(HotelRules.typesHere(both)).to.equal(true)
			expect(HotelRules.typesHere(types)).to.equal(false)
			expect(HotelRules.typesHere(kinds)).to.equal(false)
			expect(HotelRules.REWARD_CRATES.crateGarden).to.equal(CrateRules.GARDEN_KIND)
			expect(HotelRules.REWARD_CRATES.crateRoyal).to.equal(CrateRules.ROYAL_KIND)
		end)

		it("makes the weekly quest crate a Garden Crate with both switches on", function()
			-- QuestRules names the two switches itself: they must be CrateRules' own
			local both = reader({ [CrateRules.TYPES_FLAG] = true, [CrateRules.KINDS_FLAG] = true })
			expect(QuestRules.weekCrate(both)).to.equal(CrateRules.GARDEN_KIND)
			expect(QuestRules.weekCrate(reader({ [CrateRules.TYPES_FLAG] = true }))).to.equal(
				QuestRules.WEEK_CRATE
			)
			expect(QuestRules.weekCrate(reader({}))).to.equal("normal")
			expect(QuestRules.noticeText({}, true, "Garden Crate")).to.equal(
				"Every weekly quest done! A Garden Crate is yours"
			)
			expect(QuestRules.noticeText({}, true)).to.equal(
				"Every weekly quest done! A crate is yours"
			)
			expect(QuestViewRules.crateLine(false, "Garden Crate")).to.equal(
				"A Garden Crate for finishing every weekly quest"
			)
			expect(QuestViewRules.crateLine(false)).to.equal(
				"A crate for finishing every weekly quest"
			)
		end)
	end)
	describe("CrateRules.icon, a picture for each crate type (cratePics, issue 1937)", function()
		local function only(...: string): (flag: string) -> boolean
			local on: { [string]: boolean } = {}
			for _, flag in { ... } do
				on[flag] = true
			end
			return function(flag: string): boolean
				return on[flag] == true
			end
		end

		it("ships off by default and draws the plain crate while off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CrateRules.PICS_FLAG]).to.equal(true)
			for _, kind in CrateRules.KINDS do
				expect(CrateRules.icon(kind, only("crateTypes", "crateKinds"))).to.equal("Crate")
			end
		end)

		it(
			"gives the Gift and Star crates their pictures whatever the type switches say",
			function()
				expect(CrateRules.icon("gift", only("cratePics"))).to.equal("CrateGift")
				expect(CrateRules.icon("star", only("cratePics"))).to.equal("CrateStar")
			end
		)

		it("gives a typed crate its picture only while it goes by that name", function()
			local pics = only("cratePics")
			local types = only("cratePics", "crateTypes")
			local kinds = only("cratePics", "crateTypes", "crateKinds")
			expect(CrateRules.icon("normal", pics)).to.equal("Crate")
			expect(CrateRules.icon("normal", types)).to.equal("CrateBubble")
			expect(CrateRules.icon("good", types)).to.equal("Crate") -- still the good crate, not yet Royal
			expect(CrateRules.icon("good", kinds)).to.equal("CrateRoyal")
			expect(CrateRules.icon("garden", pics)).to.equal("CrateGarden") -- never anything else
		end)

		it("draws the plain crate for no kind or one it does not know", function()
			local all = only("cratePics", "crateTypes", "crateKinds")
			expect(CrateRules.icon(nil, all)).to.equal("Crate")
			expect(CrateRules.icon("nope", all)).to.equal("Crate")
		end)
	end)
end
