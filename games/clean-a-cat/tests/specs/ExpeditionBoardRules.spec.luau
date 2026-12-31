--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionBoardRules = require(Shared:WaitForChild("ExpeditionBoardRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local KINDS: { [string]: string } = {
	Common = "Clover",
	Uncommon = "Ooze",
	Rare = "Angler",
	Epic = "Dragon",
	Legendary = "Blaze",
}

local function pet(id: number, rarity: string, slot: string?): CrateRules.Pet
	return { id = id, kind = KINDS[rarity], star = 1, slot = slot }
end

return function()
	local easy = ExpeditionRules.get("easy") :: ExpeditionRules.Expedition
	local medium = ExpeditionRules.get("medium") :: ExpeditionRules.Expedition
	local hard = ExpeditionRules.get("hard") :: ExpeditionRules.Expedition

	describe("ExpeditionBoardRules", function()
		it(
			"ships behind its own switch, off by default, that needs the expeditions' switches",
			function()
				expect(table.find(LiveFlags.KEYS, ExpeditionBoardRules.FLAG) ~= nil).to.equal(true)
				expect(LiveFlags.OFF_BY_DEFAULT[ExpeditionBoardRules.FLAG]).to.equal(true)
				local all = function(_flag: string): boolean
					return true
				end
				local noTrips = function(flag: string): boolean
					return flag ~= ExpeditionRules.FLAG
				end
				expect(ExpeditionBoardRules.on(all)).to.equal(true)
				expect(ExpeditionBoardRules.on(noTrips)).to.equal(false)
			end
		)

		it("draws a theme's own picture only once it has an id, else its stand-in", function()
			local none = function(_name: string): boolean
				return false
			end
			local all = function(_name: string): boolean
				return true
			end
			expect(ExpeditionBoardRules.picture("ShopBuildGarden", none)).to.equal(
				"ShopBuildGarden"
			)
			expect(ExpeditionBoardRules.picture("ShopBuildGarden", all)).to.equal(
				"ExpeditionGarden"
			)
			expect(ExpeditionBoardRules.picture("Sparkle", all)).to.equal("ExpeditionCloud")
			expect(ExpeditionBoardRules.picture("Coins", all)).to.equal("Coins")
			for _, theme in ExpeditionBoardRules.THEMES do
				expect(theme.picture ~= theme.icon).to.equal(true)
			end
		end)

		it("words every bonus with what it is and how many, in the roll's order", function()
			local rows = ExpeditionBoardRules.rewardRows(medium, "Silk")
			expect(#rows).to.equal(4)
			expect(rows[1].title).to.equal("Nothing extra")
			expect(rows[2].title).to.equal("Spa supply x3")
			expect(rows[3].title).to.equal("Bubble Crate")
			expect(rows[3].detail).to.equal("Opens into 1 pet")
			expect(rows[4].title).to.equal("Silk bow")
			expect(rows[4].icon).to.equal("ShopBowSilk")
			local sum = 0
			for _, row in rows do
				sum += row.percent
			end
			expect(sum).to.equal(100)
		end)

		it("names a crate for the bow row when every bow is owned, as the server pays", function()
			local rows = ExpeditionBoardRules.rewardRows(hard, nil)
			local bow = rows[3]
			expect(bow.reward).to.equal("bow")
			expect(bow.title).to.equal("Bubble Crate")
			expect(bow.detail).to.equal("You have every bow")
			expect(ExpeditionRules.bowOrCrate(nil, true)).to.equal("crate")
		end)

		it("shows a miss's pay and that pets come home", function()
			expect(ExpeditionBoardRules.missLine(easy)).to.equal(
				"Miss: 37 coins, pets come home safe"
			)
			-- (menuTidy, issue 4372) the shorter line fits the smallest phone
			expect(ExpeditionBoardRules.missLine(easy, true)).to.equal(
				"Miss: 37 coins, pets stay safe"
			)
		end)

		it("writes coins with a thousands comma", function()
			expect(ExpeditionBoardRules.coinText(150)).to.equal("150")
			expect(ExpeditionBoardRules.coinText(1500)).to.equal("1,500")
			expect(ExpeditionBoardRules.coinText(5000)).to.equal("5,000")
			expect(ExpeditionBoardRules.coinText(1234567)).to.equal("1,234,567")
		end)

		it("lays out four cards, locked ones saying which wins open them", function()
			local view = ExpeditionViewRules.clean({
				open = true,
				wins = { easy = 2 },
				crews = {},
				nextBow = "Satin",
			})
			local cards = ExpeditionBoardRules.cards(view)
			expect(#cards).to.equal(4)
			expect(cards[1].locked).to.equal(false)
			expect(cards[1].lockText).to.equal(nil)
			expect(cards[1].paws).to.equal(1)
			expect(cards[2].locked).to.equal(true)
			expect(cards[2].lockText).to.equal("Win Easy")
			expect(cards[2].have).to.equal(2)
			expect(cards[2].needWins).to.equal(3)
			expect(cards[4].coins).to.equal("5,000")
			expect(table.find(cards[1].bonus, "SupplyShampoo") ~= nil).to.equal(true)
			expect(table.find(cards[2].bonus, "ShopBowSatin") ~= nil).to.equal(true)
		end)

		it("draws two crew cards: away with a time bar, back with Collect, or free", function()
			local view = ExpeditionViewRules.clean({
				open = true,
				wins = {},
				crews = { ["1"] = { key = "easy", pets = { 4, 5 }, startAt = 1000, endsAt = 1600 } },
			})
			local mid = ExpeditionBoardRules.crewCards(view, 1300)
			expect(#mid).to.equal(2)
			expect(mid[1].free).to.equal(false)
			expect(mid[1].ready).to.equal(false)
			expect(mid[1].progress).to.equal(0.5)
			expect(mid[1].line).to.equal("5 min left")
			expect(mid[2].free).to.equal(true)
			expect(mid[2].icon).to.equal("OutfitExplorerPack") -- not the paw: paws mean difficulty (issue 3719)
			local back = ExpeditionBoardRules.crewCards(view, 1700)
			expect(back[1].ready).to.equal(true)
			expect(back[1].line).to.equal("Back!")
			expect(ExpeditionBoardRules.readyCount(view, 1700)).to.equal(1)
			expect(ExpeditionBoardRules.cards(view)[1].away).to.equal(true)
		end)

		it("is full once every crew is out, back or not (tripFull)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ExpeditionBoardRules.FULL_FLAG]).to.equal(true)
			local on = function(_flag: string): boolean
				return true
			end
			local off = function(_flag: string): boolean
				return false
			end
			local out = { key = "easy", pets = { 1 }, startAt = 0, endsAt = 2000 }
			local back = { key = "easy", pets = { 2 }, startAt = 0, endsAt = 10 }
			local function view(crews: { [string]: any }): ExpeditionViewRules.View
				return ExpeditionViewRules.clean({ open = true, crews = crews, now = 1000 })
			end
			local both = view({ ["1"] = out, ["2"] = back })
			expect(ExpeditionBoardRules.full(view({}), on)).to.equal(false)
			expect(ExpeditionBoardRules.full(view({ ["2"] = out }), on)).to.equal(false)
			expect(ExpeditionBoardRules.full(both, on)).to.equal(true)
			expect(ExpeditionBoardRules.full(both, off)).to.equal(false)
		end)

		it(
			"says a crew that is back must be collected for its win to count (crewBackWord)",
			function()
				local crew = { key = "easy", pets = { 4 }, startAt = 1000, endsAt = 1600 }
				local view = ExpeditionViewRules.clean({
					open = true,
					wins = {},
					crews = { ["1"] = crew },
				})
				-- still out: as before
				expect(ExpeditionBoardRules.crewCards(view, 1300, true)[1].line).to.equal(
					"5 min left"
				)
				expect(ExpeditionBoardRules.cards(view, 1300)[2].lockText).to.equal("Win Easy")
				-- back: both cards say it, the count stays what the save holds, and only the card its win opens changes
				expect(ExpeditionBoardRules.crewCards(view, 1600, true)[1].line).to.equal(
					"Back! Tap Collect"
				)
				local cards = ExpeditionBoardRules.cards(view, 1600)
				expect(cards[2].lockText).to.equal("Collect Easy")
				expect(cards[2].have).to.equal(0)
				expect(cards[3].lockText).to.equal("Win Medium")
				-- a crew that cannot miss brings a win for sure
				view.crews["1"].sure = true
				expect(ExpeditionBoardRules.crewCards(view, 1600, true)[1].line).to.equal(
					"Collect your win!"
				)
				-- the switch off: as before
				expect(ExpeditionBoardRules.crewCards(view, 1600)[1].line).to.equal("Back!")
				expect(ExpeditionBoardRules.cards(view)[2].lockText).to.equal("Win Easy")
			end
		)

		it("gives each pet's share of the chance, at most 100", function()
			expect(ExpeditionBoardRules.share(pet(1, "Common"), easy)).to.equal(25)
			expect(ExpeditionBoardRules.share(pet(2, "Rare"), medium)).to.equal(40)
			expect(ExpeditionBoardRules.share(pet(3, "Legendary"), medium)).to.equal(100)
		end)

		it("ticks the rarity need once a pet of it is in", function()
			expect(ExpeditionBoardRules.need(easy, {})).to.equal(nil)
			local need =
				ExpeditionBoardRules.need(hard, { pet(1, "Common") }) :: ExpeditionBoardRules.Need
			expect(need.met).to.equal(false)
			expect(need.text).to.equal("Needs Rare or better")
			local met =
				ExpeditionBoardRules.need(hard, { pet(2, "Epic") }) :: ExpeditionBoardRules.Need
			expect(met.met).to.equal(true)
		end)

		it("colours the chance bar by how sure it is", function()
			expect(ExpeditionBoardRules.chanceLook(100)).to.equal("full")
			expect(ExpeditionBoardRules.chanceLook(60)).to.equal("good")
			expect(ExpeditionBoardRules.chanceLook(59)).to.equal("low")
		end)

		it("offers Send again only when the same crew can go now", function()
			local pets = { pet(1, "Common"), pet(2, "Common"), pet(3, "Rare", "player") }
			local free = ExpeditionViewRules.clean({ open = true, wins = {}, crews = {} })
			local again = ExpeditionBoardRules.sendAgain(free, "easy", { 1, 2 }, pets) :: { number }
			expect(#again).to.equal(2)
			-- an equipped pet stays home
			expect(ExpeditionBoardRules.sendAgain(free, "easy", { 1, 3 }, pets)).to.equal(nil)
			-- both crews away
			local busy = ExpeditionViewRules.clean({
				open = true,
				wins = {},
				crews = {
					["1"] = { key = "easy", pets = { 7 }, startAt = 0, endsAt = 9 },
					["2"] = { key = "easy", pets = { 8 }, startAt = 0, endsAt = 9 },
				},
			})
			expect(ExpeditionBoardRules.sendAgain(busy, "easy", { 1, 2 }, pets)).to.equal(nil)
			-- locked
			expect(ExpeditionBoardRules.sendAgain(free, "medium", { 1, 2 }, pets)).to.equal(nil)
			expect(ExpeditionBoardRules.sendAgain(free, nil, { 1 }, pets)).to.equal(nil)
		end)

		it("words a result: the prize big on a win, pets safe on a miss", function()
			local win = ExpeditionBoardRules.result(
				"easy",
				true,
				150,
				"supply",
				"+3 Speedy Soap",
				{ 9 }
			) :: ExpeditionBoardRules.Result
			expect(win.title).to.equal("Success!")
			expect(win.icon).to.equal("SupplyShampoo")
			expect(win.line).to.equal("+3 Speedy Soap")
			local crate = ExpeditionBoardRules.result(
				"hard",
				true,
				1500,
				"crate",
				"a Bubble Crate",
				{ 1 }
			) :: ExpeditionBoardRules.Result
			expect(crate.line).to.equal("A Bubble Crate")
			expect(crate.coins).to.equal("1,500")
			local miss = ExpeditionBoardRules.result(
				"easy",
				false,
				37,
				"none",
				"Not this time",
				{ 9 }
			) :: ExpeditionBoardRules.Result
			expect(miss.title).to.equal("Not this time")
			expect(miss.icon).to.equal(nil)
			expect(miss.line).to.equal("The pets are home safe")
			expect(ExpeditionBoardRules.result("nope", true, 1, "none", "", {})).to.equal(nil)
		end)
	end)
end
