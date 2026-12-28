--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateShelfRules = require(Shared:WaitForChild("CrateShelfRules"))

local function allOn(_flag: string): boolean
	return true
end

return function()
	describe("CrateShelfRules.cards", function()
		it(
			"shows Bubble, Garden and Royal in a fixed order, Star and Gift only while held",
			function()
				local cards = CrateShelfRules.cards({
					counts = { garden = 2 },
					owned = {},
					types = true,
					kinds = true,
					isOn = allOn,
				})
				expect(#cards).to.equal(3)
				expect(cards[1].kind).to.equal("normal")
				expect(cards[2].kind).to.equal("garden")
				expect(cards[3].kind).to.equal("good")
				expect(cards[1].name).to.equal("Bubble Crate")
				expect(cards[2].name).to.equal("Garden Crate")
				expect(cards[3].name).to.equal("Royal Crate")
				expect(cards[2].count).to.equal(2)
				expect(cards[2].canOpen).to.equal(true)
				expect(cards[1].canOpen).to.equal(false)
				local held = CrateShelfRules.cards({
					counts = { star = 1, gift = 1 },
					owned = {},
					types = true,
					kinds = true,
					isOn = allOn,
				})
				expect(#held).to.equal(5)
				expect(held[4].kind).to.equal("star")
				expect(held[5].kind).to.equal("gift")
			end
		)

		it("leaves Garden and Royal off without crateKinds unless held", function()
			local cards =
				CrateShelfRules.cards({ counts = {}, owned = {}, types = false, kinds = false })
			expect(#cards).to.equal(1)
			expect(cards[1].kind).to.equal("normal")
			local held = CrateShelfRules.cards({
				counts = { good = 1 },
				owned = {},
				types = false,
				kinds = false,
			})
			expect(#held).to.equal(2)
			expect(held[2].kind).to.equal("good")
		end)

		it("lists every pet the roll can give, rarest last, owned ones marked", function()
			local cards = CrateShelfRules.cards({
				counts = {},
				owned = { Sprout = true },
				types = true,
				kinds = true,
				isOn = allOn,
			})
			for _, card in cards do
				local odds = CrateRules.odds(card.kind, true, true)
				expect(#card.pets).to.equal(#odds)
				for index, pet in card.pets do
					expect(pet.pet).to.equal(odds[index].pet)
				end
			end
			local garden = cards[2]
			expect(garden.pets[1].pet).to.equal("Sprout")
			expect(garden.pets[1].owned).to.equal(true)
			expect(garden.pets[2].owned).to.equal(false)
			expect(garden.pets[#garden.pets].rarity).to.equal("Legendary")
		end)

		it("says what each crate's pets do and where it comes from", function()
			local cards = CrateShelfRules.cards({
				counts = {},
				owned = {},
				types = true,
				kinds = true,
				isOn = allOn,
			})
			expect(cards[1].does).to.equal("tips")
			expect(cards[2].does).to.equal("speed")
			expect(cards[3].does).to.equal("luck")
			expect(cards[2].doesText).to.equal("Quick wash")
			expect(cards[2].fromText).to.equal("Weekly quests")
		end)

		it("names the check in days the Daily tab gives the Royal Crate on (issue 3890)", function()
			local function with(...: string): (string) -> boolean
				local flags = { ... }
				return function(flag: string): boolean
					return table.find(flags, flag) ~= nil
				end
			end
			local PLUS, BEST, NO_SKIP =
				CheckinRules.PLUS_FLAG, CheckinRules.BEST_FLAG, CheckinRules.NO_SKIP_FLAG
			local from = CrateShelfRules.fromText
			expect(from("good", with())).to.equal("Check in day 2")
			expect(from("good", with(PLUS))).to.equal("Check in day 2")
			expect(from("good", with(PLUS, BEST))).to.equal("Check in day 1")
			expect(from("good", with(PLUS, BEST, NO_SKIP))).to.equal("Check in days 1 and 6")
			expect(from("star", with(PLUS, BEST, NO_SKIP))).to.equal("Check in day 7")
			local RICH = CheckinRules.RICH_FLAG -- (issue 4739)
			expect(from("good", with(PLUS, BEST, NO_SKIP, RICH))).to.equal(
				"Check in days 1, 3 and 5"
			)
			expect(from("star", with(PLUS, BEST, NO_SKIP, RICH))).to.equal("Check in days 4 and 6")
			expect(from("star", with())).to.equal("Check in") -- the first list has no Star Crate
			expect(from("garden", with())).to.equal("Weekly quests")
			local cards = CrateShelfRules.cards({
				counts = {},
				owned = {},
				types = true,
				kinds = true,
				isOn = allOn,
			})
			expect(cards[3].fromText).to.equal("Daily days 1, 3 and 5") -- (trueWords) every switch on
		end)

		it("puts no bell price on a Snow Crate once Winter Bells is out (issue 4744)", function()
			local function snow(isOn: (string) -> boolean): any
				return CrateShelfRules.cards({
					counts = {},
					owned = {},
					types = true,
					kinds = true,
					keep = { "snow" }, -- the last one was opened with the window open
					snowEvent = false,
					mixed = true,
					isOn = isOn,
				})
			end
			for _, card in snow(allOn) do
				expect(card.fromIcon ~= "WinterBell" and card.doesIcon ~= "WinterBell").to.equal(
					true
				)
				expect(card.kind ~= "snow" or card.fromText == "All opened").to.equal(true)
			end
		end)

		it("gives each crate its own colour and picture", function()
			local cards = CrateShelfRules.cards({
				counts = { star = 1, gift = 1 },
				owned = {},
				types = true,
				kinds = true,
				isOn = allOn,
			})
			local seen: { [string]: boolean } = {}
			for _, card in cards do
				local key = card.top:ToHex()
				expect(seen[key]).to.equal(nil)
				seen[key] = true
				expect(card.icon ~= CrateRules.PLAIN_ICON).to.equal(true)
			end
		end)

		it("adds the Epic or better chance from the list the roll uses", function()
			expect(CrateShelfRules.rareChance("normal", true, true)).to.equal(12)
			expect(CrateShelfRules.rareChance("good", true, true)).to.equal(25)
			local cards = CrateShelfRules.cards({
				counts = {},
				owned = {},
				types = true,
				kinds = true,
				isOn = allOn,
			})
			expect(cards[1].rare).to.equal("12%")
		end)

		it("offers the buy rows on an empty Bubble Crate only", function()
			local cards = CrateShelfRules.cards({
				counts = { normal = 0 },
				owned = {},
				canBuy = true,
				types = true,
				kinds = true,
				isOn = allOn,
			})
			expect(cards[1].canBuy).to.equal(true)
			expect(cards[2].canBuy).to.equal(false)
			local held = CrateShelfRules.cards({
				counts = { normal = 2 },
				owned = {},
				canBuy = true,
				types = true,
			})
			expect(held[1].canBuy).to.equal(false)
		end)

		it("shows the luck counter where the crate has one", function()
			local cards = CrateShelfRules.cards({
				counts = {},
				owned = {},
				luck = { normal = 4, garden = 1 },
				types = true,
				kinds = true,
				isOn = allOn,
			})
			expect(cards[1].luck).to.equal("Epic in 4")
			expect(cards[2].luck).to.equal("Next is Epic!")
			expect(cards[3].luck).to.equal(nil)
		end)
	end)

	describe("CrateShelfRules.slots (crateHeldFirst, issue 4698)", function()
		local function order(counts: { [string]: number }, was: { string }?): string
			local kinds: { string } = {}
			local cards = CrateShelfRules.cards({
				counts = counts,
				owned = {},
				types = true,
				kinds = true,
				keep = was,
				snowEvent = true,
				isOn = allOn,
			})
			for _, card in CrateShelfRules.slots(cards, was) do
				table.insert(kinds, `{card.kind}{card.count}`)
			end
			return table.concat(kinds, " ")
		end

		it("puts the held crates first, each group in its usual order", function()
			expect(order({})).to.equal("normal0 garden0 good0 snow0")
			expect(order({ garden = 2 })).to.equal("garden2 normal0 good0 snow0")
			expect(order({ gift = 1 })).to.equal("gift1 normal0 garden0 good0 snow0")
			expect(order({ gift = 1, good = 3, normal = 1 })).to.equal(
				"normal1 good3 gift1 garden0 snow0"
			)
		end)

		it("keeps every slot while the window is open, a crate that ran out too", function()
			local was = { "good", "gift", "normal", "garden", "snow" }
			expect(order({ gift = 1 }, was)).to.equal("good0 gift1 normal0 garden0 snow0")
			expect(order({}, was)).to.equal("good0 gift0 normal0 garden0 snow0")
			expect(order({ garden = 1 }, was)).to.equal("good0 gift0 normal0 garden1 snow0")
		end)

		it("puts a crate new to the open window at the end", function()
			local was = { "normal", "garden", "good", "snow" }
			expect(order({ star = 1 }, was)).to.equal("normal0 garden0 good0 snow0 star1")
		end)
	end)

	describe("CrateShelfRules.cosmeticCard (cosmeticCrates, issue 4743)", function()
		local function row(counts: { [string]: number }): string
			local cards = CrateShelfRules.afterRoyal(
				CrateShelfRules.cards({
					counts = counts,
					owned = {},
					types = true,
					kinds = true,
					snowEvent = true,
					isOn = allOn,
				}),
				CrateShelfRules.cosmeticCard(0, {}, 20)
			)
			local kinds = {}
			for _, card in cards do
				table.insert(kinds, card.kind)
			end
			return table.concat(kinds, " ")
		end

		it("stands right after Royal, held or not", function()
			expect(row({})).to.equal("normal garden good cosmetic snow")
			expect(row({ star = 1, gift = 1 })).to.equal(
				"normal garden good cosmetic snow star gift"
			)
		end)

		it("shows every look and every chance before the open, adding to 100", function()
			local card = CrateShelfRules.cosmeticCard(2, { "KnitScarf" }, 12)
			expect(card.canOpen).to.equal(true)
			expect(#(card.looks :: any)).to.equal(#CosmeticCrateRules.LOOKS)
			expect(#(card.chances :: any)).to.equal(3)
			expect(card.luck).to.equal("Legendary in 12")
			expect(CrateShelfRules.cosmeticCard(0, {}, nil).luck).to.equal(nil)
			expect(CrateShelfRules.cosmeticCard(0, {}, nil).canOpen).to.equal(false)
		end)

		it("redraws the row with a look won, a crate given or the luck counted", function()
			local function key(held: number, owned: { string }, left: number?): string
				return CrateShelfRules.cardsKey({ CrateShelfRules.cosmeticCard(held, owned, left) })
			end
			local first = CosmeticCrateRules.LOOKS[1].id
			local was = key(1, {}, 20)
			expect(key(1, {}, 20)).to.equal(was)
			expect(key(2, {}, 20)).never.to.equal(was)
			expect(key(1, { first }, 20)).never.to.equal(was)
			expect(key(1, {}, 19)).never.to.equal(was)
		end)

		it("says Snow pets bring tips once the Bubble Crate holds them too", function()
			expect(CrateShelfRules.does("snow", true, true)).to.equal("bells")
			expect(CrateShelfRules.does("snow", true, true, true)).to.equal("tips")
		end)
	end)

	describe("CrateShelfRules.cardsKey", function()
		local function key(
			counts: { [string]: number },
			owned: { [string]: boolean },
			luck: number?
		)
			return CrateShelfRules.cardsKey(CrateShelfRules.cards({
				counts = counts,
				owned = owned,
				luck = if luck then { normal = luck } else nil,
				types = true,
				kinds = true,
				isOn = allOn,
			}))
		end

		it("is the same for the same cards made twice", function()
			expect(key({ normal = 2 }, { Clover = true }, 4)).to.equal(
				key({ normal = 2 }, { Clover = true }, 4)
			)
		end)

		it("changes with a count, a pet found or the luck counter", function()
			local was = key({ normal = 2 }, {}, 4)
			expect(key({ normal = 1 }, {}, 4)).never.to.equal(was)
			expect(key({ normal = 2 }, { Clover = true }, 4)).never.to.equal(was)
			expect(key({ normal = 2 }, {}, 3)).never.to.equal(was)
		end)

		it("changes when a decor piece is built", function()
			local function decor(open: boolean): string
				local cards = CrateShelfRules.cards({ counts = {}, owned = {}, isOn = allOn })
				cards[1].decor = { { id = "FishTank", icon = "Crate", open = open } }
				return CrateShelfRules.cardsKey(cards)
			end
			expect(decor(true)).never.to.equal(decor(false))
		end)
	end)

	describe("CrateShelfRules words", function()
		it("counts the crates held and names the crate opening", function()
			local cards = CrateShelfRules.cards({
				counts = { normal = 2, garden = 1 },
				owned = {},
				types = true,
				kinds = true,
			})
			expect(CrateShelfRules.heldLine(cards)).to.equal("3 crates to open")
			expect(CrateShelfRules.heldLine({})).to.equal("")
			expect(CrateShelfRules.rollTitle("garden", true, true)).to.equal("Opening Garden Crate")
			expect(CrateShelfRules.rollTitle(nil)).to.equal("Opening your crate...")
			expect(CrateShelfRules.rollTitle("nope")).to.equal("Opening your crate...")
		end)
	end)
end
